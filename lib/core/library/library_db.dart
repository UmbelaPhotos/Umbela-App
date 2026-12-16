import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../../gen/v1/item.pb.dart';
import '../storage/cache_db.dart';

/// The phone's copy of the server's rows, decrypted, in its own SQLCipher
/// database. `items` keeps every row as it arrived; the other tables are what
/// the screens query.
class LibraryDb {
  LibraryDb(File file, Uint8List key) {
    _db = openCipherDb(file, key, (db) {
      // A database from before the models has rows whose results were not
      // read: it starts over.
      final old = db.select(
        "SELECT name FROM sqlite_master WHERE name IN ('items', 'model_results')",
      );
      for (final sql in _schema) {
        db.execute(sql);
      }
      if (old.length == 1) {
        for (final table in _tables) {
          db.execute('DELETE FROM $table');
        }
      }
    });
  }

  static const _tables = [
    'state',
    'items',
    'photos',
    'albums',
    'album_photos',
    'photo_ai',
    'faces',
    'people',
    'models',
    'model_results',
  ];

  static const _schema = [
    'CREATE TABLE IF NOT EXISTS state (key TEXT PRIMARY KEY, value INTEGER NOT NULL)',
    'CREATE TABLE IF NOT EXISTS items (id TEXT PRIMARY KEY, seq INTEGER NOT NULL, data BLOB)',
    '''CREATE TABLE IF NOT EXISTS photos (
      id TEXT PRIMARY KEY,
      filename TEXT NOT NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      artist TEXT NOT NULL,
      width INTEGER NOT NULL,
      height INTEGER NOT NULL,
      captured_at INTEGER NOT NULL,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      blurhash TEXT NOT NULL,
      added_at INTEGER NOT NULL,
      favorite INTEGER NOT NULL,
      trashed_at INTEGER NOT NULL,
      thumb_name TEXT NOT NULL,
      inter_name TEXT NOT NULL,
      orig_name TEXT NOT NULL
    )''',
    'CREATE INDEX IF NOT EXISTS photos_timeline ON photos (captured_at DESC, id DESC) WHERE trashed_at = 0',
    '''CREATE TABLE IF NOT EXISTS albums (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT NOT NULL,
      cover_photo_id TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    )''',
    '''CREATE TABLE IF NOT EXISTS album_photos (
      album_id TEXT NOT NULL,
      photo_id TEXT NOT NULL,
      PRIMARY KEY (album_id, photo_id)
    )''',
    'CREATE INDEX IF NOT EXISTS album_photos_photo ON album_photos (photo_id)',
    '''CREATE TABLE IF NOT EXISTS photo_ai (
      id TEXT PRIMARY KEY,
      search_model TEXT NOT NULL,
      search_vector BLOB NOT NULL,
      face_model TEXT NOT NULL
    )''',
    '''CREATE TABLE IF NOT EXISTS faces (
      photo_id TEXT NOT NULL,
      person_id TEXT NOT NULL,
      confidence REAL NOT NULL,
      embedding BLOB NOT NULL
    )''',
    'CREATE INDEX IF NOT EXISTS faces_photo ON faces (photo_id)',
    'CREATE INDEX IF NOT EXISTS faces_person ON faces (person_id)',
    '''CREATE TABLE IF NOT EXISTS people (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      cover_photo_id TEXT NOT NULL
    )''',
    '''CREATE TABLE IF NOT EXISTS models (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      detection INTEGER NOT NULL
    )''',
    '''CREATE TABLE IF NOT EXISTS model_results (
      photo_id TEXT NOT NULL,
      model_id TEXT NOT NULL,
      data BLOB NOT NULL,
      PRIMARY KEY (photo_id, model_id)
    )''',
    // The user's choice on this phone: a new sync does not empty it.
    'CREATE TABLE IF NOT EXISTS auto_models (id TEXT PRIMARY KEY)',
  ];

  late final Database _db;
  bool _closed = false;

  /// The highest seq already received from the server.
  int get cursor {
    final rows = _db.select("SELECT value FROM state WHERE key = 'cursor'");
    return rows.isEmpty ? 0 : rows.first['value'] as int;
  }

  set cursor(int seq) =>
      _db.execute("INSERT OR REPLACE INTO state VALUES ('cursor', ?)", [seq]);

  ResultSet select(String sql, [List<Object?> args = const []]) =>
      _db.select(sql, args);

  void transaction(void Function() body) {
    _db.execute('BEGIN');
    try {
      body();
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// The row of [id]; `data` is null when it was deleted.
  ({int seq, Uint8List? data})? row(String id) {
    final rows = _db.select('SELECT seq, data FROM items WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return (
      seq: rows.first['seq'] as int,
      data: rows.first['data'] as Uint8List?,
    );
  }

  /// Saves a row ([data] null: deleted). False when the one stored is not
  /// older.
  bool apply(String id, int seq, Uint8List? data) {
    final old = row(id);
    if (old != null && old.seq >= seq) return false;
    final item = data == null ? null : Item.fromBuffer(data);
    _forget(id);
    _db.execute('INSERT OR REPLACE INTO items VALUES (?, ?, ?)', [
      id,
      seq,
      data,
    ]);
    if (item == null) return true;
    if (item.hasPhoto()) {
      final p = item.photo;
      // Some photos carry a GPS that is not a number: SQLite would store NULL.
      final located = p.latitude.isFinite && p.longitude.isFinite;
      _db.execute(
        'INSERT INTO photos VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          p.filename,
          p.title,
          p.description,
          p.artist,
          p.width,
          p.height,
          p.capturedAt.toInt(),
          located ? p.latitude : 0.0,
          located ? p.longitude : 0.0,
          p.blurhash,
          p.addedAt.toInt(),
          p.favorite ? 1 : 0,
          p.trashedAt.toInt(),
          p.thumbName,
          p.interName,
          p.origName,
        ],
      );
      for (final album in p.albumIds) {
        _db.execute('INSERT OR IGNORE INTO album_photos VALUES (?, ?)', [
          album,
          id,
        ]);
      }
      _db.execute('INSERT INTO photo_ai VALUES (?, ?, ?, ?)', [
        id,
        p.searchModel,
        Uint8List.fromList(p.searchVector),
        p.faceModel,
      ]);
      for (final face in p.faces) {
        _db.execute('INSERT INTO faces VALUES (?, ?, ?, ?)', [
          id,
          face.personId,
          face.confidence.isFinite ? face.confidence : 0.0,
          Uint8List.fromList(face.embedding),
        ]);
      }
      for (final result in p.modelResults) {
        _db.execute('INSERT OR REPLACE INTO model_results VALUES (?, ?, ?)', [
          id,
          result.modelId,
          result.writeToBuffer(),
        ]);
      }
    } else if (item.hasPerson()) {
      _db.execute('INSERT INTO people VALUES (?, ?, ?)', [
        id,
        item.person.name,
        item.person.coverPhotoId,
      ]);
    } else if (item.hasModel()) {
      _db.execute('INSERT INTO models VALUES (?, ?, ?)', [
        id,
        item.model.name,
        item.model.detection ? 1 : 0,
      ]);
    } else if (item.hasAlbum()) {
      final a = item.album;
      _db.execute('INSERT INTO albums VALUES (?, ?, ?, ?, ?)', [
        id,
        a.name,
        a.description,
        a.coverPhotoId,
        a.updatedAt.toInt(),
      ]);
    }
    return true;
  }

  /// The server has no such row.
  void remove(String id) {
    _forget(id);
    _db.execute('DELETE FROM items WHERE id = ?', [id]);
  }

  void _forget(String id) {
    _db.execute('DELETE FROM photos WHERE id = ?', [id]);
    _db.execute('DELETE FROM albums WHERE id = ?', [id]);
    _db.execute('DELETE FROM album_photos WHERE photo_id = ?', [id]);
    _db.execute('DELETE FROM photo_ai WHERE id = ?', [id]);
    _db.execute('DELETE FROM faces WHERE photo_id = ?', [id]);
    _db.execute('DELETE FROM people WHERE id = ?', [id]);
    _db.execute('DELETE FROM models WHERE id = ?', [id]);
    _db.execute('DELETE FROM model_results WHERE photo_id = ?', [id]);
  }

  /// Whether a model of the user runs on every photo.
  void setAuto(String modelId, bool on) => _db.execute(
    on
        ? 'INSERT OR IGNORE INTO auto_models VALUES (?)'
        : 'DELETE FROM auto_models WHERE id = ?',
    [modelId],
  );

  /// Empties everything: the next sync starts from the beginning.
  void reset() => transaction(() {
    for (final table in _tables) {
      _db.execute('DELETE FROM $table');
    }
  });

  /// Flushes the WAL into the file and closes it. Safe to call twice.
  void close() {
    if (_closed) return;
    _closed = true;
    try {
      _db.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {}
    _db.close();
  }
}
