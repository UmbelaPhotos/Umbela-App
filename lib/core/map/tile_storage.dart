import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../storage/encrypted_cache.dart';

/// Where the map keeps its tiles: the encrypted cache of the profile, since
/// which tiles are here says where the photos are. With no cache at hand,
/// nothing is kept.
class TileStorage extends ByteStorage {
  TileStorage(this._cache);

  final Future<TableCache?> Function() _cache;

  static const _ttl = Duration(days: 30);

  /// The map opens on these, so they do not expire.
  static final _kept = RegExp(r'^[0-2]_');

  // Each entry starts with the time it was saved.
  @override
  Future<Uint8List?> read(String path) async {
    final bytes = await (await _cache())?.read(path);
    if (bytes == null || bytes.length < 8) return null;
    final age =
        DateTime.now().millisecondsSinceEpoch -
        ByteData.sublistView(bytes).getInt64(0);
    if (age >= _ttl.inMilliseconds && !_kept.hasMatch(path)) return null;
    return bytes.sublist(8);
  }

  @override
  Future<void> write(String path, Uint8List bytes) async {
    final entry = Uint8List(8 + bytes.length)
      ..buffer.asByteData().setInt64(0, DateTime.now().millisecondsSinceEpoch)
      ..setRange(8, 8 + bytes.length, bytes);
    await (await _cache())?.write(path, entry);
  }

  @override
  Future<void> delete(String path) async =>
      (await _cache())?.write(path, const []);

  @override
  Future<bool> exists(String key) async => await read(key) != null;

  /// Empty: the [TableCache] keeps itself under its size.
  @override
  Future<List<ByteStorageEntry>> list() async => const [];
}

/// Earlier versions kept the tiles in the clear.
Future<void> deleteClearTiles() async {
  try {
    final temp = (await getTemporaryDirectory()).path;
    final old = Directory('$temp/.vector_map');
    if (await old.exists()) await old.delete(recursive: true);
    final map = Directory(
      '${(await getApplicationSupportDirectory()).path}/map',
    );
    if (!await map.exists()) return;
    await for (final file in map.list()) {
      if (file.path.endsWith('.pbf')) await file.delete();
    }
  } catch (_) {}
}
