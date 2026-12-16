import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:sqlite3/sqlite3.dart';

/// Opens a SQLCipher database in WAL mode and runs [setUp] on it. It only holds
/// a copy of what the server has: a file that cannot be opened (not this key,
/// damaged) is deleted and started again.
Database openCipherDb(File file, Uint8List key, void Function(Database) setUp) {
  final hex = Hmac(sha256, key)
      .convert(utf8.encode('db'))
      .bytes
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();

  Database open() {
    final db = sqlite3.open(file.path);
    try {
      db.execute("PRAGMA key = \"x'$hex'\"");
      db.execute('PRAGMA cipher_page_size = 4096');
      // Fails here when the key is wrong.
      db.select('SELECT count(*) FROM sqlite_master');
      // Only has an effect on a new file, before its first table.
      db.execute('PRAGMA auto_vacuum = INCREMENTAL');
      db.execute('PRAGMA journal_mode = WAL');
      db.execute('PRAGMA synchronous = NORMAL');
      setUp(db);
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  file.parent.createSync(recursive: true);
  try {
    return open();
  } catch (_) {
    for (final suffix in ['', '-wal', '-shm']) {
      final f = File('${file.path}$suffix');
      if (f.existsSync()) f.deleteSync();
    }
    return open();
  }
}

/// One SQLCipher database for everything small the app keeps from a server.
/// The key is a random one that lives in the KekVault (the DEK of this cache,
/// so changing the server password or the biometric setting never touches the
/// database). Like the server, it runs in WAL mode and is closed by flushing
/// the WAL first, so no -wal or -shm file is left next to it.
class CacheDb {
  CacheDb(this.file, Uint8List key, List<String> tables) {
    _db = openCipherDb(file, key, (db) {
      for (final t in tables) {
        db.execute(
          'CREATE TABLE IF NOT EXISTS $t ('
          'name TEXT PRIMARY KEY, data BLOB NOT NULL, used INTEGER NOT NULL)',
        );
        db.execute('CREATE INDEX IF NOT EXISTS ${t}_used ON $t (used)');
      }
    });
  }

  final File file;
  late final Database _db;
  bool _closed = false;

  /// Names read since the last flush, by table: they are marked as used in
  /// batches, so a screen of thumbnails is not a screen of writes.
  final _touched = <String, Map<String, int>>{};

  bool get isOpen => !_closed;

  Uint8List? get(String table, String name) {
    if (_closed) return null;
    final rows = _db.select('SELECT data FROM $table WHERE name = ?', [name]);
    if (rows.isEmpty) return null;
    final touched = _touched.putIfAbsent(table, () => {});
    touched[name] = DateTime.now().microsecondsSinceEpoch;
    if (touched.length >= 64) flushUsed();
    return Uint8List.fromList(rows.first['data'] as List<int>);
  }

  /// Bytes already stored under [name], 0 if none.
  int sizeOf(String table, String name) {
    if (_closed) return 0;
    final rows = _db.select(
      'SELECT length(data) AS n FROM $table WHERE name = ?',
      [name],
    );
    return rows.isEmpty ? 0 : rows.first['n'] as int;
  }

  void put(String table, String name, List<int> data) {
    if (_closed) return;
    _db.execute('INSERT OR REPLACE INTO $table VALUES (?, ?, ?)', [
      name,
      Uint8List.fromList(data),
      DateTime.now().microsecondsSinceEpoch,
    ]);
  }

  int total(String table) {
    if (_closed) return 0;
    final rows = _db.select(
      'SELECT coalesce(sum(length(data)), 0) AS n FROM $table',
    );
    return rows.first['n'] as int;
  }

  /// Deletes the entries used longest ago until [table] holds at most
  /// [target] bytes. Returns what is left.
  int evict(String table, int target) {
    if (_closed) return 0;
    flushUsed();
    var left = total(table);
    while (left > target) {
      final rows = _db.select(
        'SELECT name, length(data) AS n FROM $table ORDER BY used LIMIT 200',
      );
      if (rows.isEmpty) break;
      _db.execute('BEGIN');
      try {
        for (final r in rows) {
          if (left <= target) break;
          _db.execute('DELETE FROM $table WHERE name = ?', [r['name']]);
          left -= r['n'] as int;
        }
        _db.execute('COMMIT');
      } catch (_) {
        _db.execute('ROLLBACK');
        rethrow;
      }
    }
    _db.execute('PRAGMA incremental_vacuum');
    return left;
  }

  void flushUsed() {
    if (_closed || _touched.isEmpty) return;
    _db.execute('BEGIN');
    try {
      for (final e in _touched.entries) {
        final stmt = _db.prepare('UPDATE ${e.key} SET used = ? WHERE name = ?');
        for (final n in e.value.entries) {
          stmt.execute([n.value, n.key]);
        }
        stmt.close();
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
    }
    _touched.clear();
  }

  void clear(String table) {
    if (_closed) return;
    _touched.remove(table);
    _db.execute('DELETE FROM $table');
    _db.execute('PRAGMA incremental_vacuum');
    _db.execute('PRAGMA wal_checkpoint(TRUNCATE)');
  }

  /// Flushes the WAL into the file and closes it. Safe to call twice.
  void close() {
    if (_closed) return;
    try {
      flushUsed();
      _db.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {}
    _closed = true;
    _db.close();
  }
}
