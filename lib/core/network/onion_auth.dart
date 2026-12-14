import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

// Added to the tor plugin by tool/patch_tor_keys.sh. The keys only live in
// the RAM of the running Tor client.
final DynamicLibrary _tor = Platform.isIOS || Platform.isMacOS
    ? DynamicLibrary.process()
    : DynamicLibrary.open('librust_lib_tor.so');

/// Gives the running Tor the x25519 key (32 bytes) that authorizes this phone
/// on [onion]. False when Tor is not running or [onion] is not a v3 address.
bool addOnionKey(String onion, Uint8List privateKey) {
  final add = _tor
      .lookupFunction<
        Bool Function(Pointer<Utf8>, Pointer<Uint8>),
        bool Function(Pointer<Utf8>, Pointer<Uint8>)
      >('umbela_add_onion_key');
  return using((arena) {
    final key = arena<Uint8>(32);
    final bytes = key.asTypedList(32)..setAll(0, privateKey);
    try {
      return add(onion.toNativeUtf8(allocator: arena), key);
    } finally {
      bytes.fillRange(0, 32, 0);
    }
  });
}

void removeOnionKey(String onion) {
  final remove = _tor
      .lookupFunction<
        Bool Function(Pointer<Utf8>),
        bool Function(Pointer<Utf8>)
      >('umbela_remove_onion_key');
  using((arena) => remove(onion.toNativeUtf8(allocator: arena)));
}
