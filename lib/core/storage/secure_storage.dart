import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../security/pairing.dart';
import '../security/profile.dart';

/// Non-secret profile data plus the biometric flag. Kept in the
/// Keychain/Keystore anyway.
class SecureStore {
  SecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _profilesKey = 'profiles';
  static const _activeKey = 'active_profile';
  static const _biometricKey = 'biometric';
  static const _defaultBridgesKey = 'bridges_default';

  // Single-server layout, read once to migrate it into a profile.
  static const _legacyPairingKey = 'pairing';
  static const _legacyKekStoredKey = 'kek_stored';

  Future<List<Profile>> readProfiles() async {
    try {
      final raw = await _storage.read(key: _profilesKey);
      if (raw != null) return Profile.decodeAll(raw);
    } catch (_) {
      return const [];
    }
    return _migrateLegacy();
  }

  Future<List<Profile>> _migrateLegacy() async {
    try {
      final raw = await _storage.read(key: _legacyPairingKey);
      if (raw == null) return const [];
      final stored = await _storage.read(key: _legacyKekStoredKey) == 'true';
      final profile = Profile(
        id: Profile.newId(),
        name: 'Anonymous 1',
        color: ProfileColor.blue,
        pairing: PairingData.fromJson(raw),
        kekStored: stored,
      );
      await saveProfiles([profile]);
      await _storage.delete(key: _legacyPairingKey);
      await _storage.delete(key: _legacyKekStoredKey);
      // The old shared timeline cache belongs to no profile now.
      await _storage.delete(key: 'timeline_cache_v2');
      return [profile];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveProfiles(List<Profile> profiles) =>
      _storage.write(key: _profilesKey, value: Profile.encodeAll(profiles));

  Future<String?> readActiveId() async {
    try {
      return await _storage.read(key: _activeKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveId(String? id) => id == null
      ? _storage.delete(key: _activeKey)
      : _storage.write(key: _activeKey, value: id);

  Future<List<String>> readDefaultBridges() async {
    try {
      final raw = await _storage.read(key: _defaultBridgesKey);
      if (raw == null) return const [];
      return [for (final b in jsonDecode(raw) as List) b as String];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveDefaultBridges(List<String> lines) =>
      _storage.write(key: _defaultBridgesKey, value: jsonEncode(lines));

  /// Defaults to true: biometrics unless the user turned it off.
  Future<bool> readBiometric() async {
    try {
      return await _storage.read(key: _biometricKey) != 'false';
    } catch (_) {
      return true;
    }
  }

  Future<void> saveBiometric(bool value) =>
      _storage.write(key: _biometricKey, value: '$value');
}

/// Id the vault reports for a KEK saved by the single-server version of the
/// app; the controller moves it onto the migrated profile.
const legacyKekId = '_legacy';

/// Where the KEKs live on the phone: one entry holding every profile's KEK,
/// so a single biometric prompt opens all of them.
///
/// With [biometric] true it is bound to the device's biometrics by hardware
/// (Android Keystore / iOS Keychain access control), so reading it prompts the
/// user. With false it sits in the regular secure storage and reads silently.
abstract class KekVault {
  Future<void> write(Map<String, Uint8List> keks, {required bool biometric});

  /// Null when nothing is stored. May show the biometric prompt.
  Future<Map<String, Uint8List>?> read({required bool biometric});

  Future<void> delete();
}

class FlutterKekVault implements KekVault {
  FlutterKekVault();

  static const _key = 'keks';
  static const _legacyKey = 'kek';

  final _plain = const FlutterSecureStorage();
  final _bio = const FlutterSecureStorage(
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      requireBiometricsPerOperation: true,
      storageNamespace: 'umbela_kek_bio',
      biometricPromptTitle: 'Unlock Umbela',
      biometricPromptSubtitle:
          'Confirm your identity to open your photo library',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.passcode,
      accessControlFlags: [AccessControlFlag.biometryCurrentSet],
    ),
  );

  FlutterSecureStorage _for(bool biometric) => biometric ? _bio : _plain;

  @override
  Future<void> write(
    Map<String, Uint8List> keks, {
    required bool biometric,
  }) async {
    // One copy only: remove the other storage's entries.
    await _drop(_for(!biometric));
    await _for(biometric).delete(key: _legacyKey);
    await _for(biometric).write(
      key: _key,
      value: jsonEncode({
        for (final e in keks.entries) e.key: base64Encode(e.value),
      }),
    );
  }

  @override
  Future<Map<String, Uint8List>?> read({required bool biometric}) async {
    final s = _for(biometric);
    final raw = await s.read(key: _key);
    if (raw != null) {
      return {
        for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
          e.key: Uint8List.fromList(base64Decode(e.value as String)),
      };
    }
    final legacy = await s.read(key: _legacyKey);
    return legacy == null
        ? null
        : {legacyKekId: Uint8List.fromList(base64Decode(legacy))};
  }

  @override
  Future<void> delete() async {
    for (final s in [_plain, _bio]) {
      await _drop(s);
    }
  }

  Future<void> _drop(FlutterSecureStorage s) async {
    for (final k in [_key, _legacyKey]) {
      try {
        await s.delete(key: k);
      } catch (_) {}
    }
  }
}
