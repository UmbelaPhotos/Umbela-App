import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:cryptography/cryptography.dart' hide Hmac;

/// Thrown when data is not encrypted with this key, or is corrupted.
class VaultCryptoException implements Exception {
  @override
  String toString() => 'Not encrypted with this key, or corrupted.';
}

/// The encrypted format of rows and files, the same as
/// umbela-server/internal/crypto. The server cannot open any of it.
class VaultKeys {
  VaultKeys(Uint8List kek) : _kek = Uint8List.fromList(kek);

  static const _padBlock = 1024;
  static const _nonceLength = 12;
  static const _tagLength = 16;

  final Uint8List _kek;
  final _gcm = AesGcm.with256bits();
  bool _wiped = false;

  void wipe() {
    _wiped = true;
    _kek.fillRange(0, _kek.length, 0);
  }

  /// Signs what the server asks for at login. It only has the public half, so
  /// the password never travels, nor anything made of it that opens a photo.
  Future<Uint8List> signLogin(List<int> nonce, List<int> certHash) async {
    _checkWiped();
    final seed = Hmac(sha256, _kek).convert(utf8.encode('login')).bytes;
    final ed25519 = Ed25519();
    final signature = await ed25519.sign([
      ...utf8.encode('umbela-login-v1'),
      ...nonce,
      ...certHash,
    ], keyPair: await ed25519.newKeyPairFromSeed(seed));
    return Uint8List.fromList(signature.bytes);
  }

  /// Encrypts the data of a row, padded to a multiple of 1 KB.
  Future<Uint8List> sealBlob(String id, List<int> data) {
    final size = (4 + data.length + _padBlock - 1) ~/ _padBlock * _padBlock;
    final padded = Uint8List(size)
      ..buffer.asByteData().setUint32(0, data.length)
      ..setRange(4, 4 + data.length, data);
    return _seal(id, padded);
  }

  Future<Uint8List> openBlob(String id, List<int> sealed) async {
    final padded = await _open(id, sealed);
    if (padded.length < 4) throw VaultCryptoException();
    final length = ByteData.sublistView(padded).getUint32(0);
    if (length > padded.length - 4) throw VaultCryptoException();
    return Uint8List.sublistView(padded, 4, 4 + length);
  }

  Future<Uint8List> sealFile(String name, Uint8List data) => _seal(name, data);

  Future<Uint8List> openFile(String name, Uint8List sealed) =>
      _open(name, sealed);

  /// The same for the same original on every device.
  String photoId(List<int> originalSha256) {
    _checkWiped();
    final mac = Hmac(
      sha256,
      _kek,
    ).convert([...utf8.encode('photo'), ...originalSha256]);
    return _uuid(mac.bytes.sublist(0, 16), 8);
  }

  /// A wiped key is all zeros: nothing may be sealed with it.
  void _checkWiped() {
    if (_wiped) throw StateError('The keys were wiped.');
  }

  /// A copy, so [wipe] cannot change it while it is being used.
  SecretKey _secret() {
    _checkWiped();
    return SecretKey(Uint8List.fromList(_kek));
  }

  // The name is authenticated with the data: a row or a file moved to another
  // name does not open.
  Future<Uint8List> _seal(String name, Uint8List plain) async {
    final box = await _gcm.encrypt(
      plain,
      secretKey: _secret(),
      nonce: _gcm.newNonce(),
      aad: utf8.encode(name),
    );
    return (BytesBuilder(copy: false)
          ..add(box.nonce)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .takeBytes();
  }

  Future<Uint8List> _open(String name, List<int> sealed) async {
    final bytes = sealed is Uint8List ? sealed : Uint8List.fromList(sealed);
    if (bytes.length < _nonceLength + _tagLength) throw VaultCryptoException();
    final end = bytes.length - _tagLength;
    try {
      final plain = await _gcm.decrypt(
        SecretBox(
          Uint8List.sublistView(bytes, _nonceLength, end),
          nonce: Uint8List.sublistView(bytes, 0, _nonceLength),
          mac: Mac(Uint8List.sublistView(bytes, end)),
        ),
        secretKey: _secret(),
        aad: utf8.encode(name),
      );
      return plain is Uint8List ? plain : Uint8List.fromList(plain);
    } on SecretBoxAuthenticationError {
      throw VaultCryptoException();
    }
  }
}

final _random = Random.secure();

/// A random (version 4) UUID, for albums and file names.
String newUuid() => _uuid(List.generate(16, (_) => _random.nextInt(256)), 4);

String _uuid(List<int> source, int version) {
  final b = Uint8List.fromList(source);
  b[6] = b[6] & 0x0f | version << 4;
  b[8] = b[8] & 0x3f | 0x80;
  final hex = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
