// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:io' show Directory, File;
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../gen/v1/item.pb.dart';
import '../../gen/v1/sync.connect.client.dart';
import '../../gen/v1/sync.pb.dart';
import '../activity.dart';
import '../ai/ai_engine.dart';
import '../ai/clip.dart';
import '../ai/groups.dart';
import '../ai/model_store.dart';
import '../crypto/vault_crypto.dart';
import '../data/repositories.dart' show PhotoVersions;
import 'blurhash.dart';
import 'library_db.dart';

/// A library on the server: the local database, kept up to date with it, and
/// every change. Everything is encrypted and decrypted here.
class Library {
  Library({
    required LibraryDb db,
    required VaultKeys keys,
    required Future<SyncServiceClient> Function() server,
    void Function()? onChanged,
    AiEngine? ai,
    ActivityController? activity,
    Directory? modelsFolder,
  }) : _db = db,
       _ai = ai,
       _modelsFolder = modelsFolder,
       _activity = activity,
       _keys = keys,
       _server = server,
       _onChanged = onChanged;

  static const trashRetention = Duration(days: 30);

  static const _batch = 500;
  static const _attempts = 3;

  final LibraryDb _db;
  final VaultKeys _keys;

  /// Connected to a server that proved who it is.
  final Future<SyncServiceClient> Function() _server;
  final void Function()? _onChanged;
  final ActivityController? _activity;

  /// Runs the models; null where there are none.
  final AiEngine? _ai;

  /// Where the files of the user's models go; they are deleted with the library.
  final Directory? _modelsFolder;

  Future<void>? _analyzing;
  bool _again = false;

  /// The photos are analyzed one at a time, so none is analyzed twice.
  Future<void> _queue = Future.value();

  /// New people may turn out to be ones already known.
  bool _joinDue = false;

  Future<void>? _syncing;
  bool _closed = false;

  LibraryDb get db => _db;

  /// Reaches the server and signs in, for what is not asked of the library.
  Future<void> connect() => _server();

  void close() {
    _closed = true;
    _db.close();
    _keys.wipe();
  }

  void _changed() {
    if (!_closed) _onChanged?.call();
  }

  int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  // --- Sync ---------------------------------------------------------------

  /// Brings the local database up to date. Calls made while one runs share it.
  /// A [quiet] one shows on screen only when there is a lot to bring.
  Future<void> sync({bool quiet = false}) =>
      _syncing ??= _sync(quiet).whenComplete(() {
        _syncing = null;
        _activity?.done(Activity.sync);
      });

  void _syncSoon() => unawaited(
    sync(quiet: true)
        .then((_) {}, onError: (Object e) => debugPrint('sync failed: $e')),
  );

  Future<void> _sync(bool quiet) async {
    final server = await _server();
    var more = true;
    var start = _closed ? 0 : _db.cursor;
    if (!quiet) _activity?.report(Activity.sync, null);
    while (more && !_closed) {
      final since = _db.cursor;
      final res = await server.changes(
        ChangesRequest(since: Int64(since), limit: _batch),
      );
      if (_closed) return;
      // The server went back in time (restored or made again): start over.
      if (res.lastSeq.toInt() < since) {
        _db.reset();
        _changed();
        start = 0;
        continue;
      }
      final rows = await _decrypt(res.rows);
      if (_closed) return;
      // Nothing at all opens: these rows are of another password.
      if (since == 0 &&
          res.rows.any((r) => !r.deleted) &&
          rows.every((r) => r.data == null)) {
        throw VaultCryptoException();
      }
      var changed = false;
      _db.transaction(() {
        for (final r in rows) {
          if (_db.apply(r.id, r.seq, r.data)) changed = true;
        }
        if (res.rows.isNotEmpty) _db.cursor = res.rows.last.seq.toInt();
      });
      if (changed) _changed();
      more = res.more && res.rows.isNotEmpty;
      final total = res.lastSeq.toInt() - start;
      if (res.rows.isNotEmpty && total > 0 && (!quiet || more)) {
        _activity?.report(
          Activity.sync,
          min((res.rows.last.seq.toInt() - start) / total, 1),
        );
      }
    }
    // The bar is for bringing the library, not for what comes after.
    _activity?.done(Activity.sync);
    try {
      await _purgeTrash();
    } catch (e) {
      debugPrint('could not empty the old trash: $e');
    }
    // Behind the screen: the sync does not wait for the models.
    unawaited(analyzePending());
  }

  /// The rows that do not open are left out.
  Future<List<({String id, int seq, Uint8List? data})>> _decrypt(
    Iterable<Row> rows,
  ) async {
    final out = <({String id, int seq, Uint8List? data})>[];
    for (final row in rows) {
      Uint8List? data;
      if (!row.deleted) {
        try {
          data = await _keys.openBlob(row.id, row.data);
        } on VaultCryptoException catch (e) {
          debugPrint('row ${row.id}: $e');
          continue;
        }
      }
      out.add((id: row.id, seq: row.seq.toInt(), data: data));
    }
    return out;
  }

  Future<void> _purgeTrash() async {
    if (_closed) return;
    final old = [
      for (final r in _db.select(
        'SELECT id FROM photos WHERE trashed_at > 0 AND trashed_at < ?',
        [_now() - trashRetention.inSeconds],
      ))
        r['id'] as String,
    ];
    if (old.isNotEmpty) await erase(old);
  }

  // --- Writes -------------------------------------------------------------

  /// The rows of the server that a write collided with.
  Future<void> _adopt(List<Row> conflicts) async {
    final rows = await _decrypt(conflicts.where((r) => r.seq > 0));
    if (_closed) return;
    _db.transaction(() {
      for (final r in conflicts) {
        if (r.seq == 0) _db.remove(r.id);
      }
      for (final r in rows) {
        _db.apply(r.id, r.seq, r.data);
      }
    });
    _changed();
  }

  /// False when the server's row is not the expected one; the local database
  /// then has the current one.
  Future<bool> _put(String id, int baseSeq, Item item) async {
    final server = await _server();
    final data = item.writeToBuffer();
    final res = await server.put(
      PutRequest(
        ops: [
          Op(
            id: id,
            baseSeq: Int64(baseSeq),
            data: await _keys.sealBlob(id, data),
            isPhoto: item.hasPhoto(),
          ),
        ],
      ),
    );
    if (res.conflicts.isNotEmpty) {
      await _adopt(res.conflicts);
      return false;
    }
    if (!_closed) {
      _db.transaction(
        () => _db.apply(id, res.applied.single.seq.toInt(), data),
      );
      _changed();
    }
    return true;
  }

  /// Changes one item. When someone else wrote it first, the change is made
  /// again on top of theirs. [change] returns false when there is nothing to
  /// write.
  Future<void> edit(String id, bool Function(Item item) change) async {
    await _edit(id, change);
    _syncSoon();
  }

  Future<void> _edit(String id, bool Function(Item item) change) async {
    for (var attempt = 0; attempt < _attempts; attempt++) {
      final row = _db.row(id);
      final data = row?.data;
      if (row == null || data == null) throw StateError('It no longer exists.');
      final item = Item.fromBuffer(data);
      if (!change(item)) return;
      if (await _put(id, row.seq, item)) return;
    }
    throw StateError('It keeps changing, try again.');
  }

  Future<String> createAlbum(String name) async {
    final id = newUuid();
    final album = AlbumItem(name: name, updatedAt: Int64(_now()));
    if (!await _put(id, 0, Item(album: album))) {
      throw StateError('The album could not be created, try again.');
    }
    _syncSoon();
    return id;
  }

  /// Erases photos that are in the trash, with their files.
  Future<void> erase(List<String> ids) async {
    for (var i = 0; i < ids.length; i += _batch) {
      await _erase(ids.sublist(i, min(i + _batch, ids.length)));
    }
    _syncSoon();
  }

  Future<void> _erase(List<String> ids) async {
    final server = await _server();
    for (var attempt = 0; attempt < _attempts; attempt++) {
      final ops = <Op>[];
      final files = <String>[];
      for (final id in ids) {
        final row = _db.row(id);
        final data = row?.data;
        if (row == null || data == null) continue;
        final photo = Item.fromBuffer(data).photo;
        // Restored meanwhile: it stays.
        if (photo.trashedAt == 0) continue;
        ops.add(Op(id: id, baseSeq: Int64(row.seq), deleted: true));
        files.addAll(
          [
            photo.thumbName,
            photo.interName,
            photo.origName,
          ].where((n) => n.isNotEmpty),
        );
      }
      if (ops.isEmpty) return;
      final res = await server.put(PutRequest(ops: ops, removeFiles: files));
      if (res.conflicts.isEmpty) {
        if (_closed) return;
        _db.transaction(() {
          for (final row in res.applied) {
            _db.apply(row.id, row.seq.toInt(), null);
          }
        });
        _changed();
        return;
      }
      await _adopt(res.conflicts);
    }
    throw StateError('The trash keeps changing, try again.');
  }

  // --- Files --------------------------------------------------------------

  /// Downloads and decrypts a file. With [stall], a download that goes quiet
  /// that long fails. With [abandon], one that has not started is dropped as
  /// soon as nobody wants it.
  Future<Uint8List> file(
    String name, {
    Duration? stall,
    bool Function()? abandon,
  }) async {
    final server = await _server();
    final sealed = await _collect(
      server.getFile(GetFileRequest(name: name)),
      stall: stall,
      abandon: abandon,
    );
    return _keys.openFile(name, sealed);
  }

  /// Whether the library has the original with this SHA-256.
  bool has(List<int> originalSha256) =>
      _db.row(_keys.photoId(originalSha256))?.data != null;

  /// Sends one photo. False when the library already had it.
  Future<bool> upload(
    Uint8List original, {
    required String filename,
    required DateTime takenAt,
    required Future<PhotoVersions> Function() versions,
  }) async {
    final id = _keys.photoId(sha256.convert(original).bytes);
    if (_db.row(id)?.data != null) return false;
    final made = await versions();
    final photo = PhotoItem(
      filename: filename,
      title: filename,
      width: made.width,
      height: made.height,
      capturedAt: Int64(takenAt.millisecondsSinceEpoch ~/ 1000),
      latitude: made.latitude,
      longitude: made.longitude,
      blurhash: await blurhashOf(made.thumb),
      addedAt: Int64(_now()),
      thumbName: newUuid(),
      interName: newUuid(),
      origName: newUuid(),
    );
    final server = await _server();
    // Whoever uploads a photo analyzes it. When it fails, it stays pending.
    final ai = _ai;
    if (ai != null) {
      try {
        // Only with what is already here: an upload does not wait for a
        // download. What is left stays pending.
        final ready = await ai.ready();
        final own = await _autoModels(download: false);
        if (own != null && await _complete(ready)) {
          final todo = (
            faces: ready.containsAll(_faceModels),
            search: ready.contains(BuiltIn.imageSearch),
            own: own,
          );
          final analysis = await ai.analyze(
            made.inter,
            faces: todo.faces,
            search: todo.search,
            own: todo.own,
          );
          await _fill(id, photo, analysis, _groups(), todo);
        }
      } catch (e) {
        debugPrint('could not analyze $filename: $e');
      }
      if (_closed) return false;
    }
    final files = {
      photo.thumbName: made.thumb,
      photo.interName: made.inter,
      photo.origName: original,
    };
    for (final MapEntry(key: name, value: data) in files.entries) {
      await server.putFile(
        PutFileRequest(name: name, data: await _keys.sealFile(name, data)),
      );
    }
    if (await _put(id, 0, Item(photo: photo))) return true;
    // Someone else sent it meanwhile: these copies are not needed.
    await server.put(PutRequest(removeFiles: files.keys));
    return false;
  }

  // --- Models -------------------------------------------------------------

  /// The people the faces in the library belong to.
  Groups _groups() {
    final groups = Groups();
    for (final r in _db.select(
      'SELECT f.photo_id, f.person_id, f.embedding, p.name FROM faces f '
      'JOIN people p ON p.id = f.person_id',
    )) {
      groups.add(
        r['person_id'] as String,
        r['name'] as String,
        r['photo_id'] as String,
        vectorOf(r['embedding'] as Uint8List),
      );
    }
    return groups;
  }

  /// Puts in [photo] what [analysis] found with the models of [ran], giving each
  /// face its person.
  Future<void> _fill(
    String id,
    PhotoItem photo,
    Analysis analysis,
    Groups groups,
    _Todo ran,
  ) async {
    if (ran.faces) {
      final faces = <FaceInPhoto>[];
      // A person cannot appear twice in the same photo.
      final taken = <String>{};
      for (final face in analysis.faces) {
        var person = groups.match(face.embedding, taken);
        if (person == null) {
          person = newUuid();
          final item = Item(person: PersonItem(coverPhotoId: id));
          if (!await _put(person, 0, item)) {
            throw StateError('The person could not be saved.');
          }
          _joinDue = true;
        }
        taken.add(person);
        groups.add(person, '', id, face.embedding);
        faces.add(
          FaceInPhoto(
            personId: person,
            minX: face.minX,
            minY: face.minY,
            maxX: face.maxX,
            maxY: face.maxY,
            confidence: face.confidence,
            embedding: vectorBytes(face.embedding),
          ),
        );
      }
      photo.faceModel = Model.faceId;
      photo.faces
        ..clear()
        ..addAll(faces);
    }
    if (ran.search) {
      photo.searchModel = Model.searchId;
      final vector = analysis.vector;
      photo.searchVector = vector == null ? Uint8List(0) : vectorBytes(vector);
    }
    _addResults(photo, analysis.results);
  }

  static void _addResults(PhotoItem photo, List<ModelResult> results) {
    for (final result in results) {
      if (photo.modelResults.any((r) => r.modelId == result.modelId)) continue;
      photo.modelResults.add(result);
    }
  }

  static const _faceModels = [BuiltIn.faceDetection, BuiltIn.faceRecognition];

  /// Whether every bundled model that is on and looks at photos is [ready].
  /// Nothing is analyzed until then.
  Future<bool> _complete(Set<BuiltIn> ready) async {
    final off = await _ai!.off();
    return const [
      ..._faceModels,
      BuiltIn.imageSearch,
    ].every((m) => off.contains(m) || ready.contains(m));
  }

  ModelItem? _model(String id) {
    final data = _db.row(id)?.data;
    if (data == null) return null;
    final item = Item.fromBuffer(data);
    return item.hasModel() ? item.model : null;
  }

  File? _modelFile(ModelItem model) => _modelsFolder == null
      ? null
      : File('${_modelsFolder.path}/${model.sha256}.onnx');

  /// The model of the user with its file on the phone, downloading it first.
  Future<OwnModel> _own(String id) async {
    final ai = _ai, folder = _modelsFolder, model = _model(id);
    if (ai == null || folder == null || model == null) {
      throw StateError('That model is not available.');
    }
    final path = await ai.ownFile(
      id,
      folder,
      model,
      (name) => file(name, stall: _fileStall),
    );
    return OwnModel(id, model, path);
  }

  /// The models of the user that run on every photo, or null while one of them
  /// is not on the phone. With [download], the missing ones are brought first.
  Future<List<OwnModel>?> _autoModels({required bool download}) async {
    final ids = [
      for (final r in _db.select(
        'SELECT m.id FROM models m JOIN auto_models a ON a.id = m.id',
      ))
        r['id'] as String,
    ];
    final models = <OwnModel>[];
    var missing = false;
    for (final id in ids) {
      try {
        final model = _model(id);
        if (model == null) continue;
        if (!download && !(await _modelFile(model)?.exists() ?? false)) {
          missing = true;
          continue;
        }
        models.add(await _own(id));
      } catch (e) {
        missing = true;
        debugPrint('the model $id is not ready: $e');
      }
    }
    return missing ? null : models;
  }

  /// The bundled models that are off.
  Future<Set<BuiltIn>> builtInOff() async => await _ai?.off() ?? const {};

  /// The bundled models whose files are on the phone.
  Future<Set<BuiltIn>> builtInHere() async => await _ai?.here() ?? const {};

  /// Downloads a model the user asked for, then runs what was waiting for it.
  Future<void> downloadModel(String modelId) async {
    final builtIn = BuiltIn.values.asNameMap()[modelId];
    if (builtIn == null) {
      await _own(modelId);
    } else {
      await _ai?.download(builtIn, _server);
    }
    unawaited(analyzePending());
  }

  Future<void> setBuiltIn(BuiltIn model, bool on) async {
    await _ai?.setOn(model, on);
    if (on) unawaited(analyzePending());
  }

  /// The models the user added, and how they are on this phone.
  Future<List<({String id, String name, bool detection, bool auto, bool here})>>
  ownModels() async {
    final rows = _db.select(
      'SELECT m.id, m.name, m.detection, a.id IS NOT NULL AS auto '
      'FROM models m LEFT JOIN auto_models a ON a.id = m.id '
      'ORDER BY m.name, m.id',
    );
    final models =
        <({String id, String name, bool detection, bool auto, bool here})>[];
    for (final r in rows) {
      final model = _model(r['id'] as String);
      if (model == null) continue;
      models.add((
        id: r['id'] as String,
        name: r['name'] as String,
        detection: r['detection'] == 1,
        auto: r['auto'] == 1,
        here: await _modelFile(model)?.exists() ?? false,
      ));
    }
    return models;
  }

  /// Whether a model of the user runs on every photo.
  void setAuto(String modelId, bool on) {
    _db.setAuto(modelId, on);
    _changed();
    if (on) unawaited(analyzePending());
  }

  /// Deletes the file of a model of the user from the phone.
  Future<void> removeModelFile(String modelId) async {
    _db.setAuto(modelId, false);
    final model = _model(modelId);
    final file = model == null ? null : _modelFile(model);
    if (file == null) return;
    await _ai?.forget(file.path);
    await ModelStore.deleteModelFile(file.path);
    _changed();
  }

  /// What [photoId] is missing among the bundled models [ready] and [own].
  _Todo _missing(String photoId, Set<BuiltIn> ready, List<OwnModel> own) {
    final rows = _db.select(
      'SELECT face_model, search_model FROM photo_ai WHERE id = ?',
      [photoId],
    );
    final done = {
      for (final r in _db.select(
        'SELECT model_id FROM model_results WHERE photo_id = ?',
        [photoId],
      ))
        r['model_id'] as String,
    };
    return (
      faces:
          ready.containsAll(_faceModels) &&
          rows.isNotEmpty &&
          rows.first['face_model'] != Model.faceId,
      search:
          ready.contains(BuiltIn.imageSearch) &&
          rows.isNotEmpty &&
          rows.first['search_model'] != Model.searchId,
      own: [
        for (final m in own)
          if (!done.contains(m.id)) m,
      ],
    );
  }

  static bool _nothing(_Todo todo) =>
      !todo.faces && !todo.search && todo.own.isEmpty;

  /// Analyzes one photo, after those before it.
  Future<void> _analyzePhoto(
    String id,
    Set<BuiltIn> ready,
    List<OwnModel> own,
    Groups groups,
  ) {
    final run = _queue.then((_) => _analyzeNow(id, ready, own, groups));
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _analyzeNow(
    String id,
    Set<BuiltIn> ready,
    List<OwnModel> own,
    Groups groups,
  ) async {
    if (_closed) return;
    final rows = _db.select('SELECT inter_name FROM photos WHERE id = ?', [id]);
    final todo = _missing(id, ready, own);
    if (rows.isEmpty || _nothing(todo)) return;
    final image = await file(
      rows.first['inter_name'] as String,
      stall: _fileStall,
    );
    final analysis = await _ai!.analyze(
      image,
      faces: todo.faces,
      search: todo.search,
      own: todo.own,
    );
    if (_closed) return;
    final data = _db.row(id)?.data;
    if (data == null) return;
    final filled = Item.fromBuffer(data).photo;
    await _fill(id, filled, analysis, groups, todo);
    await _edit(id, (item) {
      final photo = item.photo;
      if (todo.faces) {
        photo.faceModel = filled.faceModel;
        photo.faces
          ..clear()
          ..addAll(filled.faces);
      }
      if (todo.search) {
        photo
          ..searchModel = filled.searchModel
          ..searchVector = filled.searchVector;
      }
      _addResults(photo, analysis.results);
      return true;
    });
  }

  /// Runs by itself, over every photo missing them, the bundled models that are
  /// on and those of the user set to: downloading first what is not here.
  Future<void> analyzePending() {
    _again = true;
    return _analyzing ??= _drain().whenComplete(() {
      _analyzing = null;
    });
  }

  Future<void> _drain() async {
    while (_again && !_closed) {
      _again = false;
      await _analyzePending();
    }
  }

  Future<void> _analyzePending() async {
    final ai = _ai;
    if (ai == null) return;
    try {
      if (_closed || !await ai.mayDownload()) return;
      final ready = await ai.ready(_server);
      if (_closed) return;
      final own = await _autoModels(download: true);
      if (_closed || own == null || !await _complete(ready)) return;
      final pending = [
        for (final r in _db.select(
          'SELECT id FROM photos WHERE trashed_at = 0 '
          'ORDER BY captured_at DESC, id DESC',
        ))
          if (!_nothing(_missing(r['id'] as String, ready, own)))
            r['id'] as String,
      ];
      final groups = pending.isEmpty ? null : _groups();
      var failures = 0;
      for (final id in pending) {
        // Still on a network for it, and not failing over and over.
        if (_closed || failures >= 3 || !await ai.mayDownload()) return;
        try {
          await _analyzePhoto(id, ready, own, groups!);
          failures = 0;
        } catch (e) {
          failures++;
          debugPrint('could not analyze $id: $e');
        }
      }
      if (_joinDue && !_closed) await _joinPeople();
    } catch (e) {
      debugPrint('the models could not run: $e');
    }
  }

  /// Runs on the photos the user chose what they are missing among the bundled
  /// models and [modelIds], of the user's.
  Future<void> analyze(List<String> photoIds, Set<String> modelIds) async {
    final ai = _ai;
    if (ai == null) throw StateError('There are no models here.');
    _activity?.report(Activity.analyze, null);
    try {
      final ready = await ai.ready(_server);
      final own = [for (final id in modelIds) await _own(id)];
      if (!await _complete(ready)) {
        throw StateError(
          'The models are not downloaded yet. They are only downloaded over '
          'Wi-Fi.',
        );
      }
      final groups = _groups();
      var done = 0, failed = 0;
      for (final id in photoIds) {
        if (_closed) return;
        _activity?.report(Activity.analyze, done / photoIds.length);
        try {
          await _analyzePhoto(id, ready, own, groups);
        } catch (e) {
          failed++;
          debugPrint('could not analyze $id: $e');
        }
        done++;
      }
      if (_joinDue && !_closed) await _joinPeople();
      if (failed > 0) {
        throw StateError(
          '$failed of ${photoIds.length} photos could not be analyzed.',
        );
      }
    } finally {
      _activity?.done(Activity.analyze);
      _syncSoon();
    }
  }

  /// Merges the people who turned out to be the same individual.
  Future<void> _joinPeople() async {
    for (final join in _groups().joins()) {
      final photos = [
        for (final r in _db.select(
          'SELECT DISTINCT photo_id FROM faces WHERE person_id = ?',
          [join.from],
        ))
          r['photo_id'] as String,
      ];
      for (final id in photos) {
        await _edit(id, (item) {
          for (final face in item.photo.faces) {
            if (face.personId == join.from) face.personId = join.into;
          }
          return true;
        });
      }
      final from = _db.select('SELECT name FROM people WHERE id = ?', [
        join.from,
      ]);
      final name = from.isEmpty ? '' : from.first['name'] as String;
      if (name.isNotEmpty) {
        await _edit(join.into, (item) {
          if (item.person.name.isNotEmpty) return false;
          item.person.name = name;
          return true;
        });
      }
      await _delete(join.from);
    }
    _joinDue = false;
  }

  Future<void> _delete(String id) async {
    final row = _db.row(id);
    if (row == null || row.data == null) return;
    final server = await _server();
    final res = await server.put(
      PutRequest(
        ops: [Op(id: id, baseSeq: Int64(row.seq), deleted: true)],
      ),
    );
    if (res.conflicts.isNotEmpty) return _adopt(res.conflicts);
    if (_closed) return;
    _db.transaction(() => _db.apply(id, res.applied.single.seq.toInt(), null));
    _changed();
  }

  /// The ids of the photos that best match the sentence, best first, among
  /// those where every one of [personIds] appears.
  Future<List<String>> search(
    String query, {
    List<String> personIds = const [],
    int limit = 100,
  }) async {
    final ai = _ai;
    if (ai == null || query.trim().isEmpty) return const [];
    if ((await ai.off()).contains(BuiltIn.textSearch)) return const [];
    final target = await ai.encodeText(query.trim(), _server);
    if (_closed) return const [];
    const appears =
        'AND EXISTS (SELECT 1 FROM faces f '
        'WHERE f.photo_id = a.id AND f.person_id = ?) ';
    final found = [
      for (final r in _db.select(
        'SELECT a.id, a.search_vector FROM photo_ai a '
        'JOIN photos p ON p.id = a.id '
        'WHERE p.trashed_at = 0 AND a.search_model = ? '
        '${appears * personIds.length}',
        [Model.searchId, ...personIds],
      ))
        (
          id: r['id'] as String,
          score: similarity(target, vectorOf(r['search_vector'] as Uint8List)),
        ),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return [for (final hit in found.take(limit)) hit.id];
  }
}

/// The models to run on a photo.
typedef _Todo = ({bool faces, bool search, List<OwnModel> own});

/// A download dropped because nobody wanted it any more.
class RequestAbandoned implements Exception {
  @override
  String toString() => 'Request abandoned: no longer needed.';
}

Future<Uint8List> _collect(
  Stream<Chunk> chunks, {
  Duration? stall,
  bool Function()? abandon,
}) async {
  final out = BytesBuilder(copy: false);
  // With [stall], a stream that goes quiet that long fails with a
  // TimeoutException (and is cancelled) instead of hanging forever.
  // With [abandon], a request that has not got its first bytes after a few
  // seconds is dropped as soon as nobody wants the result any more.
  final started = Stopwatch()..start();
  final timed = stall == null ? chunks : chunks.timeout(stall);
  final stream = abandon == null
      ? timed
      : _abortable(
          timed,
          () => out.isEmpty && started.elapsed > _abandonAfter && abandon(),
        );
  await for (final c in stream) {
    out.add(c.data);
  }
  return out.takeBytes();
}

const _abandonAfter = Duration(seconds: 3);

/// A download for the models that goes quiet this long is given up on.
const _fileStall = Duration(seconds: 30);

/// [source] until [shouldStop] turns true (checked once a second): then the
/// source is cancelled and the stream fails with [RequestAbandoned].
Stream<T> _abortable<T>(Stream<T> source, bool Function() shouldStop) async* {
  final ctrl = StreamController<T>();
  final sub = source.listen(
    ctrl.add,
    onError: ctrl.addError,
    onDone: ctrl.close,
  );
  final timer = Timer.periodic(const Duration(seconds: 1), (_) {
    if (ctrl.isClosed || !shouldStop()) return;
    sub.cancel();
    ctrl.addError(RequestAbandoned());
    ctrl.close();
  });
  try {
    yield* ctrl.stream;
  } finally {
    timer.cancel();
    await sub.cancel();
  }
}
