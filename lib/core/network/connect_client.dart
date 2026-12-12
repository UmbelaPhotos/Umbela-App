// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:connectrpc/io.dart';
import 'package:connectrpc/protobuf.dart';
import 'package:connectrpc/protocol/connect.dart' as protocol;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../gen/v1/auth.connect.client.dart';
import '../../gen/v1/auth.pb.dart' show IdentifyRequest;
import '../../gen/v1/photo.connect.client.dart';
import '../security/pairing.dart';
import 'session_interceptor.dart';
import 'tor_http.dart';
import 'tor_proxy_service.dart';

/// Builds the Connect transport for the paired `.onion`. TLS inside the onion
/// adds the post-quantum key exchange; `Identify` authenticates its certificate.
class ConnectClientManager {
  ConnectClientManager({
    required this.tor,
    required String? Function() sessionToken,
    required void Function() onUnauthenticated,
    bool Function()? sessionExpired,
    void Function(bool reachable)? onReachable,
  }) : _sessionToken = sessionToken,
       _onUnauthenticated = onUnauthenticated,
       _sessionExpired = sessionExpired,
       _onReachable = onReachable;

  final TorProxyService tor;
  final String? Function() _sessionToken;
  final void Function() _onUnauthenticated;
  final bool Function()? _sessionExpired;
  final void Function(bool reachable)? _onReachable;
  bool _reachable = false;

  protocol.Transport? _transport;
  io.HttpClient? _http;
  PairingData? _server;

  /// SHA-256 of each server's certificate, by host. Shared by every manager:
  /// the one rebuilt after pairing must keep the verified certificate.
  static final _pins = <String, Uint8List>{};

  Uint8List? get certHash => _pins[_server?.onion];

  /// The server failed to prove who it is: drop its certificate.
  void forgetServer() {
    _pins.remove(_server?.onion);
    close();
  }

  /// Starts Tor if needed and points the transport at [server].
  Future<void> connect(PairingData server) async {
    if (_transport != null && _server == server) return;
    close();
    if (tor.status != TorStatus.connected) await tor.start();
    _server = server;
    // Only the first certificate seen is accepted; `unlock` verifies it.
    bool pinned(io.X509Certificate cert, String host) {
      if (host != server.onion) return false;
      final hash = Uint8List.fromList(sha256.convert(cert.der).bytes);
      return listEquals(_pins.putIfAbsent(host, () => hash), hash);
    }

    final http = torHttpClient(tor, acceptCertificate: pinned)
      // Opening a connection to an onion costs a whole circuit; keep the
      // ones we have open for a good while.
      ..idleTimeout = const Duration(minutes: 10);
    _http = http;
    _transport = protocol.Transport(
      baseUrl: server.baseUrl,
      codec: const ProtoCodec(),
      httpClient: createHttpClient(http),
      interceptors: [
        sessionInterceptor(
          token: _sessionToken,
          onUnauthenticated: _onUnauthenticated,
          expired: _sessionExpired,
          // First answer from the onion: Tor and the server are both live.
          onSuccess: () {
            if (_reachable) return;
            _reachable = true;
            _onReachable?.call(true);
          },
        ),
      ],
    );
    unawaited(_warmUp());
  }

  /// Opens a few connections ahead of time (each one a Tor circuit to the
  /// onion) so the first screen of thumbnails does not pay for building them.
  /// `Identify` needs no session and is cheap; the answer is discarded.
  Future<void> _warmUp({int connections = 3}) async {
    final transport = _transport;
    if (transport == null) return;
    await Future.wait([
      for (var i = 0; i < connections; i++)
        AuthServiceClient(transport)
            .identify(IdentifyRequest(nonce: List.filled(32, i)))
            .then<void>((_) {}, onError: (Object _) {}),
    ]);
  }

  protocol.Transport get _t {
    final t = _transport;
    if (t == null) throw StateError('Not connected to a server');
    return t;
  }

  AuthServiceClient get auth => AuthServiceClient(_t);
  PhotoServiceClient get photos => PhotoServiceClient(_t);

  void close({bool notify = true}) {
    if (_reachable) {
      _reachable = false;
      if (notify) _onReachable?.call(false);
    }
    _http?.close(force: true);
    _http = null;
    _transport = null;
    _server = null;
  }
}
