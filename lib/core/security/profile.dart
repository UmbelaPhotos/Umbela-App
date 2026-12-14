import 'dart:convert';

import 'package:flutter/painting.dart';

import 'pairing.dart';

/// The colours a profile circle can have. Stored by name, so reordering or
/// adding colours later does not change existing profiles.
enum ProfileColor {
  blue(Color(0xFF3B82F6)),
  red(Color(0xFFEF4444)),
  green(Color(0xFF22C55E)),
  yellow(Color(0xFFEAB308)),
  purple(Color(0xFF8B5CF6)),
  gray(Color(0xFF9CA3AF));

  const ProfileColor(this.color);
  final Color color;

  static ProfileColor byName(String? name) => ProfileColor.values.firstWhere(
    (c) => c.name == name,
    orElse: () => ProfileColor.blue,
  );
}

/// One paired server (its own `.onion`, salt and KEK) plus how it looks in the
/// profile row. Nothing here is secret; the KEK lives in the vault.
class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.color,
    required this.pairing,
    this.imagePath,
    this.kekStored = false,
    this.authStored = false,
    this.bridges = const [],
  });

  final String id;
  final String name;
  final ProfileColor color;
  final PairingData pairing;

  /// Optional picture kept on the phone. Not used yet: the circle is a colour
  /// unless this is set.
  final String? imagePath;

  /// Whether the vault holds this profile's KEK.
  final bool kekStored;

  /// Whether the vault holds this profile's onion authorization key.
  final bool authStored;

  /// Tor bridges ("IP:port FINGERPRINT") for this profile. Empty: the
  /// default ones, or none (see SecurityState.defaultBridges).
  final List<String> bridges;

  Profile copyWith({
    String? name,
    ProfileColor? color,
    PairingData? pairing,
    bool? kekStored,
    bool? authStored,
    List<String>? bridges,
  }) => Profile(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    pairing: pairing ?? this.pairing,
    imagePath: imagePath,
    kekStored: kekStored ?? this.kekStored,
    authStored: authStored ?? this.authStored,
    bridges: bridges ?? this.bridges,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'color': color.name,
    'image': imagePath,
    'kek': kekStored,
    'auth': authStored,
    'bridges': bridges,
    'pairing': pairing.toJson(),
  };

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
    id: m['id'] as String,
    name: m['name'] as String,
    color: ProfileColor.byName(m['color'] as String?),
    imagePath: m['image'] as String?,
    kekStored: m['kek'] == true,
    authStored: m['auth'] == true,
    bridges: [for (final b in (m['bridges'] as List? ?? const [])) b as String],
    pairing: PairingData.fromJson(m['pairing'] as String),
  );

  static String encodeAll(List<Profile> profiles) =>
      jsonEncode([for (final p in profiles) p.toMap()]);

  static List<Profile> decodeAll(String raw) => [
    for (final m in jsonDecode(raw) as List)
      Profile.fromMap(m as Map<String, dynamic>),
  ];

  static String newId() =>
      DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  /// The first colour no profile uses; when all are taken, cycles.
  static ProfileColor nextColor(Iterable<Profile> existing) {
    final used = existing.map((p) => p.color).toSet();
    return ProfileColor.values.firstWhere(
      (c) => !used.contains(c),
      orElse: () =>
          ProfileColor.values[existing.length % ProfileColor.values.length],
    );
  }
}
