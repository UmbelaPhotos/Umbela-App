import 'dart:convert';
import 'dart:typed_data';

class PairingFormatException implements Exception {
  PairingFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What the server's QR carries:
/// `umbela://pair?onion=<host>.onion&port=<n>&salt=<b64url>&pk=<b64url>&auth=<b32>`.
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
    required Uint8List serverKey,
    Uint8List? clientAuth,
  }) : salt = Uint8List.fromList(salt),
       serverKey = Uint8List.fromList(serverKey),
       clientAuth = clientAuth == null ? null : Uint8List.fromList(clientAuth);

  final String onion;
  final int port;

  /// Argon2id salt for the KEK (same one the server vault uses).
  final Uint8List salt;

  /// Ed25519 public key of the server, used to authenticate it.
  final Uint8List serverKey;

  /// x25519 private key that authorizes this phone on the onion service
  /// (32 bytes). Null only for dev hosts, which have no onion auth.
  final Uint8List? clientAuth;

  String get baseUrl => 'http://$onion:$port';

  static final _onionV3 = RegExp(r'^[a-z2-7]{56}\.onion$');

  factory PairingData.parse(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'umbela' || uri.host != 'pair') {
      throw PairingFormatException('Este QR no es de un servidor Umbela.');
    }
    final q = uri.queryParameters;
    final onion = (q['onion'] ?? '').toLowerCase();
    if (!_onionV3.hasMatch(onion) && !_isDevHost(onion)) {
      throw PairingFormatException('Dirección .onion inválida.');
    }
    final port = int.tryParse(q['port'] ?? '');
    if (port == null || port < 1 || port > 65535) {
      throw PairingFormatException('Puerto inválido.');
    }
    final salt = _b64(q['salt'], 'salt');
    if (salt.length < 16) throw PairingFormatException('Salt demasiado corto.');
    final pk = _b64(q['pk'], 'clave pública');
    if (pk.length != 32) {
      throw PairingFormatException(
        'La clave pública debe ser Ed25519 (32 bytes).',
      );
    }
    Uint8List? auth;
    final rawAuth = q['auth'];
    if (rawAuth != null && rawAuth.isNotEmpty) {
      auth = _b32(rawAuth, 'clave de autorización');
      if (auth.length != 32) {
        throw PairingFormatException(
          'La clave de autorización debe ser x25519 (32 bytes).',
        );
      }
    } else if (!_isDevHost(onion)) {
      throw PairingFormatException(
        'Falta la clave de autorización. Actualiza el servidor y genera el QR de nuevo.',
      );
    }
    return PairingData(
      onion: onion,
      port: port,
      salt: salt,
      serverKey: pk,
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
      if (i < 0) throw PairingFormatException('Valor inválido en $what.');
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
    if (v == null || v.isEmpty) throw PairingFormatException('Falta $what.');
    try {
      return Uint8List.fromList(base64Url.decode(base64Url.normalize(v)));
    } on FormatException {
      throw PairingFormatException('Valor inválido en $what.');
    }
  }

  String toJson() => jsonEncode({
    'onion': onion,
    'port': port,
    'salt': base64Encode(salt),
    'pk': base64Encode(serverKey),
    if (clientAuth != null) 'auth': base64Encode(clientAuth!),
  });

  factory PairingData.fromJson(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return PairingData(
      onion: m['onion'] as String,
      port: m['port'] as int,
      salt: base64Decode(m['salt'] as String),
      serverKey: base64Decode(m['pk'] as String),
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
      _eq(other.serverKey, serverKey) &&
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
