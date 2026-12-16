import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../gen/v1/item.pb.dart' show ModelItem;
import '../../gen/v1/sync.connect.client.dart';
import '../../gen/v1/sync.pb.dart';
import '../activity.dart';

/// A model file the app runs. It comes from the server, which is not trusted
/// with it: its SHA-256 is fixed here and checked before every use.
enum Model {
  faceDetector(
    'yunet.onnx',
    'ebafce4e3c118d6554634be5c27ab333b4c047a9a8c3faf1d7cf93101c22f0f0',
    229738,
  ),
  faceEmbedder(
    'adaface_ir_18.onnx',
    '6b6a35772fb636cdd4fa86520c1a259d0c41472a76f70f802b351837a00d9870',
    96105345,
  ),
  image(
    'clip_vision.onnx',
    'b95448754a6ae56964ec80c570c80bb9863787ee85f51b664abed8c0e5f22a7a',
    88648915,
  ),
  text(
    'clip_text.onnx',
    '3bed77e83926519660b5c0833cb3321cfde952331edec4f7d501c7d384b8a8a7',
    135336307,
  ),
  dense(
    'clip_dense.safetensors',
    'd12568dc7300970a4d3dbb49068ad16cd89b99840b74b026f8e48071e9414f74',
    1572984,
  ),
  vocab(
    'clip_vocab.txt',
    'fe0fda7c425b48c516fc8f160d594c8022a0808447475c1a7c6d6479763f310c',
    995526,
  );

  const Model(this.file, this.hash, this.size);

  final String file;
  final String hash;

  /// In bytes, to tell how far its download is.
  final int size;

  /// What the face recognition is marked with, and the search.
  static final faceId = faceEmbedder.hash;
  static final searchId = image.hash;
}

/// What the user can turn off among the models that come with the app.
enum BuiltIn {
  faceDetection('YuNet', [Model.faceDetector]),
  faceRecognition('AdaFace IR-18', [Model.faceEmbedder]),
  imageSearch('CLIP ViT-B/32', [Model.image]),
  textSearch('CLIP multilingual', [Model.text, Model.dense, Model.vocab]);

  const BuiltIn(this.label, this.models);

  /// The name of its model.
  final String label;
  final List<Model> models;
}

/// The models on the phone. Those of the app are public and those of the user
/// were decrypted for this phone: they are kept as ONNX files, and checked
/// against their SHA-256 before every use.
class ModelStore {
  ModelStore({required this.folder, required this.mayDownload, this.activity});

  final Future<Directory> Function() folder;

  /// Whether the network is one for big downloads (Wi-Fi or cable).
  final Future<bool> Function() mayDownload;

  final ActivityController? activity;

  static const _stall = Duration(minutes: 1);
  static const _noWifi = 'The models are only downloaded over Wi-Fi.';
  static const _wrong = 'The server sent a model that is not the expected one.';

  final _fetching = <Object, Future<String>>{};
  final _checked = <Object, String>{};
  Set<BuiltIn>? _off;

  /// The model (id and name) and the bytes got and wanted of each download.
  final _running = <Object, (String, String, int, int)>{};

  void _progress(Object key, String id, String name, int got, int all) {
    _running[key] = (id, name, got, all);
    _report();
  }

  void _ended(Object key) {
    _running.remove(key);
    _report();
  }

  void _report() {
    if (_running.isEmpty) return activity?.done(Activity.model);
    final got = _running.values.fold(0, (sum, r) => sum + r.$3);
    final all = _running.values.fold(0, (sum, r) => sum + r.$4);
    activity?.report(
      Activity.model,
      min(got / all, 1),
      name: {for (final r in _running.values) r.$2}.join(', '),
      ids: {for (final r in _running.values) r.$1},
    );
  }

  Future<File> _file(Model model) async =>
      File('${(await folder()).path}/${model.file}');

  Future<File> _offFile() async => File('${(await folder()).path}/off');

  /// The ones the user turned off.
  Future<Set<BuiltIn>> off() async {
    if (_off case final off?) return off;
    final file = await _offFile();
    final names = await file.exists()
        ? await file.readAsLines()
        : const <String>[];
    return _off ??= {
      for (final b in BuiltIn.values)
        if (names.contains(b.name)) b,
    };
  }

  Future<void> setOn(BuiltIn builtIn, bool on) async {
    final set = await off();
    on ? set.remove(builtIn) : set.add(builtIn);
    final file = await _offFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(set.map((b) => b.name).join('\n'));
    if (!on) await delete(builtIn);
  }

  /// Removes its files from the phone.
  Future<void> delete(BuiltIn builtIn) async {
    for (final model in builtIn.models) {
      _checked.remove(model);
      final file = await _file(model);
      await deleteModelFile(file.path);
    }
  }

  static Future<void> deleteModelFile(String path) async {
    for (final file in [File(path), File('$path.part')]) {
      if (await file.exists()) await file.delete();
    }
  }

  Future<bool> has(Model model) async => (await _file(model)).exists();

  /// One download or check of each file at a time.
  Future<String> _once(Object key, Future<String> Function() get) async {
    final done = _checked[key];
    if (done != null) return done;
    // A block body: returning the removed future would wait on itself.
    return _fetching[key] ??= get()
        .then((path) => _checked[key] = path)
        .whenComplete(() {
          _fetching.remove(key);
        });
  }

  /// The path of the checked file, downloading it first when missing and there
  /// is a [server] to ask. A download cut short goes on from where it was.
  Future<String> get(
    Model model, [
    Future<SyncServiceClient> Function()? server,
  ]) => _once(model, () async {
    final file = await _file(model);
    if (await _isThe(file, model.hash)) return file.path;
    if (server == null) throw StateError('The model is not on the phone.');
    if (!await mayDownload()) throw StateError(_noWifi);
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    final offset = await part.exists() ? await part.length() : 0;
    final sink = part.openWrite(mode: FileMode.append);
    final of = BuiltIn.values.firstWhere((b) => b.models.contains(model));
    try {
      try {
        var received = offset;
        _progress(model, of.name, of.label, received, model.size);
        final chunks = (await server()).getModel(
          GetModelRequest(name: model.file, offset: Int64(offset)),
        );
        await for (final chunk in chunks.timeout(_stall)) {
          sink.add(chunk.data);
          received += chunk.data.length;
          _progress(model, of.name, of.label, received, model.size);
        }
      } finally {
        await sink.close();
      }
      // It counts as downloading until it is checked and in place.
      return await _keep(part, file, model.hash);
    } finally {
      _ended(model);
    }
  });

  /// The path of a model of the user, put together in [into] from its encrypted
  /// parts, which [part] downloads and opens. A download cut short goes on from
  /// the last whole part.
  Future<String> own(
    String id,
    Directory into,
    ModelItem item,
    Future<List<int>> Function(String name) part,
  ) {
    final file = File('${into.path}/${item.sha256}.onnx');
    return _once(file.path, () async {
      if (await _isThe(file, item.sha256)) return file.path;
      if (!await mayDownload()) throw StateError(_noWifi);
      await into.create(recursive: true);
      final partial = File('${file.path}.part');
      final size = item.size.toInt();
      final have = await partial.exists() ? await partial.length() : 0;
      final whole = item.partSize > 0 ? have ~/ item.partSize : 0;
      var received = whole * item.partSize;
      final open = await partial.open(mode: FileMode.append);
      try {
        try {
          await open.truncate(received);
          _progress(file.path, id, item.name, received, size);
          for (final name in item.partNames.skip(whole)) {
            final data = await part(name);
            await open.writeFrom(data);
            received += data.length;
            _progress(file.path, id, item.name, received, size);
          }
        } finally {
          await open.close();
        }
        return await _keep(partial, file, item.sha256);
      } catch (e) {
        debugPrint('could not download ${item.name}: $e');
        rethrow;
      } finally {
        _ended(file.path);
      }
    });
  }

  static Future<bool> _isThe(File file, String hash) async {
    if (!await file.exists()) return false;
    if (await _hashOf(file.path) == hash) return true;
    await file.delete();
    return false;
  }

  static Future<String> _keep(File part, File file, String hash) async {
    if (await _hashOf(part.path) != hash) {
      await part.delete();
      throw StateError(_wrong);
    }
    await part.rename(file.path);
    return file.path;
  }

  /// Forgets that a file was checked: it is gone.
  void forget(String path) => _checked.remove(path);

  static Future<String> _hashOf(String path) => Isolate.run(
    () async => (await sha256.bind(File(path).openRead()).first).toString(),
  );
}
