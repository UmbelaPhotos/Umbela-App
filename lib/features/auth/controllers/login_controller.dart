import 'dart:async';
import 'dart:typed_data';

import 'package:connectrpc/connect.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/connect_repositories.dart';
import '../../../core/providers.dart';
import '../../../core/security/pairing.dart';
import '../../../core/security/profile.dart';
import '../../../core/security/security_controller.dart';

class LoginException implements Exception {
  LoginException(this.message, {this.retryable = false});
  final String message;

  /// The server could not be reached (Tor still connecting, a bad circuit):
  /// trying again later can work, unlike a wrong password.
  final bool retryable;
  @override
  String toString() => message;
}

class LoginController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// First unlock, or any unlock with the password typed in. With [pairing]
  /// (a scanned QR with no profile yet) the profile, named after [username],
  /// is created only if the server accepts the login.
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
        await _unlock(
          server,
          kek,
          clientAuth: clientAuth,
          profile: profile,
          // The server accepted the KEK: only now the profile is worth saving.
          onAuthorized: pairing == null
              ? null
              : () async {
                  final created = await security.addProfile(
                    name: username,
                    color: color ?? ProfileColor.blue,
                    pairing: pairing,
                  );
                  ref.read(pendingPairingProvider.notifier).set(null);
                  await security.storeKek(
                    created.id,
                    kek,
                    biometric: biometric,
                    clientAuth: clientAuth,
                  );
                  // The new active profile rebuilt the client: point it at the server again.
                  if (!useMock) {
                    await ref.read(connectClientProvider).connect(server);
                  }
                },
        );
        if (profile != null) {
          // Only a KEK the server accepted is worth keeping.
          await security.storeKek(profile.id, kek, biometric: biometric);
        }
      } finally {
        kek.fillRange(0, kek.length, 0);
      }
    });
  }

  /// Unlock with the KEK kept on the phone (biometric prompt if enabled).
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
      final clientAuth = await _clientAuth(profile);
      // The phone has vouched for the user (biometrics, or nothing when they
      // are off): open the app on the cached timeline now, and let Tor and
      // the server catch up behind it.
      final pending = ref.read(pendingUnlockProvider.notifier)..set(true);
      try {
        // A network failure must not throw the user out of the photo they are
        // looking at: keep the cached app open and try again.
        var wait = const Duration(seconds: 3);
        while (true) {
          try {
            await _unlock(
              profile.pairing,
              kek,
              clientAuth: clientAuth,
              profile: profile,
              stored: true,
            );
            break;
          } catch (e) {
            final retry = e is LoginException
                ? e.retryable
                : e is! ServerIdentityException;
            if (!retry) rethrow;
            await Future<void>.delayed(wait);
            // The user locked the app, or picked another profile, meanwhile.
            if (!ref.mounted ||
                !ref.read(pendingUnlockProvider) ||
                ref.read(activeProfileIdProvider) != profile.id) {
              return;
            }
            if (wait < const Duration(seconds: 30)) wait *= 2;
          }
        }
      } catch (_) {
        pending.set(false);
        rethrow;
      } finally {
        kek.fillRange(0, kek.length, 0);
      }
    });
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

  Future<void> _unlock(
    PairingData server,
    Uint8List kek, {
    Uint8List? clientAuth,
    Profile? profile,
    bool stored = false,
    Future<void> Function()? onAuthorized,
  }) async {
    try {
      final tor = ref.read(torProxyProvider);
      // Each profile may need its own bridges; a server still being paired
      // uses the default ones.
      final security = await ref.read(securityProvider.future);
      if (await tor.applyBridges(security.bridgesFor(profile)) && !useMock) {
        // The old connection went through the Tor that was just stopped.
        ref.read(connectClientProvider).close();
      }
      await tor.start();
      if (clientAuth != null) {
        await tor.authorizeOnion(server.onion, clientAuth);
      }
      final res = await ref
          .read(authRepositoryProvider)
          .unlock(server: server, kek: kek);
      // The user locked the app (or backed out, or picked another profile)
      // while Tor was starting.
      if (stored &&
          (!ref.read(pendingUnlockProvider) ||
              ref.read(activeProfileIdProvider) != profile?.id)) {
        return;
      }
      await onAuthorized?.call();
      // Setting the token lets the router in.
      // A phone clock ahead of the server's would make a fresh token look
      // expired: then only the server's answer counts.
      final expiresAt = res.expiresAt;
      final known =
          expiresAt != null &&
          expiresAt.isAfter(DateTime.now().add(const Duration(minutes: 2)));
      ref.read(sessionExpiryProvider.notifier).set(known ? expiresAt : null);
      ref.read(sessionTokenProvider.notifier).set(res.sessionToken);
      ref.read(pendingUnlockProvider.notifier).set(false);
      ref.read(holdUnlockProvider.notifier).set(false);
    } on ConnectException catch (e) {
      if (e.code == Code.unauthenticated || e.code == Code.permissionDenied) {
        if (stored && profile != null) {
          await ref.read(securityProvider.notifier).forgetKek(profile.id);
        }
        throw LoginException('Incorrect credentials');
      }
      throw LoginException(
        'The server did not respond: ${e.message}',
        retryable: true,
      );
    } on ServerIdentityException catch (e) {
      throw LoginException(e.toString());
    }
  }
}

final loginControllerProvider = AsyncNotifierProvider<LoginController, void>(
  LoginController.new,
);

/// Unlocks again with the stored KEK a minute before the token expires, and
/// when the server refuses it, so the user never leaves the screen they are on.
final sessionRenewalProvider = Provider<void>((ref) {
  Timer? timer;

  void renew() {
    if (ref.read(loginControllerProvider).isLoading) return;
    unawaited(ref.read(loginControllerProvider.notifier).unlockStored());
  }

  void schedule() {
    timer?.cancel();
    final expiry = ref.read(sessionExpiryProvider);
    if (expiry == null || ref.read(sessionTokenProvider) == null) return;
    final wait = expiry.difference(DateTime.now()) - const Duration(minutes: 1);
    timer = Timer(wait.isNegative ? Duration.zero : wait, renew);
  }

  ref.listen(sessionTokenProvider, (_, _) => schedule());
  ref.listen(sessionExpiryProvider, (_, _) => schedule());
  ref.listen(sessionExpiredProvider, (_, _) => renew());
  ref.onDispose(() => timer?.cancel());
});
