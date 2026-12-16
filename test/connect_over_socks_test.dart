import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart'
    show Ed25519, Signature, SimplePublicKey;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/crypto/vault_crypto.dart';
import 'package:umbela_app/core/data/connect_repositories.dart';
import 'package:umbela_app/core/network/connect_client.dart';
import 'package:umbela_app/core/network/tor_proxy_service.dart';
import 'package:umbela_app/core/security/pairing.dart';
import 'package:umbela_app/core/security/server_identity.dart';
import 'package:umbela_app/gen/v1/auth.pb.dart' as auth;
import 'package:umbela_app/gen/v1/sync.pb.dart' as pb;

/// Self-signed, only for this test.
const _cert = '''
-----BEGIN CERTIFICATE-----
MIIBUDCB+KADAgECAhQnzU2ikh7COpLq12UHfY4KANy0+zAKBggqhkjOPQQDAjAP
MQ0wCwYDVQQDDAR0ZXN0MB4XDTI2MTIwODIzMTg0NloXDTM2MTIwNTIzMTg0Nlow
DzENMAsGA1UEAwwEdGVzdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABCdnPEoL
QXohzA+2uE9SAw111XAvUTUzGn8pEjN1AHz7xKInP1rKy+N/7E77AO0uKxFWxZ0J
3rfAkT/0iS2FZ1GjMjAwMB0GA1UdDgQWBBSSLeO7pZaiYqdi1ewavhMnrG3bajAP
BgNVHRMBAf8EBTADAQH/MAoGCCqGSM49BAMCA0cAMEQCIFCySxm/VGDROJbmfzCl
HmwGslUsQtC9DXVuCuWvK6MrAiALuHlDmDCZPrE6gXEr/DvQTv50Di4DXOl4+/mX
5tqY7A==
-----END CERTIFICATE-----
''';
const _key = '''
-----BEGIN PRIVATE KEY-----
MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgivZePCpWQ6ewSHz5
5wvwFtaAKv1sMiFDVEbu7/WrohGhRANCAAQnZzxKC0F6IcwPtrhPUgMNddVwL1E1
Mxp/KRIzdQB8+8SiJz9aysvjf+xO+wDtLisRVsWdCd63wJE/9IkthWdR
-----END PRIVATE KEY-----
''';

/// Minimal SOCKS5 proxy: records the requested domain and bridges to [target].
class FakeSocksProxy {
  FakeSocksProxy(this._server, this.target);
  final ServerSocket _server;
  final int target;
  final requestedHosts = <String>[];

  static Future<FakeSocksProxy> start(int target) async {
    final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final p = FakeSocksProxy(s, target);
    s.listen(p._handle);
    return p;
  }

  int get port => _server.port;

  void _handle(Socket client) async {
    final buf = BytesBuilder();
    final events = StreamController<List<int>>();
    final sub = client.listen(events.add, onDone: events.close);
    final it = StreamIterator(events.stream);

    Future<List<int>> take(int n) async {
      while (buf.length < n) {
        if (!await it.moveNext()) return buf.takeBytes();
        buf.add(it.current);
      }
      final all = buf.takeBytes();
      buf.add(all.sublist(n));
      return all.sublist(0, n);
    }

    await take(3);
    client.add([5, 0]);
    final head = await take(5);
    final host = utf8.decode(await take(head[4]));
    await take(2);
    requestedHosts.add(host);
    final upstream = await Socket.connect('127.0.0.1', target);
    client.add([5, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
    final rest = buf.takeBytes();
    if (rest.isNotEmpty) upstream.add(rest);
    sub.onData(upstream.add);
    sub.onDone(upstream.close);
    upstream.listen(client.add, onDone: client.close);
  }

  Future<void> close() => _server.close();
}

void main() {
  late HttpServer origin;
  late FakeSocksProxy proxy;
  late PairingData pairing;
  final asked = <String>[];
  late Uint8List serverSecret;
  late Uint8List provenCert;
  late SimplePublicKey loginKey;
  final tokens = <String>[];
  final secret = Uint8List.fromList(List.filled(32, 7));
  final challenge = Uint8List.fromList(List.filled(32, 5));
  final kek = Uint8List.fromList(List.filled(32, 9));
  final certDer = base64Decode(
    _cert.split('\n').where((l) => !l.startsWith('-')).join(),
  );

  setUp(() async {
    asked.clear();
    serverSecret = secret;
    provenCert = certDer;
    tokens.clear();
    // What `create` leaves on the server: the public half of the login key.
    final seed = Hmac(sha256, kek).convert(utf8.encode('login')).bytes;
    loginKey = await (await Ed25519().newKeyPairFromSeed(
      seed,
    )).extractPublicKey();

    origin = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      SecurityContext()
        ..useCertificateChainBytes(utf8.encode(_cert))
        ..usePrivateKeyBytes(utf8.encode(_key)),
    );
    origin.listen((req) async {
      final body = await req.fold<List<int>>([], (a, b) => a..addAll(b));
      final path = req.uri.path;
      asked.add(path);
      req.response.headers.contentType = ContentType('application', 'proto');
      switch (path) {
        case '/umbela.v1.AuthService/Identify':
          final nonce = auth.IdentifyRequest.fromBuffer(body).nonce;
          final proof = Hmac(sha256, serverSecret).convert([
            ...utf8.encode(identifyContext),
            ...nonce,
            ...sha256.convert(provenCert).bytes,
          ]);
          req.response.add(
            auth.IdentifyResponse(signature: proof.bytes).writeToBuffer(),
          );
        case '/umbela.v1.AuthService/Challenge':
          req.response.add(
            auth.ChallengeResponse(nonce: challenge).writeToBuffer(),
          );
        case '/umbela.v1.AuthService/Login':
          final login = auth.LoginRequest.fromBuffer(body);
          final ok = await Ed25519().verify(
            [
              ...utf8.encode('umbela-login-v1'),
              ...login.nonce,
              ...sha256.convert(certDer).bytes,
            ],
            signature: Signature(login.signature, publicKey: loginKey),
          );
          if (ok) {
            req.response.add(
              auth.LoginResponse(
                sessionToken: 'the-token',
                expiresInSeconds: Int64(600),
              ).writeToBuffer(),
            );
          } else {
            req.response.statusCode = 403;
            req.response.headers.contentType = ContentType.json;
            req.response.write('{"code":"permission_denied"}');
          }
        case '/umbela.v1.SyncService/Changes':
          tokens.add(req.headers.value('authorization') ?? '');
          req.response.add(pb.ChangesResponse().writeToBuffer());
        default:
          req.response.statusCode = 404;
      }
      await req.response.close();
    });

    proxy = await FakeSocksProxy.start(origin.port);
    pairing = PairingData(
      onion: 'abcdefghijklmnop.onion',
      port: 80,
      salt: Uint8List(16),
      identitySecret: secret,
    );
  });

  tearDown(() async {
    await origin.close(force: true);
    await proxy.close();
  });

  ConnectClientManager manager() =>
      ConnectClientManager(tor: ExternalSocksProxyService(port: proxy.port));

  test('the server is verified through SOCKS5 with the .onion name, and only '
      'then signed in', () async {
    final client = manager();
    final repo = ConnectAuthRepository(client);

    await client.connect(pairing);
    expect(() => client.sync, throwsStateError);
    await repo.identify(pairing);
    expect(
      proxy.requestedHosts.every((h) => h == 'abcdefghijklmnop.onion'),
      isTrue,
    );
    expect(client.hasSession, isFalse);
    expect(await repo.login(pairing, VaultKeys(kek)), isTrue);
    await client.sync.changes(pb.ChangesRequest());
    expect(tokens, ['Bearer the-token']);
    client.close();
    expect(client.hasSession, isFalse);
    expect(() => client.sync, throwsStateError);
  });

  test('another password is not let in', () async {
    final client = manager();
    final repo = ConnectAuthRepository(client);
    expect(await repo.login(pairing, VaultKeys(Uint8List(32))), isFalse);
    expect(client.hasSession, isFalse);
    client.close();
  });

  test('an impostor server is asked nothing else', () async {
    serverSecret = Uint8List(32); // not the secret in the QR
    final client = manager();

    await expectLater(
      ConnectAuthRepository(client).identify(pairing),
      throwsA(isA<ServerIdentityException>()),
    );
    expect(asked, ['/umbela.v1.AuthService/Identify']);
    client.close();
  });

  test('a relayed proof, made for another certificate, is rejected', () async {
    provenCert = Uint8List.fromList([1, 2, 3]);
    final client = manager();

    await expectLater(
      ConnectAuthRepository(client).identify(pairing),
      throwsA(isA<ServerIdentityException>()),
    );
    expect(asked, ['/umbela.v1.AuthService/Identify']);
    client.close();
  });
}
