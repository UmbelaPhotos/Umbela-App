import 'package:connectrpc/connect.dart' show Code, ConnectException;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/data/connect_repositories.dart';
import 'package:umbela_app/core/network/connect_client.dart';
import 'package:umbela_app/core/network/tor_proxy_service.dart';
import 'package:umbela_app/core/security/pairing.dart';
import 'package:umbela_app/core/security/server_identity.dart';
import 'package:umbela_app/gen/v1/auth.pb.dart' as auth;
import 'package:umbela_app/gen/v1/photo.pb.dart' as pb;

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
  final seenAuth = <String, String?>{};
  var unlockCalls = 0;
  late Uint8List serverSecret;
  late Uint8List provenCert;
  final secret = Uint8List.fromList(List.filled(32, 7));
  final certDer = base64Decode(
    _cert.split('\n').where((l) => !l.startsWith('-')).join(),
  );

  setUp(() async {
    seenAuth.clear();
    unlockCalls = 0;
    serverSecret = secret;
    provenCert = certDer;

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
      seenAuth[path] = req.headers.value('authorization');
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
        case '/umbela.v1.AuthService/Unlock':
          unlockCalls++;
          expect(auth.UnlockRequest.fromBuffer(body).kek, List.filled(32, 9));
          req.response.add(
            auth.UnlockResponse(sessionToken: 'tok-1').writeToBuffer(),
          );
        case '/umbela.v1.PhotoService/ListAlbums':
          if (req.headers.value('authorization') != 'Bearer tok-1') {
            req.response
              ..statusCode = 401
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({'code': 'unauthenticated', 'message': 'locked'}),
              );
          } else {
            req.response.add(
              pb.ListAlbumsResponse(
                albums: [
                  pb.AlbumSummary(
                    id: 'a1',
                    name: 'Family',
                    photoCount: 3,
                    encrypted: true,
                  ),
                ],
              ).writeToBuffer(),
            );
          }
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

  ConnectClientManager manager(
    String? Function() token,
    void Function() onUnauth, {
    bool Function()? expired,
  }) => ConnectClientManager(
    tor: ExternalSocksProxyService(port: proxy.port),
    sessionToken: token,
    onUnauthenticated: onUnauth,
    sessionExpired: expired,
  );

  test(
    'unlock goes through SOCKS5 with the .onion name, then Bearer auth works',
    () async {
      String? token;
      var unauth = 0;
      final client = manager(() => token, () => unauth++);
      final repo = ConnectAuthRepository(client);
      final kek = Uint8List.fromList(List.filled(32, 9));

      final res = await repo.unlock(server: pairing, kek: kek);
      expect(res.sessionToken, 'tok-1');
      expect(
        proxy.requestedHosts.every((h) => h == 'abcdefghijklmnop.onion'),
        isTrue,
      );
      // The KEK request carries no token: that is the whole point of the token.
      expect(seenAuth['/umbela.v1.AuthService/Unlock'], isNull);

      token = res.sessionToken;
      final albums = await client.photos.listAlbums(pb.ListAlbumsRequest());
      expect(albums.albums.single.name, 'Family');
      expect(seenAuth['/umbela.v1.PhotoService/ListAlbums'], 'Bearer tok-1');

      // Server drops the session: the interceptor reports it.
      token = 'stale';
      await expectLater(
        client.photos.listAlbums(pb.ListAlbumsRequest()),
        throwsA(anything),
      );
      expect(unauth, 1);
      client.close();
    },
  );

  test('an expired token is not sent: the app already knows', () async {
    var unauth = 0;
    var expired = false;
    final client = manager(
      () => 'tok-1',
      () => unauth++,
      expired: () => expired,
    );
    final repo = ConnectAuthRepository(client);
    await repo.unlock(
      server: pairing,
      kek: Uint8List.fromList(List.filled(32, 9)),
    );

    await client.photos.listAlbums(pb.ListAlbumsRequest());
    expect(seenAuth.containsKey('/umbela.v1.PhotoService/ListAlbums'), isTrue);

    seenAuth.clear();
    expired = true;
    await expectLater(
      client.photos.listAlbums(pb.ListAlbumsRequest()),
      throwsA(
        isA<ConnectException>().having(
          (e) => e.code,
          'code',
          Code.unauthenticated,
        ),
      ),
    );
    expect(unauth, 1);
    expect(seenAuth.containsKey('/umbela.v1.PhotoService/ListAlbums'), isFalse);

    // Unlocking is how the session comes back: it is never held up.
    await repo.unlock(
      server: pairing,
      kek: Uint8List.fromList(List.filled(32, 9)),
    );
    expect(unlockCalls, 2);
    client.close();
  });

  test('an impostor server never receives the KEK', () async {
    serverSecret = Uint8List(32); // not the secret in the QR
    final client = manager(() => null, () {});
    final repo = ConnectAuthRepository(client);

    await expectLater(
      repo.unlock(server: pairing, kek: Uint8List(32)),
      throwsA(isA<ServerIdentityException>()),
    );
    expect(unlockCalls, 0);
    client.close();
  });

  test('a relayed proof, made for another certificate, is rejected', () async {
    provenCert = Uint8List.fromList([1, 2, 3]);
    final client = manager(() => null, () {});

    await expectLater(
      ConnectAuthRepository(client).unlock(server: pairing, kek: Uint8List(32)),
      throwsA(isA<ServerIdentityException>()),
    );
    expect(unlockCalls, 0);
    client.close();
  });
}
