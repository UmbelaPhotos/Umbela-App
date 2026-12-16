import 'dart:async';
import 'dart:io' show SocketException;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:connectrpc/connect.dart' show Code, ConnectException;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sqlite3/sqlite3.dart' show Row;

import '../../gen/v1/item.pb.dart' hide FaceInPhoto;
import '../ai/model_store.dart';
import '../library/library.dart';
import '../utils/priority_gate.dart';
import '../utils/thumb_interest.dart';
import 'models.dart';
import 'repositories.dart';

/// The repositories over the local library of the unlocked profile.
abstract class _LibraryRepository {
  _LibraryRepository(this._library);

  /// Null while locked.
  final Future<Library?> _library;

  Future<Library> get library async =>
      await _library ?? (throw StateError('The library is locked.'));
}

int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

DateTime _time(int unix) => DateTime.fromMillisecondsSinceEpoch(unix * 1000);

const _summary = 'p.id, p.captured_at, p.width, p.height, p.blurhash';

Photo _photo(Row r) {
  final width = r['width'] as int;
  final height = r['height'] as int;
  return Photo(
    id: r['id'] as String,
    takenAt: _time(r['captured_at'] as int),
    tall: height > width,
    blurhash: r['blurhash'] as String,
    aspect: height > 0 ? width / height : 0,
  );
}

class LibraryPhotoRepository extends _LibraryRepository
    implements PhotoRepository {
  LibraryPhotoRepository(super.library);

  static const _maxPage = 1000;

  /// Dates out of this range are junk.
  static const _minTakenAt = 1;
  static const _maxTakenAt = 253402300799;

  @override
  Future<List<TimelineBucket>> timelineBuckets() async {
    final rows = (await library).db.select(
      'SELECT captured_at FROM photos WHERE trashed_at = 0 '
      'AND captured_at BETWEEN ? AND ? ORDER BY captured_at DESC',
      [_minTakenAt, _maxTakenAt],
    );
    final buckets = <TimelineBucket>[];
    var year = 0, month = 0, count = 0;
    void close() {
      if (count == 0) return;
      buckets.add(
        TimelineBucket(
          year: year,
          month: month,
          count: count,
          from: DateTime(year, month),
          to: DateTime(year, month + 1).subtract(const Duration(seconds: 1)),
        ),
      );
    }

    for (final r in rows) {
      final taken = _time(r['captured_at'] as int);
      if (taken.year != year || taken.month != month) {
        close();
        year = taken.year;
        month = taken.month;
        count = 0;
      }
      count++;
    }
    close();
    return buckets;
  }

  @override
  Future<TimelinePage> timelinePage({
    DateTime? from,
    DateTime? to,
    String cursor = '',
    int pageSize = 500,
  }) async {
    final size = pageSize.clamp(1, _maxPage);
    final where = <String>['p.trashed_at = 0'];
    final args = <Object>[];
    void and(String condition, List<Object> values) {
      where.add(condition);
      args.addAll(values);
    }

    if (from != null) {
      and('p.captured_at >= ?', [from.millisecondsSinceEpoch ~/ 1000]);
    }
    if (to != null) {
      and('p.captured_at <= ?', [to.millisecondsSinceEpoch ~/ 1000]);
    }
    if (cursor.isNotEmpty) {
      final at = cursor.indexOf(':');
      and('(p.captured_at, p.id) < (?, ?)', [
        int.parse(cursor.substring(0, at)),
        cursor.substring(at + 1),
      ]);
    }
    final rows = (await library).db.select(
      'SELECT $_summary FROM photos p WHERE ${where.join(' AND ')} '
      'ORDER BY p.captured_at DESC, p.id DESC LIMIT ?',
      // One extra row tells whether another page exists.
      [...args, size + 1],
    );
    final page = rows.take(size).toList();
    return TimelinePage(
      page.map(_photo).toList(),
      rows.length > size
          ? '${page.last['captured_at']}:${page.last['id']}'
          : '',
    );
  }

  Future<Row> _row(Library library, String photoId) async {
    final rows = library.db.select('SELECT * FROM photos WHERE id = ?', [
      photoId,
    ]);
    if (rows.isEmpty) throw StateError('No such photo.');
    return rows.first;
  }

  @override
  Future<PhotoDetails> details(String photoId) async {
    final r = await _row(await library, photoId);
    final addedAt = r['added_at'] as int;
    return PhotoDetails(
      photo: _photo(r),
      uploader: r['artist'] as String,
      placeName: '',
      iso: 0,
      aperture: 0,
      encryptedAtRest: true,
      faces: [
        for (final f in (await library).db.select(
          'SELECT f.person_id, f.confidence, p.name FROM faces f '
          'JOIN people p ON p.id = f.person_id WHERE f.photo_id = ?',
          [photoId],
        ))
          FaceInPhoto(
            personId: f['person_id'] as String,
            name: f['name'] as String,
            confidence: f['confidence'] as double,
          ),
      ],
      favorite: r['favorite'] == 1,
      latitude: r['latitude'] as double,
      longitude: r['longitude'] as double,
      width: r['width'] as int,
      height: r['height'] as int,
      title: r['title'] as String,
      description: r['description'] as String,
      addedAt: addedAt == 0 ? null : _time(addedAt),
      modelResults: await _modelResults(await library, photoId),
    );
  }

  /// What the user's models saw in a photo; those that run on every photo and
  /// have not yet, as pending.
  Future<List<ModelResults>> _modelResults(Library lib, String photoId) async {
    final found = {
      for (final r in lib.db.select(
        'SELECT model_id, data FROM model_results WHERE photo_id = ?',
        [photoId],
      ))
        r['model_id'] as String: ModelResult.fromBuffer(r['data'] as Uint8List),
    };
    return [
      for (final m in await lib.ownModels())
        if (found.containsKey(m.id) || m.auto)
          ModelResults(
            modelName: m.name,
            type: m.detection
                ? AiModelType.detection
                : AiModelType.classification,
            pending: !found.containsKey(m.id),
            detections: [
              for (final o in found[m.id]?.objects ?? const <FoundObject>[])
                Detection(
                  label: o.label,
                  confidence: o.confidence,
                  box: Rect.fromLTRB(o.minX, o.minY, o.maxX, o.maxY),
                ),
            ],
            classifications: [
              for (final c in found[m.id]?.classes ?? const <FoundClass>[])
                Classification(label: c.label, confidence: c.confidence),
            ],
          ),
    ];
  }

  /// Thumbnails share a few slots. The next one is the cell nearest the top
  /// of the screen (see [ThumbInterest]); cells that scrolled away wait.
  /// A full image never queues behind them.
  late final _thumbGate = _makeThumbGate();

  PriorityGate _makeThumbGate() {
    final gate = PriorityGate(4);
    thumbInterest.addListener(gate.nudge);
    return gate;
  }

  /// No data at all for this long and the request is given up on.
  static const _thumbStall = Duration(seconds: 15);
  static const _thumbRetryDelays = [Duration(seconds: 1), Duration(seconds: 3)];

  @override
  Future<Uint8List> thumbnail(String photoId) async {
    final queued = Stopwatch()..start(); // [perf]
    for (var attempt = 0; ; attempt++) {
      try {
        return await _thumbGate.run(() {
          debugPrint(
            '[perf] thumb ${photoId.substring(0, 8)}: '
            'queue=${queued.elapsedMilliseconds}ms',
          ); // [perf]
          return _fetchThumbnail(photoId);
        }, priority: () => thumbInterest.priorityOf(photoId));
      } catch (e) {
        if (attempt >= _thumbRetryDelays.length || !_retryable(e)) rethrow;
        debugPrint(
          '[perf] thumb ${photoId.substring(0, 8)}: retry ${attempt + 1} ($e)',
        ); // [perf]
        // The slot is free while we wait, so others are not held up.
        await Future<void>.delayed(_thumbRetryDelays[attempt]);
      }
    }
  }

  Future<Uint8List> _fetchThumbnail(String photoId) async {
    final started = Stopwatch()..start(); // [perf]
    final lib = await library;
    final r = await _row(lib, photoId);
    final bytes = await lib.file(
      r['thumb_name'] as String,
      stall: _thumbStall,
      abandon: () => thumbInterest.priorityOf(photoId) == null,
    );
    debugPrint(
      '[perf] thumb ${photoId.substring(0, 8)}: ${bytes.length ~/ 1024} KB, '
      'fetch=${started.elapsedMilliseconds}ms',
    ); // [perf]
    return bytes;
  }

  /// Network trouble is worth another go; a definite answer from the server
  /// (not found, not allowed) is not.
  static bool _retryable(Object e) {
    if (e is RequestAbandoned) return false;
    if (e is ConnectException) {
      return switch (e.code) {
        Code.notFound ||
        Code.unauthenticated ||
        Code.permissionDenied ||
        Code.invalidArgument ||
        Code.canceled => false,
        _ => true,
      };
    }
    return e is TimeoutException || e is SocketException;
  }

  @override
  Future<Uint8List> intermediateImage(String photoId) =>
      _file(photoId, 'inter_name');

  @override
  Future<Uint8List> fullImage(String photoId) => _file(photoId, 'orig_name');

  Future<Uint8List> _file(String photoId, String column) async {
    final lib = await library;
    final r = await _row(lib, photoId);
    return lib.file(r[column] as String);
  }

  /// [change] returns false when the photo is already as wanted.
  Future<void> _edit(String photoId, bool Function(PhotoItem) change) async =>
      (await library).edit(photoId, (item) => change(item.photo));

  @override
  Future<bool> toggleFavorite(String photoId) async {
    final favorite = (await details(photoId)).favorite;
    await _edit(photoId, (photo) {
      if (photo.favorite != favorite) return false;
      photo.favorite = !favorite;
      return true;
    });
    return !favorite;
  }

  @override
  Future<void> delete(String photoId) => _edit(photoId, (photo) {
    if (photo.trashedAt != Int64.ZERO) return false;
    photo.trashedAt = Int64(_now());
    return true;
  });

  @override
  Future<List<TrashedPhoto>> trash() async => [
    for (final r in (await library).db.select(
      'SELECT $_summary, p.trashed_at FROM photos p WHERE p.trashed_at > 0 '
      'ORDER BY p.trashed_at DESC, p.id DESC',
    ))
      TrashedPhoto(_photo(r), _time(r['trashed_at'] as int)),
  ];

  @override
  Future<void> restore(String photoId) => _edit(photoId, (photo) {
    if (photo.trashedAt == Int64.ZERO) return false;
    photo.trashedAt = Int64.ZERO;
    return true;
  });

  @override
  Future<void> deletePermanently(String photoId) async =>
      (await library).erase([photoId]);

  @override
  Future<void> emptyTrash() async {
    final ids = [for (final t in await trash()) t.photo.id];
    await (await library).erase(ids);
  }

  @override
  Future<void> addToAlbum(String photoId, String albumId) async {
    await _edit(photoId, (photo) {
      if (photo.albumIds.contains(albumId)) return false;
      photo.albumIds.add(albumId);
      return true;
    });
    await (await library).edit(albumId, (item) {
      item.album.updatedAt = Int64(_now());
      return true;
    });
  }
}

class LibraryAlbumRepository extends _LibraryRepository
    implements AlbumRepository {
  LibraryAlbumRepository(super.library);

  /// An album without a chosen cover uses its newest photo.
  static const _albums = '''
    SELECT a.id, a.name,
      (SELECT COUNT(*) FROM album_photos ap JOIN photos p ON p.id = ap.photo_id
        WHERE ap.album_id = a.id AND p.trashed_at = 0) AS photo_count,
      COALESCE(
        (SELECT c.id FROM photos c
          WHERE c.id = a.cover_photo_id AND c.trashed_at = 0),
        (SELECT p.id FROM album_photos ap JOIN photos p ON p.id = ap.photo_id
          WHERE ap.album_id = a.id AND p.trashed_at = 0
          ORDER BY p.captured_at DESC, p.id DESC LIMIT 1),
        '') AS cover
    FROM albums a''';

  static Album _album(Row r) => Album(
    id: r['id'] as String,
    name: r['name'] as String,
    photoCount: r['photo_count'] as int,
    coverPhotoId: r['cover'] as String,
  );

  @override
  Future<List<Album>> list() async => (await library).db
      .select('$_albums ORDER BY a.updated_at DESC, a.id DESC')
      .map(_album)
      .toList();

  @override
  Future<Album> create(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError('The album needs a name.');
    final id = await (await library).createAlbum(clean);
    return Album(id: id, name: clean, photoCount: 0);
  }

  @override
  Future<List<Photo>> photos(String albumId) async => (await library).db
      .select(
        'SELECT $_summary FROM album_photos ap '
        'JOIN photos p ON p.id = ap.photo_id '
        'WHERE ap.album_id = ? AND p.trashed_at = 0 '
        'ORDER BY p.captured_at DESC, p.id DESC',
        [albumId],
      )
      .map(_photo)
      .toList();

  @override
  Future<Album> setCover(String albumId, String photoId) async {
    final lib = await library;
    final inAlbum = lib.db.select(
      'SELECT 1 FROM album_photos WHERE album_id = ? AND photo_id = ?',
      [albumId, photoId],
    );
    if (inAlbum.isEmpty) throw StateError('The photo is not in the album.');
    await lib.edit(albumId, (item) {
      item.album.coverPhotoId = photoId;
      return true;
    });
    return _album(lib.db.select('$_albums WHERE a.id = ?', [albumId]).first);
  }
}

/// Places are cells of a twentieth of a degree (about 5 km), so nearby photos
/// share one marker.
class LibraryPlaceRepository extends _LibraryRepository
    implements PlaceRepository {
  LibraryPlaceRepository(super.library);

  static (String, String) _placeOf(double lat, double lon) {
    final cellLat = ((lat * 20).roundToDouble() / 20).toStringAsFixed(2);
    final cellLon = ((lon * 20).roundToDouble() / 20).toStringAsFixed(2);
    return ('at_${cellLat}_$cellLon', '$cellLat°, $cellLon°');
  }

  /// The photos with a location, newest first.
  Future<Iterable<Row>> _located() async => (await library).db.select(
    'SELECT $_summary, p.latitude, p.longitude FROM photos p '
    'WHERE p.trashed_at = 0 AND (p.latitude <> 0 OR p.longitude <> 0) '
    'ORDER BY p.captured_at DESC, p.id DESC',
  );

  @override
  Future<List<Place>> list() async => _group(await _located());

  static List<Place> _group(Iterable<Row> rows) {
    final places = <String, Place>{};
    for (final r in rows) {
      final lat = r['latitude'] as double;
      final lon = r['longitude'] as double;
      final (id, name) = _placeOf(lat, lon);
      final old = places[id];
      final n = old?.photoCount ?? 0;
      places[id] = Place(
        id: id,
        name: name,
        photoCount: n + 1,
        // The marker goes in the middle of its photos.
        latitude: ((old?.latitude ?? 0) * n + lat) / (n + 1),
        longitude: ((old?.longitude ?? 0) * n + lon) / (n + 1),
        // The newest one.
        coverPhotoId: old?.coverPhotoId ?? r['id'] as String,
      );
    }
    return places.values.toList()..sort((a, b) {
      final byCount = b.photoCount.compareTo(a.photoCount);
      return byCount != 0 ? byCount : a.name.compareTo(b.name);
    });
  }

  @override
  Future<List<Photo>> photos(List<String> placeIds) async {
    final wanted = placeIds.toSet();
    return [
      for (final r in await _located())
        if (wanted.contains(
          _placeOf(r['latitude'] as double, r['longitude'] as double).$1,
        ))
          _photo(r),
    ];
  }
}

class LibraryBackupRepository extends _LibraryRepository
    implements BackupRepository {
  LibraryBackupRepository(super.library);

  static List<int> _bytes(String hex) => [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];

  @override
  Future<List<String>> missing(List<String> hashes) async {
    final lib = await library;
    // Someone else may have sent them since.
    await lib.sync();
    return [
      for (final hash in hashes)
        if (!lib.has(_bytes(hash))) hash,
    ];
  }

  @override
  Future<bool> upload({
    required Uint8List data,
    required String filename,
    required DateTime takenAt,
    required Future<PhotoVersions> Function() versions,
  }) async => (await library).upload(
    data,
    filename: filename,
    takenAt: takenAt,
    versions: versions,
  );
}

class LibraryPeopleRepository extends _LibraryRepository
    implements PeopleRepository {
  LibraryPeopleRepository(super.library);

  /// People in fewer photos are only listed when they have a name. Their faces
  /// still open their photos.
  static const _minPhotos = 21;
  static const _maxName = 100;

  /// The cover is the chosen photo, or else the newest of theirs.
  static const _people = '''
    SELECT pe.id, pe.name,
      COUNT(DISTINCT f.photo_id) AS photo_count,
      COUNT(DISTINCT ap.album_id) AS album_count,
      COALESCE(
        (SELECT c.id FROM photos c JOIN faces cf ON cf.photo_id = c.id
          WHERE c.id = pe.cover_photo_id AND cf.person_id = pe.id
            AND c.trashed_at = 0 LIMIT 1),
        (SELECT c.id FROM photos c JOIN faces cf ON cf.photo_id = c.id
          WHERE cf.person_id = pe.id AND c.trashed_at = 0
          ORDER BY c.captured_at DESC, c.id DESC LIMIT 1),
        '') AS cover
    FROM people pe
    JOIN faces f ON f.person_id = pe.id
    JOIN photos p ON p.id = f.photo_id AND p.trashed_at = 0
    LEFT JOIN album_photos ap ON ap.photo_id = p.id''';

  static Person _person(Row r) => Person(
    id: r['id'] as String,
    name: r['name'] as String,
    photoCount: r['photo_count'] as int,
    albumCount: r['album_count'] as int,
    coverPhotoId: r['cover'] as String,
  );

  Future<Person> _one(String personId) async {
    final rows = (await library).db.select(
      '$_people WHERE pe.id = ? GROUP BY pe.id',
      [personId],
    );
    if (rows.isEmpty) throw StateError('No such person.');
    return _person(rows.first);
  }

  @override
  Future<List<Person>> list() async => (await library).db
      .select(
        '$_people GROUP BY pe.id '
        "HAVING COUNT(DISTINCT f.photo_id) >= ? OR pe.name <> '' "
        'ORDER BY photo_count DESC, pe.id',
        [_minPhotos],
      )
      .map(_person)
      .toList();

  @override
  Future<Person> label(String personId, String name) async {
    final trimmed = name.trim();
    if (trimmed.length > _maxName) throw StateError('That name is too long.');
    await (await library).edit(personId, (item) {
      if (item.person.name == trimmed) return false;
      item.person.name = trimmed;
      return true;
    });
    return _one(personId);
  }

  @override
  Future<PersonDetails> details(String personId) async {
    final db = (await library).db;
    final person = await _one(personId);
    const theirs = 'SELECT photo_id FROM faces WHERE person_id = ?';
    final photos = db.select(
      'SELECT $_summary, p.latitude, p.longitude FROM photos p '
      'WHERE p.trashed_at = 0 AND p.id IN ($theirs) '
      'ORDER BY p.captured_at DESC, p.id DESC',
      [personId],
    );
    final albums = db.select(
      '${LibraryAlbumRepository._albums} WHERE a.id IN '
      '(SELECT album_id FROM album_photos WHERE photo_id IN ($theirs)) '
      'ORDER BY a.updated_at DESC, a.id DESC',
      [personId],
    );
    return PersonDetails(
      person: person,
      albums: albums.map(LibraryAlbumRepository._album).toList(),
      places: LibraryPlaceRepository._group([
        for (final r in photos)
          if (r['latitude'] != 0 || r['longitude'] != 0) r,
      ]),
      photos: photos.map(_photo).toList(),
    );
  }

  @override
  Future<Person> setCover(String personId, String photoId) async {
    final lib = await library;
    final theirs = lib.db.select(
      'SELECT 1 FROM faces WHERE person_id = ? AND photo_id = ?',
      [personId, photoId],
    );
    if (theirs.isEmpty) throw StateError('They are not in that photo.');
    await lib.edit(personId, (item) {
      item.person.coverPhotoId = photoId;
      return true;
    });
    return _one(personId);
  }
}

class LibraryAiRepository extends _LibraryRepository implements AiRepository {
  LibraryAiRepository(super.library);

  static const _builtIn = {
    BuiltIn.faceDetection: AiModelType.faceDetection,
    BuiltIn.faceRecognition: AiModelType.faceEmbedding,
    BuiltIn.imageSearch: AiModelType.imageSearch,
    BuiltIn.textSearch: AiModelType.textSearch,
  };

  @override
  Future<List<AiModel>> models() async {
    final lib = await library;
    final off = await lib.builtInOff();
    final here = await lib.builtInHere();
    return [
      for (final MapEntry(key: model, value: type) in _builtIn.entries)
        AiModel(
          id: model.name,
          name: model.label,
          type: type,
          active: !off.contains(model),
          downloaded: here.contains(model),
        ),
      for (final m in await lib.ownModels())
        AiModel(
          id: m.id,
          name: m.name,
          type: m.detection
              ? AiModelType.detection
              : AiModelType.classification,
          active: m.auto,
          downloaded: m.here,
        ),
    ];
  }

  @override
  Future<List<AiModel>> setModel(String modelId, {required bool active}) async {
    final lib = await library;
    final builtIn = BuiltIn.values.asNameMap()[modelId];
    if (builtIn != null) {
      await lib.setBuiltIn(builtIn, active);
    } else {
      lib.setAuto(modelId, active);
    }
    return models();
  }

  @override
  Future<void> downloadModel(String modelId) async =>
      (await library).downloadModel(modelId);

  @override
  Future<List<AiModel>> removeModel(String modelId) async {
    await (await library).removeModelFile(modelId);
    return models();
  }

  @override
  Future<void> analyze(List<String> photoIds, Set<String> modelIds) async =>
      (await library).analyze(photoIds, modelIds);

  @override
  Future<List<Photo>> search(
    String query, {
    List<String> personIds = const [],
  }) async {
    final lib = await library;
    return [
      for (final id in await lib.search(query, personIds: personIds))
        for (final r in lib.db.select(
          'SELECT $_summary FROM photos p WHERE p.id = ?',
          [id],
        ))
          _photo(r),
    ];
  }
}
