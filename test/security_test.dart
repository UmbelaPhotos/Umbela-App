import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/security/kek_deriver.dart';
import 'package:umbela_app/core/security/pairing.dart';
import 'package:umbela_app/core/security/server_identity.dart';

String _b64u(List<int> b) => base64Url.encode(b).replaceAll('=', '');

/// Tiny RFC 4648 base32 encoder (no padding) for building test QRs.
final base32 = _Base32();

class _Base32 {
  static const _a = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  String encode(List<int> bytes) {
    final out = StringBuffer();
    var buffer = 0, bits = 0;
    for (final b in bytes) {
      buffer = (buffer << 8) | b;
      bits += 8;
      while (bits >= 5) {
        bits -= 5;
        out.write(_a[(buffer >> bits) & 31]);
      }
      buffer &= (1 << bits) - 1;
    }
    if (bits > 0) out.write(_a[(buffer << (5 - bits)) & 31]);
    return out.toString();
  }
}

void main() {
  group('KEK matches umbela-server DeriveKEK (Go reference vectors)', () {
    final salt = Uint8List.fromList(utf8.encode('0123456789abcdef'));
    String hex(Uint8List b) =>
        b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

    // Produced with internal/crypto.DeriveKEK(user, pass, "0123456789abcdef").
    const vectors = {
      ('Juan', 'correct horse ñ'):
          '6d74d264cd0609c418039dbcc2f0bbdff733eeb845fbd68e088f840a61ee2595',
      ('ÁNGEL', 'pässword'):
          '392645811c20c8e242eeba24bce93b52f9de619218c0f22ce05a39f64b1be3e0',
      // Case folding: ß -> ss.
      ('Straße', 'x'):
          '1a85db2aa05d39a6aaec2d480b5f415ac512f37e0694ac5ede7875ef71a477f2',
    };

    for (final e in vectors.entries) {
      test('${e.key.$1} / ${e.key.$2}', () async {
        final kek = await const Argon2KekDeriver().derive(
          e.key.$1,
          e.key.$2,
          salt,
        );
        expect(hex(kek), e.value);
      }, timeout: const Timeout(Duration(minutes: 3)));
    }

    test('the username is case-insensitive, the password is not', () async {
      const d = Argon2KekDeriver();
      expect(
        hex(await d.derive('JUAN', 'correct horse ñ', salt)),
        vectors[('Juan', 'correct horse ñ')],
      );
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('input is length-prefixed: ("ab","c") != ("a","bc")', () {
      expect(
        Argon2KekDeriver.buildInput('ab', 'c'),
        isNot(Argon2KekDeriver.buildInput('a', 'bc')),
      );
    });
  });

  group('PairingData.parse', () {
    final onion = '${'a' * 56}.onion';
    final salt = _b64u(List.generate(16, (i) => i));
    final pk = _b64u(List.filled(32, 7));
    // 32 bytes of 0x09 in base32 (no padding), as the server prints it.
    final auth = base32.encode(List.filled(32, 9));

    test('reads a valid QR', () {
      final d = PairingData.parse(
        'umbela://pair?onion=$onion&port=8080&salt=$salt&pk=$pk&auth=$auth',
      );
      expect(d.clientAuth, List.filled(32, 9));
      expect(d.onion, onion);
      expect(d.port, 8080);
      expect(d.salt.length, 16);
      expect(d.serverKey, List.filled(32, 7));
      expect(d.baseUrl, 'http://$onion:8080');
      expect(PairingData.fromJson(d.toJson()), d);
    });

    test('rejects foreign or malformed QRs', () {
      for (final bad in [
        'https://example.com',
        'allium://pair?onion=$onion&port=1&salt=$salt&pk=$pk',
        'umbela://pair?onion=nope.onion&port=1&salt=$salt&pk=$pk',
        'umbela://pair?onion=$onion&port=0&salt=$salt&pk=$pk',
        'umbela://pair?onion=$onion&port=1&salt=${_b64u([1, 2])}&pk=$pk',
        'umbela://pair?onion=$onion&port=1&salt=$salt&pk=${_b64u([1, 2])}',
        'umbela://pair?onion=$onion&port=1&pk=$pk',
        // No auth key (the server now always requires it), or a bad one.
        'umbela://pair?onion=$onion&port=1&salt=$salt&pk=$pk',
        'umbela://pair?onion=$onion&port=1&salt=$salt&pk=$pk&auth=AAAA',
        'umbela://pair?onion=$onion&port=1&salt=$salt&pk=$pk&auth=!!!',
      ]) {
        expect(
          () => PairingData.parse(bad),
          throwsA(isA<PairingFormatException>()),
          reason: bad,
        );
      }
    });
  });

  test('server identity: accepts the real key, rejects another', () async {
    final ed = Ed25519();
    final real = await ed.newKeyPair();
    final other = await ed.newKeyPair();
    final nonce = Uint8List.fromList(List.generate(32, (i) => i));
    final msg = [...utf8.encode(identifyContext), ...nonce];
    final sig = await ed.sign(msg, keyPair: real);

    Future<bool> check(SimpleKeyPair signer, SimpleKeyPair claimed) async =>
        verifyServerIdentity(
          serverKey: Uint8List.fromList(
            (await claimed.extractPublicKey()).bytes,
          ),
          nonce: nonce,
          signature: Uint8List.fromList(sig.bytes),
        );

    expect(await check(real, real), isTrue);
    expect(await check(real, other), isFalse);
  });
}
