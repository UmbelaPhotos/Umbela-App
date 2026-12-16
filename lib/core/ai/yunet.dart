import 'dart:math' as math;
import 'dart:typed_data';

import 'pixels.dart';

/// YuNet (detection) and the input of AdaFace (recognition), as the server
/// does them.
const detectorSize = 640;
const alignedSize = 112;

const _strides = [8, 16, 32];
const _scoreThreshold = 0.9;
const _nmsThreshold = 0.3;

/// A face found in a photo, in its pixels.
class Detection {
  Detection(this.x1, this.y1, this.x2, this.y2, this.score, this.landmarks);

  final double x1, y1, x2, y2, score;

  /// x, y of right eye, left eye, nose and both mouth corners.
  final List<double> landmarks;
}

/// The photo resized into the top left of a 640x640 input, planar BGR 0-255,
/// and the scale applied.
(Float32List, double) detectorInput(Pixels image) {
  final scale = math.min(
    detectorSize / image.width,
    detectorSize / image.height,
  );
  final w = math.max(1, (image.width * scale).toInt());
  final h = math.max(1, (image.height * scale).toInt());
  final resized = resample(image, w, h, Kernel.bilinear);
  const plane = detectorSize * detectorSize;
  final out = Float32List(3 * plane);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * detectorSize + x, at = 4 * (y * w + x);
      out[i] = resized.rgba[at + 2].toDouble();
      out[plane + i] = resized.rgba[at + 1].toDouble();
      out[2 * plane + i] = resized.rgba[at].toDouble();
    }
  }
  return (out, scale);
}

/// The faces in the outputs of the model, best first, without overlaps.
List<Detection> decodeFaces(Map<String, List<double>> outputs, double scale) {
  final found = <Detection>[];
  for (final stride in _strides) {
    final cls = outputs['cls_$stride']!, obj = outputs['obj_$stride']!;
    final box = outputs['bbox_$stride']!, kps = outputs['kps_$stride']!;
    final cols = detectorSize ~/ stride;
    for (var i = 0; i < cols * cols; i++) {
      final score = math.sqrt(cls[i].clamp(0, 1) * obj[i].clamp(0, 1));
      if (score < _scoreThreshold) continue;
      final r = i ~/ cols, c = i % cols;
      final cx = (c + box[i * 4]) * stride;
      final cy = (r + box[i * 4 + 1]) * stride;
      final w = math.exp(box[i * 4 + 2]) * stride;
      final h = math.exp(box[i * 4 + 3]) * stride;
      found.add(
        Detection(
          (cx - w / 2) / scale,
          (cy - h / 2) / scale,
          (cx + w / 2) / scale,
          (cy + h / 2) / scale,
          score,
          [
            for (var n = 0; n < 5; n++) ...[
              (kps[i * 10 + 2 * n] + c) * stride / scale,
              (kps[i * 10 + 2 * n + 1] + r) * stride / scale,
            ],
          ],
        ),
      );
    }
  }
  found.sort((a, b) => b.score.compareTo(a.score));
  final keep = <Detection>[];
  for (final d in found) {
    if (keep.every((k) => _overlap(d, k) <= _nmsThreshold)) keep.add(d);
  }
  return keep;
}

double _overlap(Detection a, Detection b) {
  final w = math.max(0, math.min(a.x2, b.x2) - math.max(a.x1, b.x1));
  final h = math.max(0, math.min(a.y2, b.y2) - math.max(a.y1, b.y1));
  final both = w * h;
  final union =
      (a.x2 - a.x1) * (a.y2 - a.y1) + (b.x2 - b.x1) * (b.y2 - b.y1) - both;
  return union <= 0 ? 0 : both / union;
}

/// Where the landmarks must land in the aligned crop (ArcFace and AdaFace).
const _template = [
  38.2946, 51.6963, 73.5318, 51.5014, 56.0252, //
  71.7366, 41.5493, 92.3655, 70.7299, 92.2041,
];

/// The face warped to the 112x112 crop AdaFace expects, planar BGR -1 to 1.
Float32List embedderInput(Pixels image, List<double> landmarks) {
  var sx = 0.0, sy = 0.0, dx = 0.0, dy = 0.0;
  for (var i = 0; i < 10; i += 2) {
    sx += landmarks[i] / 5;
    sy += landmarks[i + 1] / 5;
    dx += _template[i] / 5;
    dy += _template[i + 1] / 5;
  }
  var num1 = 0.0, num2 = 0.0, den = 0.0;
  for (var i = 0; i < 10; i += 2) {
    final x = landmarks[i] - sx, y = landmarks[i + 1] - sy;
    final u = _template[i] - dx, v = _template[i + 1] - dy;
    num1 += x * u + y * v;
    num2 += x * v - y * u;
    den += x * x + y * y;
  }
  const plane = alignedSize * alignedSize;
  final out = Float32List(3 * plane)..fillRange(0, 3 * plane, -1);
  if (den == 0) return out;
  final a = num1 / den, b = num2 / den;
  final tx = dx - (a * sx - b * sy), ty = dy - (b * sx + a * sy);
  final norm = a * a + b * b;
  if (norm == 0) return out;

  double at(int x, int y, int c) =>
      x < 0 || y < 0 || x >= image.width || y >= image.height
      ? 0
      : image.rgba[4 * (y * image.width + x) + c].toDouble();

  for (var v = 0; v < alignedSize; v++) {
    for (var u = 0; u < alignedSize; u++) {
      // Where does this output pixel come from?
      final du = u - tx, dv = v - ty;
      final x = (a * du + b * dv) / norm, y = (-b * du + a * dv) / norm;
      final ix = x.floor(), iy = y.floor();
      final fx = x - ix, fy = y - iy;
      for (var c = 0; c < 3; c++) {
        final value =
            (1 - fx) * (1 - fy) * at(ix, iy, c) +
            fx * (1 - fy) * at(ix + 1, iy, c) +
            (1 - fx) * fy * at(ix, iy + 1, c) +
            fx * fy * at(ix + 1, iy + 1, c);
        // BGR.
        out[(2 - c) * plane + v * alignedSize + u] =
            ((value + 0.5).floor() - 127.5) / 127.5;
      }
    }
  }
  return out;
}
