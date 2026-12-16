import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../../gen/v1/item.pb.dart';
import '../../gen/v1/sync.connect.client.dart';
import 'clip.dart';
import 'model_store.dart';
import 'pixels.dart';
import 'wordpiece.dart';
import 'yolo.dart';
import 'yunet.dart';

/// A face of a photo, its box from 0 to 1.
class FoundFace {
  const FoundFace({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
    required this.confidence,
    required this.embedding,
  });

  final double minX, minY, maxX, maxY, confidence;
  final Float32List embedding;
}

/// What the models see in a photo. [vector] is null when it was not asked for or
/// the photo could not be read.
class Analysis {
  const Analysis({this.vector, this.faces = const [], this.results = const []});

  final Float32List? vector;
  final List<FoundFace> faces;

  /// One for each of the user's models that ran.
  final List<ModelResult> results;
}

/// A model of the user, on the phone.
class OwnModel {
  const OwnModel(this.id, this.item, this.path);

  final String id;
  final ModelItem item;
  final String path;
}

/// Runs the models on the phone.
abstract class AiEngine {
  /// The bundled models that are on and here. With a [server], those on and
  /// missing are downloaded first.
  Future<Set<BuiltIn>> ready([Future<SyncServiceClient> Function()? server]);

  /// The bundled models the user turned off.
  Future<Set<BuiltIn>> off();

  /// The bundled models whose files are on the phone.
  Future<Set<BuiltIn>> here();

  Future<void> download(
    BuiltIn model,
    Future<SyncServiceClient> Function() server,
  );

  Future<void> setOn(BuiltIn model, bool on);

  /// Runs on a photo the bundled models asked for, which must be ready, and
  /// those of the user in [own].
  Future<Analysis> analyze(
    Uint8List image, {
    bool faces = false,
    bool search = false,
    List<OwnModel> own = const [],
  });

  /// The vector of a sentence, to compare with those of the photos.
  Future<Float32List> encodeText(
    String text,
    Future<SyncServiceClient> Function() server,
  );

  /// Whether the network is one for big downloads.
  Future<bool> mayDownload();

  /// The file of a model of the user, see [ModelStore.own].
  Future<String> ownFile(
    String id,
    Directory folder,
    ModelItem item,
    Future<List<int>> Function(String name) part,
  );

  /// The file of a model of the user is about to be deleted.
  Future<void> forget(String path);
}

class OnnxAiEngine implements AiEngine {
  OnnxAiEngine(this.store);

  final ModelStore store;

  /// By [Model], or by the path of a model of the user.
  final _sessions = <Object, Future<OrtSession>>{};
  WordPiece? _tokenizer;
  Float32List? _dense;

  Future<OrtSession> _session(Object key, Future<String> Function() path) {
    final open = _sessions[key];
    if (open != null) return open;
    final session = path().then((p) => OnnxRuntime().createSession(p));
    _sessions[key] = session;
    // A failed download is tried again the next time.
    session.then(
      (_) {},
      onError: (Object _) {
        _sessions.remove(key);
      },
    );
    return session;
  }

  Future<OrtSession> _bundled(Model model) =>
      _session(model, () => store.get(model));

  Future<void> _close(Object key) async {
    try {
      await (await _sessions.remove(key))?.close();
    } catch (e) {
      debugPrint('could not close a model: $e');
    }
  }

  /// Runs [session] on float tensors and returns every output.
  Future<Map<String, List<double>>> _run(
    OrtSession session,
    Float32List input,
    List<int> shape,
  ) async {
    final value = await OrtValue.fromList(input, shape);
    try {
      final outputs = await session.run({session.inputNames.first: value});
      return {
        for (final MapEntry(:key, value: output) in outputs.entries)
          key: await _floats(output),
      };
    } finally {
      await value.dispose();
    }
  }

  Future<List<double>> _floats(OrtValue value) async {
    try {
      return (await value.asFlattenedList()).cast<double>();
    } finally {
      await value.dispose();
    }
  }

  @override
  Future<Analysis> analyze(
    Uint8List image, {
    bool faces = false,
    bool search = false,
    List<OwnModel> own = const [],
  }) async {
    final detector = faces ? await _bundled(Model.faceDetector) : null;
    final embedder = faces ? await _bundled(Model.faceEmbedder) : null;
    final encoder = search ? await _bundled(Model.image) : null;

    final Pixels pixels;
    try {
      pixels = await Pixels.decode(image);
    } catch (_) {
      // A damaged photo is marked as done, not tried forever.
      return Analysis(
        results: [for (final m in own) ModelResult(modelId: m.id)],
      );
    }

    Float32List? vector;
    if (encoder != null) {
      final clip = await Isolate.run(() => clipPixels(pixels));
      final out = await _run(encoder, clip, [1, 3, clipSize, clipSize]);
      vector = normalized(out.values.single);
    }
    return Analysis(
      vector: vector,
      faces: detector == null
          ? const []
          : await _faces(pixels, detector, embedder!),
      results: [for (final model in own) await _label(pixels, model)],
    );
  }

  Future<List<FoundFace>> _faces(
    Pixels pixels,
    OrtSession detector,
    OrtSession embedder,
  ) async {
    final (input, scale) = await Isolate.run(() => detectorInput(pixels));
    final found = decodeFaces(
      await _run(detector, input, [1, 3, detectorSize, detectorSize]),
      scale,
    );
    final faces = <FoundFace>[];
    for (final face in found) {
      final aligned = embedderInput(pixels, face.landmarks);
      final out = await _run(embedder, aligned, [
        1,
        3,
        alignedSize,
        alignedSize,
      ]);
      double inside(double v, int side) => (v / side).clamp(0, 1).toDouble();
      faces.add(
        FoundFace(
          minX: inside(face.x1, pixels.width),
          minY: inside(face.y1, pixels.height),
          maxX: inside(face.x2, pixels.width),
          maxY: inside(face.y2, pixels.height),
          confidence: face.score,
          embedding: normalized(out.values.single),
        ),
      );
    }
    return faces;
  }

  Future<ModelResult> _label(Pixels pixels, OwnModel model) async {
    final session = await _session(model.path, () async => model.path);
    final width = model.item.inputWidth, height = model.item.inputHeight;
    final shape = [1, 3, height, width];
    if (model.item.detection) {
      final (input, at) = await Isolate.run(
        () => detectionInput(pixels, width, height),
      );
      final out = await _run(session, input, shape);
      return ModelResult(
        modelId: model.id,
        objects: decodeObjects(out.values.first, model.item, at),
      );
    }
    final input = await Isolate.run(
      () => classificationInput(pixels, width, height),
    );
    final out = await _run(session, input, shape);
    return ModelResult(
      modelId: model.id,
      classes: decodeClasses(out.values.first, model.item),
    );
  }

  @override
  Future<bool> mayDownload() => store.mayDownload();

  @override
  Future<Set<BuiltIn>> off() => store.off();

  @override
  Future<Set<BuiltIn>> here() async {
    final here = <BuiltIn>{};
    for (final builtIn in BuiltIn.values) {
      final files = await Future.wait(builtIn.models.map(store.has));
      if (!files.contains(false)) here.add(builtIn);
    }
    return here;
  }

  @override
  Future<void> download(
    BuiltIn builtIn,
    Future<SyncServiceClient> Function() server,
  ) async {
    for (final model in builtIn.models) {
      await store.get(model, server);
    }
  }

  @override
  Future<void> setOn(BuiltIn builtIn, bool on) async {
    if (!on) {
      for (final model in builtIn.models) {
        await _close(model);
      }
      if (builtIn == BuiltIn.textSearch) {
        _tokenizer = null;
        _dense = null;
      }
    }
    await store.setOn(builtIn, on);
  }

  @override
  Future<Set<BuiltIn>> ready([
    Future<SyncServiceClient> Function()? server,
  ]) async {
    final off = await store.off();
    final ready = <BuiltIn>{};
    for (final builtIn in BuiltIn.values) {
      if (off.contains(builtIn)) {
        // What a download finished after it was turned off.
        await store.delete(builtIn);
        continue;
      }
      try {
        if (server == null) {
          for (final model in builtIn.models) {
            await store.get(model);
          }
        } else {
          await download(builtIn, server);
        }
        ready.add(builtIn);
      } catch (e) {
        debugPrint('the model of ${builtIn.name} is not ready: $e');
      }
    }
    return ready;
  }

  @override
  Future<String> ownFile(
    String id,
    Directory folder,
    ModelItem item,
    Future<List<int>> Function(String name) part,
  ) => store.own(id, folder, item, part);

  @override
  Future<void> forget(String path) async {
    await _close(path);
    store.forget(path);
  }

  @override
  Future<Float32List> encodeText(
    String text,
    Future<SyncServiceClient> Function() server,
  ) async {
    for (final model in BuiltIn.textSearch.models) {
      if (await store.has(model)) continue;
      // Too big to make the search screen wait for it.
      ready(server).then((_) {}, onError: (Object _) {});
      throw StateError(
        'The search model is still downloading (only over Wi-Fi). '
        'Try again in a few minutes.',
      );
    }
    final session = await _bundled(Model.text);
    _tokenizer ??= WordPiece(
      await File(await store.get(Model.vocab)).readAsString(),
    );
    _dense ??= readDense(
      await File(await store.get(Model.dense)).readAsBytes(),
    );
    final ids = Int64List.fromList(_tokenizer!.encode(text));
    final input = await OrtValue.fromList(ids, [1, ids.length]);
    final mask = await OrtValue.fromList(
      Int64List(ids.length)..fillRange(0, ids.length, 1),
      [1, ids.length],
    );
    try {
      final outputs = await session.run({
        'input_ids': input,
        'attention_mask': mask,
      });
      return sentenceVector(await _floats(outputs.values.first), _dense!);
    } finally {
      await input.dispose();
      await mask.dispose();
    }
  }
}
