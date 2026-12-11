import 'dart:convert';
import 'dart:typed_data';

class PairingFormatException implements Exception {
  PairingFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What the server's QR carries:
/// `umbela://pair?onion=<host>.onion&port=<n>&salt=<b64url>&id=<b64url>&auth=<b32>`.
///
/// `auth` is the x25519 private key (base32, no padding) that Tor needs to
/// reach the onion service (v3 client authorization). Keep it like a secret:
/// profiles live in the Keychain/Keystore. The KEK itself still needs the
/// user's name and password.
class PairingData {
  PairingData({
    required this.onion,
    required this.port,
    required Uint8List salt,
    required Uint8List identitySecret,
    Uint8List? clientAuth,
  }) : salt = Uint8List.fromList(salt),
       identitySecret = Uint8List.fromList(identitySecret),
       clientAuth = clientAuth == null ? null : Uint8List.fromList(clientAuth);

  final String onion;
  final int port;

  /// Argon2id salt for the KEK (same one the server vault uses).
  final Uint8List salt;

  /// Secret shared with the server, used to authenticate it (32 bytes).
  final Uint8List identitySecret;

  /// x25519 private key that authorizes this phone on the onion service
  /// (32 bytes). Null only for dev hosts, which have no onion auth.
  final Uint8List? clientAuth;

  String get baseUrl => 'https://$onion:$port';

  static final _onionV3 = RegExp(r'^[a-z2-7]{56}\.onion$');

  factory PairingData.parse(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'umbela' || uri.host != 'pair') {
      throw PairingFormatException(
        'This QR code is not from an Umbela server.',
      );
    }
    final q = uri.queryParameters;
    final onion = (q['onion'] ?? '').toLowerCase();
    if (!_onionV3.hasMatch(onion) && !_isDevHost(onion)) {
      throw PairingFormatException('Invalid .onion address.');
    }
    final port = int.tryParse(q['port'] ?? '');
    if (port == null || port < 1 || port > 65535) {
      throw PairingFormatException('Invalid port.');
    }
    final salt = _b64(q['salt'], 'salt');
    if (salt.length < 16) throw PairingFormatException('Salt too short.');
    final identity = _b64(q['id'], 'identity secret');
    if (identity.length != 32) {
      throw PairingFormatException('The identity secret must be 32 bytes.');
    }
    Uint8List? auth;
    final rawAuth = q['auth'];
    if (rawAuth != null && rawAuth.isNotEmpty) {
      auth = _b32(rawAuth, 'authorization key');
      if (auth.length != 32) {
        throw PairingFormatException(
          'The authorization key must be x25519 (32 bytes).',
        );
      }
    } else if (!_isDevHost(onion)) {
      throw PairingFormatException(
        'The authorization key is missing. Update the server and generate the QR code again.',
      );
    }
    return PairingData(
      onion: onion,
      port: port,
      salt: salt,
      identitySecret: identity,
      clientAuth: auth,
    );
  }

  static const _b32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  /// RFC 4648 base32, any case, padding optional.
  static Uint8List _b32(String v, String what) {
    final clean = v.toUpperCase().replaceAll('=', '');
    final out = <int>[];
    var buffer = 0, bits = 0;
    for (final ch in clean.split('')) {
      final i = _b32Alphabet.indexOf(ch);
      if (i < 0) throw PairingFormatException('Invalid value in $what.');
      buffer = (buffer << 5) | i;
      bits += 5;
      if (bits >= 8) {
        bits -= 8;
        out.add((buffer >> bits) & 0xFF);
        buffer &= (1 << bits) - 1;
      }
    }
    return Uint8List.fromList(out);
  }

  // Lets dev setups (e.g. a local test server) pair without a real onion.
  static bool _isDevHost(String h) => h == 'demo.onion' || h == 'localhost';

  static Uint8List _b64(String? v, String what) {
    if (v == null || v.isEmpty) throw PairingFormatException('Missing $what.');
    try {
      return Uint8List.fromList(base64Url.decode(base64Url.normalize(v)));
    } on FormatException {
      throw PairingFormatException('Invalid value in $what.');
    }
  }

  String toJson() => jsonEncode({
    'onion': onion,
    'port': port,
    'salt': base64Encode(salt),
    'id': base64Encode(identitySecret),
    if (clientAuth != null) 'auth': base64Encode(clientAuth!),
  });

  factory PairingData.fromJson(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return PairingData(
      onion: m['onion'] as String,
      port: m['port'] as int,
      salt: base64Decode(m['salt'] as String),
      identitySecret: base64Decode(m['id'] as String),
      // Absent in profiles saved before client authorization existed.
      clientAuth: m['auth'] == null ? null : base64Decode(m['auth'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PairingData &&
      other.onion == onion &&
      other.port == port &&
      _eq(other.salt, salt) &&
      _eq(other.identitySecret, identitySecret) &&
      _eq(other.clientAuth, clientAuth);

  @override
  int get hashCode => Object.hash(onion, port, Object.hashAll(salt));

  static bool _eq(Uint8List? a, Uint8List? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
