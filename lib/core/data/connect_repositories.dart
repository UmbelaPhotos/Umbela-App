import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:connectrpc/connect.dart';

import '../../gen/v1/auth.pb.dart' as auth;
import '../crypto/vault_crypto.dart';
import '../network/connect_client.dart';
import '../security/pairing.dart';
import '../security/server_identity.dart';
import 'repositories.dart';

/// Thrown when the server does not hold the secret from the pairing QR. Nothing
/// else must be asked of it in that case.
class ServerIdentityException implements Exception {
  @override
  String toString() => 'Could not verify the server’s identity.';
}

class ConnectAuthRepository implements AuthRepository {
  ConnectAuthRepository(this._client, {Random? random})
    : _random = random ?? Random.secure();

  final ConnectClientManager _client;
  final Random _random;

  Future<void>? _identifying;
  PairingData? _pending;

  /// Calls made while one runs share it.
  @override
  Future<void> identify(PairingData server) {
    if (_client.isVerified(server)) return Future.value();
    final running = _identifying;
    if (running != null && _pending == server) return running;
    _pending = server;
    late final Future<void> mine;
    mine = _identify(server).whenComplete(() {
      if (identical(_identifying, mine)) _identifying = null;
    });
    return _identifying = mine;
  }

  Future<void> _identify(PairingData server) async {
    await _client.connect(server);

    final nonce = Uint8List.fromList(
      List.generate(32, (_) => _random.nextInt(256)),
    );
    try {
      final res = await _client.auth.identify(
        auth.IdentifyRequest(nonce: nonce),
      );
      final ok = verifyServerIdentity(
        secret: server.identitySecret,
        nonce: nonce,
        certHash: _client.certHash!,
        proof: Uint8List.fromList(res.signature),
      );
      if (!ok) throw ServerIdentityException();
    } catch (_) {
      _client.forgetServer();
      rethrow;
    }
    _client.markVerified();
    // Two more circuits, for the thumbnails; the sync uses the first one.
    unawaited(_client.warmUp());
  }

  Future<bool>? _loggingIn;
  VaultKeys? _loggingWith;

  /// Calls made while one runs with the same keys share it.
  @override
  Future<bool> login(PairingData server, VaultKeys keys) {
    final running = _loggingIn;
    if (running != null && identical(_loggingWith, keys)) return running;
    _loggingWith = keys;
    late final Future<bool> mine;
    mine = _login(server, keys).whenComplete(() {
      if (identical(_loggingIn, mine)) _loggingIn = null;
    });
    return _loggingIn = mine;
  }

  Future<bool> _login(PairingData server, VaultKeys keys) async {
    await identify(server);
    final challenge = await _client.auth.challenge(auth.ChallengeRequest());
    final signature = await keys.signLogin(challenge.nonce, _client.certHash!);
    try {
      final res = await _client.auth.login(
        auth.LoginRequest(nonce: challenge.nonce, signature: signature),
      );
      _client.startSession(
        res.sessionToken,
        Duration(seconds: res.expiresInSeconds.toInt()),
      );
      return true;
    } on ConnectException catch (e) {
      if (e.code == Code.permissionDenied) return false;
      rethrow;
    }
  }

  @override
  Future<void> shutdown(PairingData server) async {
    await identify(server);
    await _client.auth.shutdown(auth.ShutdownRequest());
  }
}
