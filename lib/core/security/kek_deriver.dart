import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// Derives the vault KEK from the user's name and password. Must match
/// `DeriveKEK` in umbela-server/internal/crypto/argon2.go.
abstract class KekDeriver {
  Future<Uint8List> derive(String username, String password, Uint8List salt);
}

class Argon2KekDeriver implements KekDeriver {
  const Argon2KekDeriver();

  // time=3, memory=64 MiB (in 1 KiB blocks), threads=4, 32-byte key.
  static const iterations = 3;
  static const memoryKiB = 64 * 1024;
  static const parallelism = 4;
  static const length = 32;

  /// The Argon2 input, as the server builds it:
  /// `u32be(len(user)) || user || u32be(len(pass)) || pass`, where user is
  /// NFKC + case-folded and pass is NFKC. The lengths keep ("ab","c") and
  /// ("a","bc") from colliding.
  static Uint8List buildInput(String username, String password) {
    final user = utf8.encode(_fold(unorm.nfkc(username)));
    final pass = utf8.encode(unorm.nfkc(password));
    final out = BytesBuilder();
    out.add(_u32be(user.length));
    out.add(user);
    out.add(_u32be(pass.length));
    out.add(pass);
    return out.toBytes();
  }

  static Uint8List _u32be(int n) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, n, Endian.big);

  /// Go's `cases.Fold()`. `toLowerCase` covers it except a few characters
  /// that fold to something else; those are patched here. Exotic scripts may
  /// still differ from the server: keep usernames to common letters.
  static String _fold(String s) =>
      s.toLowerCase().replaceAll('ß', 'ss').replaceAll('ς', 'σ');

  @override
  Future<Uint8List> derive(String username, String password, Uint8List salt) {
    final input = buildInput(username, password);
    // 64 MiB of Argon2 in pure Dart is heavy: keep it off the UI isolate.
    return Isolate.run(() async {
      final algo = Argon2id(
        parallelism: parallelism,
        memory: memoryKiB,
        iterations: iterations,
        hashLength: length,
      );
      final key = await algo.deriveKey(
        secretKey: SecretKey(input),
        nonce: salt,
      );
      return Uint8List.fromList(await key.extractBytes());
    });
  }
}
