import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const identifyContext = 'umbela-identify-v2';

/// True when [proof] is `HMAC(secret, context || nonce || certHash)`: the
/// server holds the secret from the pairing QR, and [certHash] is the
/// certificate it is really using.
bool verifyServerIdentity({
  required Uint8List secret,
  required Uint8List nonce,
  required Uint8List certHash,
  required Uint8List proof,
}) {
  final expected = Hmac(sha256, secret).convert([
    ...utf8.encode(identifyContext),
    ...nonce,
    ...certHash,
  ]);
  // Digest compares in constant time.
  return expected == Digest(proof);
}
