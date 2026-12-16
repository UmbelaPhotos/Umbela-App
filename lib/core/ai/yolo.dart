import 'dart:math' as math;
import 'dart:typed_data';

import '../../gen/v1/item.pb.dart';
import 'pixels.dart';

/// The Ultralytics detection and classification models of the user, fed and
/// read as the server does them.
const _overlapThreshold = 0.45;
const _maxClasses = 5;

/// Where the photo ended up inside the input of a detector.
typedef Placement = ({int left, int top, int width, int height});

/// The photo centered over gray, keeping its aspect ratio; planar RGB from 0
/// to 1.
(Float32List, Placement) detectionInput(Pixels image, int width, int height) {
  final scale = math.min(width / image.width, height / image.height);
  final w = math.max(1, (image.width * scale).round());
  final h = math.max(1, (image.height * scale).round());
  final at = (
    left: (width - w) ~/ 2,
    top: (height - h) ~/ 2,
    width: w,
    height: h,
  );
  final resized = resample(image, w, h, Kernel.bilinear);
  final plane = width * height;
  final out = Float32List(3 * plane)..fillRange(0, 3 * plane, 114 / 255);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final to = (at.top + y) * width + at.left + x, from = 4 * (y * w + x);
      for (var c = 0; c < 3; c++) {
        out[c * plane + to] = resized.rgba[from + c] / 255;
      }
    }
  }
  return (out, at);
}

/// The center of the photo, with the aspect ratio of the input, filling it.
Float32List classificationInput(Pixels image, int width, int height) {
  final scale = math.max(width / image.width, height / image.height);
  final w = math.max(1, (width / scale).round());
  final h = math.max(1, (height / scale).round());
  final resized = resample(
    image,
    width,
    height,
    Kernel.bilinear,
    x: (image.width - w) ~/ 2,
    y: (image.height - h) ~/ 2,
    srcWidth: w,
    srcHeight: h,
  );
  final plane = width * height;
  final out = Float32List(3 * plane);
  for (var i = 0; i < plane; i++) {
    for (var c = 0; c < 3; c++) {
      out[c * plane + i] = resized.rgba[4 * i + c] / 255;
    }
  }
  return out;
}

/// The objects in the output of a detector, best first, without overlaps. It
/// has a column per candidate: center, size and the score of every class.
List<FoundObject> decodeObjects(
  List<double> out,
  ModelItem model,
  Placement at,
) {
  final rows = 4 + model.labels.length;
  if (out.length % rows != 0) throw StateError('Unexpected model output.');
  final n = out.length ~/ rows;
  final found = <({List<double> box, int label, double score})>[];
  for (var i = 0; i < n; i++) {
    var label = 0, score = 0.0;
    for (var c = 0; c < model.labels.length; c++) {
      final s = out[(4 + c) * n + i];
      if (s > score) {
        label = c;
        score = s;
      }
    }
    if (score < model.threshold) continue;
    final cx = out[i], cy = out[n + i];
    final w = out[2 * n + i], h = out[3 * n + i];
    found.add((
      box: [cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2],
      label: label,
      score: score,
    ));
  }
  found.sort((a, b) => b.score.compareTo(a.score));
  final keep = <({List<double> box, int label, double score})>[];
  for (final o in found) {
    if (keep.every(
      (k) => k.label != o.label || _overlap(k.box, o.box) <= _overlapThreshold,
    )) {
      keep.add(o);
    }
  }
  double inside(double v, int offset, int size) =>
      ((v - offset) / size).clamp(0, 1).toDouble();
  return [
    for (final o in keep)
      FoundObject(
        label: model.labels[o.label],
        confidence: o.score,
        minX: inside(o.box[0], at.left, at.width),
        minY: inside(o.box[1], at.top, at.height),
        maxX: inside(o.box[2], at.left, at.width),
        maxY: inside(o.box[3], at.top, at.height),
      ),
  ];
}

/// The most likely classes, best first. The export already returns
/// probabilities.
List<FoundClass> decodeClasses(List<double> out, ModelItem model) {
  if (out.length != model.labels.length) {
    throw StateError('Unexpected model output.');
  }
  final classes = [
    for (var i = 0; i < out.length; i++)
      if (out[i] >= model.threshold)
        FoundClass(label: model.labels[i], confidence: out[i]),
  ]..sort((a, b) => b.confidence.compareTo(a.confidence));
  return classes.take(_maxClasses).toList();
}

double _overlap(List<double> a, List<double> b) {
  final w = math.max(0, math.min(a[2], b[2]) - math.max(a[0], b[0]));
  final h = math.max(0, math.min(a[3], b[3]) - math.max(a[1], b[1]));
  final both = w * h;
  final union =
      (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - both;
  return union <= 0 ? 0 : both / union;
}
