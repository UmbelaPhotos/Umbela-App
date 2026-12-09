import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Tor v3 client authorization for the embedded Arti client.
///
/// Arti looks up the key to decrypt an onion service's descriptor in its own
/// keystore, at
/// `<state_dir>/keystore/client/<onion id>/ks_hsc_desc_enc.x25519_private`,
/// as an OpenSSH private key of the algorithm `x25519@spec.torproject.org`.
/// That needs the plugin built with Arti's `keymgr` feature (see
/// tool/sync_tor_plugin.sh). Arti reads it on every connection, so writing it
/// after Tor has started works.

const _algorithm = 'x25519@spec.torproject.org';
final _onionV3 = RegExp(r'^[a-z2-7]{56}$');

/// The `.onion` host without the suffix, or null when it is not a v3 address
/// (e.g. the dev hosts, which have no onion authorization).
String? onionId(String onion) {
  final id = onion.toLowerCase().replaceAll(RegExp(r'\.onion$'), '');
  return _onionV3.hasMatch(id) ? id : null;
}

/// OpenSSH (`openssh-key-v1`, unencrypted) encoding of an x25519 keypair, the
/// way Arti's keystore stores it.
String encodeX25519OpenSshKey({
  required Uint8List publicKey,
  required Uint8List privateKey,
  String comment = '',
  int check =
      0x554D4245, // any value: OpenSSH only repeats it as a sanity check
}) {
  Uint8List u32(int n) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, n, Endian.big);
  Uint8List str(List<int> b) => Uint8List.fromList([...u32(b.length), ...b]);

  final algo = utf8.encode(_algorithm);

  final priv = BytesBuilder()
    ..add(u32(check))
    ..add(u32(check))
    ..add(str(algo))
    ..add(str(publicKey))
    ..add(str(privateKey))
    ..add(str(utf8.encode(comment)));
  // Pad to the cipher block size (8 for "none") with 1, 2, 3...
  for (var i = 1; priv.length % 8 != 0; i++) {
    priv.addByte(i);
  }

  final blob = BytesBuilder()
    ..add(utf8.encode('openssh-key-v1'))
    ..addByte(0)
    ..add(str(utf8.encode('none'))) // cipher
    ..add(str(utf8.encode('none'))) // kdf
    ..add(str(const [])) // kdf options
    ..add(u32(1)) // number of keys
    ..add(str([...str(algo), ...str(publicKey)]))
    ..add(str(priv.toBytes()));

  final b64 = base64.encode(blob.toBytes());
  final lines = [
    for (var i = 0; i < b64.length; i += 70)
      b64.substring(i, i + 70 > b64.length ? b64.length : i + 70),
  ];
  return '-----BEGIN OPENSSH PRIVATE KEY-----\n'
      '${lines.join('\n')}\n'
      '-----END OPENSSH PRIVATE KEY-----\n';
}

/// Stores [privateKey] (32 bytes, x25519) as the authorization for [onion].
/// Returns false when [onion] is not a v3 address (nothing to authorize).
Future<bool> writeOnionClientAuth({
  required String stateDir,
  required String onion,
  required Uint8List privateKey,
}) async {
  final id = onionId(onion);
  if (id == null) return false;

  final pair = await X25519().newKeyPairFromSeed(privateKey);
  final publicKey = Uint8List.fromList((await pair.extractPublicKey()).bytes);

  final dir = Directory('$stateDir/keystore/client/$id');
  await dir.create(recursive: true);
  final file = File('${dir.path}/ks_hsc_desc_enc.x25519_private');
  await file.writeAsString(
    encodeX25519OpenSshKey(publicKey: publicKey, privateKey: privateKey),
    flush: true,
  );

  // Arti refuses keystore files other users could touch. Android's umask
  // already makes them private; this tightens it elsewhere. iOS has no
  // `chmod` binary, so there it relies on the app sandbox.
  if (!Platform.isIOS) {
    try {
      await Process.run('chmod', ['700', dir.path]);
      await Process.run('chmod', ['600', file.path]);
    } catch (_) {}
  }
  return true;
}

/// Removes what [writeOnionClientAuth] stored for [onion].
Future<void> deleteOnionClientAuth({
  required String stateDir,
  required String onion,
}) async {
  final id = onionId(onion);
  if (id == null) return;
  final dir = Directory('$stateDir/keystore/client/$id');
  if (await dir.exists()) await dir.delete(recursive: true);
}
