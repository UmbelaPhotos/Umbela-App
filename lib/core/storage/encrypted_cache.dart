import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:cryptography/cryptography.dart'
    show AesGcm, SecretBox, SecretKey;
import 'package:path_provider/path_provider.dart';

import 'cache_db.dart';

/// Files in one folder, each AES-256-GCM encrypted. A file is named by an HMAC
/// of its name, so ids never show on disk, and that name is authenticated
/// with the data, so a file moved to another name does not open. Past
/// [maxBytes] the files used longest ago are deleted first.
class EncryptedCache {
  EncryptedCache(this.dir, Uint8List key, {required this.maxBytes})
    : _aes = SecretKey(_derive(key, 'enc')),
      _nameKey = _derive(key, 'name');

  final Directory dir;
  final int maxBytes;
  final SecretKey _aes;
  final List<int> _nameKey;

  static final _cipher = AesGcm.with256bits();
  int? _total;
  Future<void> _queue = Future.value();

  static List<int> _derive(Uint8List key, String label) =>
      Hmac(sha256, key).convert(utf8.encode(label)).bytes;

  String _fileName(String name) =>
      Hmac(sha256, _nameKey).convert(utf8.encode(name)).toString();

  File _file(String name) => File('${dir.path}/${_fileName(name)}');

  /// Null when there is no such file or it does not open.
  Future<Uint8List?> read(String name) async {
    final file = _file(name);
    try {
      final box = SecretBox.fromConcatenation(
        await file.readAsBytes(),
        nonceLength: 12,
        macLength: 16,
      );
      final clear = await _cipher.decrypt(
        box,
        secretKey: _aes,
        aad: utf8.encode(_fileName(name)),
      );
      file.setLastModified(DateTime.now()).then((_) {}, onError: (_) {});
      return Uint8List.fromList(clear);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String name, List<int> data) =>
      _queue = _queue.then((_) => _write(name, data)).catchError((_) {});

  Future<Object?> readJson(String name) async {
    final bytes = await read(name);
    if (bytes == null) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String name, Object? value) =>
      write(name, utf8.encode(jsonEncode(value)));

  Future<int> size() => _queue.then((_) => _size());

  Future<void> clear() => _queue = _queue
      .then((_) async {
        _total = 0;
        if (await dir.exists()) await dir.delete(recursive: true);
      })
      .catchError((_) {});

  Future<void> _write(String name, List<int> data) async {
    var total = await _size();
    await dir.create(recursive: true);
    final file = _file(name);
    final replaced = await file.exists() ? await file.length() : 0;
    final box = await _cipher.encrypt(
      data,
      secretKey: _aes,
      nonce: _cipher.newNonce(),
      aad: utf8.encode(_fileName(name)),
    );
    final bytes = box.concatenation();
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(file.path);
    total += bytes.length - replaced;
    _total = total;
    if (total > maxBytes) await _evict();
  }

  Future<int> _size() async {
    final known = _total;
    if (known != null) return known;
    var total = 0;
    if (await dir.exists()) {
      await for (final e in dir.list()) {
        if (e is File) total += await e.length();
      }
    }
    return _total = total;
  }

  Future<void> _evict() async {
    final files = <(File, int, DateTime)>[];
    var total = 0;
    await for (final e in dir.list()) {
      if (e is! File) continue;
      final stat = await e.stat();
      files.add((e, stat.size, stat.modified));
      total += stat.size;
    }
    files.sort((a, b) => a.$3.compareTo(b.$3));
    for (final (file, size, _) in files) {
      if (total <= maxBytes * 0.9) break;
      await file.delete();
      total -= size;
    }
    _total = total;
  }
}

/// One table of the [CacheDb], used like an [EncryptedCache]. Past [maxBytes]
/// the entries used longest ago are deleted first.
class TableCache {
  TableCache(this._db, this._table, {required this.maxBytes});

  final CacheDb _db;
  final String _table;
  final int maxBytes;
  int? _total;

  CacheDb get db => _db;

  Future<Uint8List?> read(String name) async {
    try {
      return _db.get(_table, name);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String name, List<int> data) async {
    if (!_db.isOpen) return;
    try {
      var total = _total ??= _db.total(_table);
      total -= _db.sizeOf(_table, name);
      _db.put(_table, name, data);
      total += data.length;
      if (total > maxBytes) total = _db.evict(_table, (maxBytes * 0.9).toInt());
      _total = total;
    } catch (_) {
      _total = null;
    }
  }

  Future<Object?> readJson(String name) async {
    final bytes = await read(name);
    if (bytes == null) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String name, Object? value) =>
      write(name, utf8.encode(jsonEncode(value)));

  Future<int> size() async {
    try {
      return _total ??= _db.total(_table);
    } catch (_) {
      return 0;
    }
  }

  Future<void> clear() async {
    try {
      _db.clear(_table);
    } catch (_) {}
    _total = 0;
  }
}

/// Everything the app keeps from a server, for one profile, on disk and
/// encrypted. The small things (and the thumbnails, which are 4 to 9 KB) live
/// in one SQLCipher database; the 1080 px images are encrypted files. Each part
/// has its own cap so one cannot push out another.
class AppCache {
  AppCache(Directory base, Uint8List key)
    : _db = CacheDb(File('${base.path}/cache.db'), key, _tables),
      inter = EncryptedCache(
        Directory('${base.path}/inter'),
        key,
        maxBytes: 500 << 20,
      ) {
    thumbs = TableCache(_db, 'thumbs', maxBytes: 500 << 20);
    timeline = TableCache(_db, 'timeline', maxBytes: 250 << 20);
    data = TableCache(_db, 'data', maxBytes: 100 << 20);
  }

  static const _tables = ['thumbs', 'timeline', 'data'];
  static final _open = <String, AppCache>{};

  final CacheDb _db;
  late final TableCache thumbs;

  /// The 1080 px versions of the photos that were opened.
  final EncryptedCache inter;

  /// The month buckets and the photos of each month.
  late final TableCache timeline;

  /// Lists and details, as JSON.
  late final TableCache data;

  String? _id;

  static Future<Directory> _base(String profileId) async => Directory(
    '${(await getApplicationSupportDirectory()).path}/cache/$profileId',
  );

  static Future<AppCache> open(String profileId, Uint8List key) async {
    _open.remove(profileId)?.close();
    return _open[profileId] = AppCache(await _base(profileId), key)
      .._id = profileId;
  }

  /// Flushes and closes the database. Whoever opened the cache calls it when
  /// the profile is locked or changes.
  void close() {
    final id = _id;
    if (id != null && identical(_open[id], this)) _open.remove(id);
    _db.close();
  }

  /// Removes everything cached for [profileId], closing it first.
  static Future<void> delete(String profileId) async {
    _open.remove(profileId)?.close();
    try {
      final dir = await _base(profileId);
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  Future<int> size() async =>
      await thumbs.size() +
      await timeline.size() +
      await data.size() +
      await inter.size();

  Future<void> clear() async {
    await thumbs.clear();
    await timeline.clear();
    await data.clear();
    await inter.clear();
  }
}
