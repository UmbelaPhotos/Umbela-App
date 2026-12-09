import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/network/onion_auth.dart';

/// `testdata/x25519_openssh.private` from Arti's tor-keymgr 0.44: a keypair in
/// the exact format its keystore reads (comment "test-key").
const _arti = '''-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAQgAAABp4MjU1MT
lAc3BlYy50b3Jwcm9qZWN0Lm9yZwAAACAdYiKAQB1w6CqAc8MWbOGGR6q9g/8ZwxPZ8pvk
ljp7LwAAAIAD3ZDCA92QwgAAABp4MjU1MTlAc3BlYy50b3Jwcm9qZWN0Lm9yZwAAACAdYi
KAQB1w6CqAc8MWbOGGR6q9g/8ZwxPZ8pvkljp7LwAAACAXJKz75rdrsXrA4lMQwtVAN5O5
C8YIXzvuTtgxh5lemgAAAAh0ZXN0LWtleQECAwQFBg==
-----END OPENSSH PRIVATE KEY-----
''';

String _body(String pem) =>
    pem.split('\n').where((l) => l.isNotEmpty && !l.startsWith('-----')).join();

void main() {
  test('onionId: v3 only, no suffix', () {
    final id = 'a' * 56;
    expect(onionId('$id.onion'), id);
    expect(onionId('${id.toUpperCase()}.onion'), id);
    expect(onionId('demo.onion'), isNull);
    expect(onionId('localhost'), isNull);
  });

  test('encodes a keypair byte-for-byte like Arti\'s own key file', () {
    // Pull the keys out of Arti's sample and encode them again.
    final raw = base64.decode(_body(_arti));
    final pub = Uint8List.fromList(raw.sublist(77, 109));
    final priv = Uint8List.fromList(raw.sublist(191, 223));
    final mine = encodeX25519OpenSshKey(
      publicKey: pub,
      privateKey: priv,
      comment: 'test-key',
      check: 0x03dd90c2, // the sample's
    );
    expect(_body(mine), _body(_arti));
  });

  test(
    'writes the key where Arti reads it, with the right public half',
    () async {
      final tmp = await Directory.systemTemp.createTemp('onion_auth');
      addTearDown(() => tmp.delete(recursive: true));
      final id = 'b' * 56;
      final priv = Uint8List.fromList(List.generate(32, (i) => i + 1));

      final ok = await writeOnionClientAuth(
        stateDir: tmp.path,
        onion: '$id.onion',
        privateKey: priv,
      );
      expect(ok, isTrue);

      final file = File(
        '${tmp.path}/keystore/client/$id/ks_hsc_desc_enc.x25519_private',
      );
      expect(file.existsSync(), isTrue);
      final text = file.readAsStringSync();
      expect(text, startsWith('-----BEGIN OPENSSH PRIVATE KEY-----\n'));

      // The stored public key must be the x25519 public key of the private one.
      final pair = await X25519().newKeyPairFromSeed(priv);
      final pub = (await pair.extractPublicKey()).bytes;
      final raw = base64.decode(_body(text));
      expect(raw.sublist(77, 109), pub);

      await deleteOnionClientAuth(stateDir: tmp.path, onion: '$id.onion');
      expect(file.existsSync(), isFalse);
    },
  );

  test('a dev host has nothing to authorize', () async {
    final tmp = await Directory.systemTemp.createTemp('onion_auth');
    addTearDown(() => tmp.delete(recursive: true));
    expect(
      await writeOnionClientAuth(
        stateDir: tmp.path,
        onion: 'demo.onion',
        privateKey: Uint8List(32),
      ),
      isFalse,
    );
    expect(tmp.listSync(), isEmpty);
  });
}
