import 'dart:async';
import 'dart:typed_data';

import 'package:connectrpc/connect.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/crypto/vault_crypto.dart';
import '../../../core/data/connect_repositories.dart';
import '../../../core/providers.dart';
import '../../../core/security/pairing.dart';
import '../../../core/security/profile.dart';
import '../../../core/security/security_controller.dart';

class LoginException implements Exception {
  LoginException(this.message);
  final String message;
  @override
  String toString() => message;
}

class LoginController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// First unlock, or any unlock with the password typed in. With [pairing]
  /// (a scanned QR with no profile yet) the profile, named after [username],
  /// is created only if the password opens the server's library.
  Future<void> login(
    String username,
    String password, {
    required bool biometric,
    PairingData? pairing,
    ProfileColor? color,
  }) async {
    if (username.trim().isEmpty) {
      state = AsyncError(
        LoginException('Enter your username.'),
        StackTrace.current,
      );
      return;
    }
    if (password.isEmpty) {
      state = AsyncError(
        LoginException('Enter your password.'),
        StackTrace.current,
      );
      return;
    }
    final profile = pairing == null ? await _profile() : null;
    if (pairing == null && profile == null) return;
    final server = pairing ?? profile!.pairing;
    final security = ref.read(securityProvider.notifier);

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final clientAuth = profile == null
          ? pairing!.clientAuth
          : await _clientAuth(profile);
      final kek = await ref
          .read(kekDeriverProvider)
          .derive(username.trim(), password, server.salt);
      try {
        await reachServer(
          ref.read,
          server,
          profile: profile,
          clientAuth: clientAuth,
        );
        final keys = VaultKeys(kek);
        try {
          if (!await ref.read(authRepositoryProvider).login(server, keys)) {
            throw LoginException('Incorrect credentials');
          }
        } finally {
          keys.wipe();
        }
        // The password opened the library: only now it is worth saving.
        var id = profile?.id;
        if (id == null) {
          final created = await security.addProfile(
            name: username,
            color: color ?? ProfileColor.blue,
            pairing: pairing!,
          );
          id = created.id;
          ref.read(pendingPairingProvider.notifier).set(null);
        }
        await security.storeKek(
          id,
          kek,
          biometric: biometric,
          clientAuth: profile == null ? clientAuth : null,
        );
      } on ConnectException catch (e) {
        throw LoginException('The server did not respond: ${e.message}');
      } on ServerIdentityException catch (e) {
        throw LoginException(e.toString());
      } finally {
        kek.fillRange(0, kek.length, 0);
      }
      _open();
      unawaited(
        _sync().catchError((Object e) => debugPrint('sync failed: $e')),
      );
    });
  }

  /// Unlock with the KEK kept on the phone (biometric prompt if enabled). The
  /// app opens on the local library at once; the server is caught up with
  /// behind it.
  Future<void> unlockStored() async {
    final profile = await _profile(silent: true);
    if (profile == null) return;
    final security = ref.read(securityProvider.notifier);

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final Uint8List? kek;
      try {
        kek = await security.readKek(profile.id);
      } catch (_) {
        throw LoginException('Could not confirm your identity.');
      }
      if (kek == null) {
        await security.forgetKek(profile.id);
        throw LoginException('Enter your password.');
      }
      kek.fillRange(0, kek.length, 0);
      final clientAuth = await _clientAuth(profile);
      _open();
      await _catchUp(profile, clientAuth);
    });
  }

  void _open() {
    // Lets the router in.
    ref.read(unlockedProvider.notifier).set(true);
    ref.read(holdUnlockProvider.notifier).set(false);
  }

  /// Back to the login screen, which must not unlock by itself again.
  void _lock() {
    ref.read(holdUnlockProvider.notifier).set(true);
    ref.read(unlockedProvider.notifier).set(false);
  }

  Future<void> _sync() async =>
      (await ref.read(libraryProvider.future))?.sync();

  /// Tor, the identity check and the sync, until the server answers.
  Future<void> _catchUp(Profile profile, Uint8List? clientAuth) async {
    var wait = const Duration(seconds: 3);
    // False once the user locked the app or picked another profile.
    bool current() =>
        ref.mounted &&
        ref.read(unlockedProvider) &&
        ref.read(activeProfileIdProvider) == profile.id;

    while (current()) {
      try {
        await reachServer(
          ref.read,
          profile.pairing,
          profile: profile,
          clientAuth: clientAuth,
        );
        if (current()) await _sync();
        return;
      } on VaultCryptoException {
        await ref.read(securityProvider.notifier).forgetKek(profile.id);
        _lock();
        throw LoginException('Incorrect credentials');
      } on ServerIdentityException catch (e) {
        _lock();
        throw LoginException(e.toString());
      } catch (e) {
        // A network failure must not throw the user out of the photo they are
        // looking at: keep the app open and try again.
        debugPrint('the server did not respond: $e');
        await Future<void>.delayed(wait);
        if (wait < const Duration(seconds: 30)) wait *= 2;
      }
    }
  }

  /// From the vault, so it may show the biometric prompt. Null for dev hosts.
  Future<Uint8List?> _clientAuth(Profile profile) async {
    final Uint8List? key;
    try {
      key = await ref
          .read(securityProvider.notifier)
          .readClientAuth(profile.id);
    } catch (_) {
      throw LoginException('Could not confirm your identity.');
    }
    if (key == null && profile.authStored) {
      throw LoginException(
        'This phone lost its server key. Remove the profile and scan the QR code again.',
      );
    }
    return key;
  }

  Future<Profile?> _profile({bool silent = false}) async {
    final s = await ref.read(securityProvider.future);
    if (s.active == null && !silent) {
      state = AsyncError(
        LoginException('Link your server by scanning the QR code.'),
        StackTrace.current,
      );
    }
    return s.active;
  }
}

final loginControllerProvider = AsyncNotifierProvider<LoginController, void>(
  LoginController.new,
);
