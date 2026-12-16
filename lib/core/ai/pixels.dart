import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// An image as RGBA bytes.
class Pixels {
  const Pixels(this.width, this.height, this.rgba);

  final int width;
  final int height;
  final Uint8List rgba;

  /// Decodes an image file, upright.
  static Future<Pixels> decode(Uint8List file) async {
    final codec = await ui.instantiateImageCodec(file);
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) throw StateError('The image cannot be read.');
        return Pixels(image.width, image.height, data.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}

/// A resampling filter.
class Kernel {
  const Kernel(this.support, this.at);

  final double support;
  final double Function(double t) at;

  static const bilinear = Kernel(1, _tent);
  static const catmullRom = Kernel(2, _catmullRom);

  static double _tent(double t) => 1 - t;
  static double _catmullRom(double t) =>
      t < 1 ? (1.5 * t - 2.5) * t * t + 1 : ((-0.5 * t + 2.5) * t - 4) * t + 2;
}

/// Scales the square or rectangle of [src] at [x], [y] to [width] by [height],
/// like golang.org/x/image/draw, which the server uses.
Pixels resample(
  Pixels src,
  int width,
  int height,
  Kernel kernel, {
  int x = 0,
  int y = 0,
  int? srcWidth,
  int? srcHeight,
}) {
  final sw = srcWidth ?? src.width, sh = srcHeight ?? src.height;
  final columns = _weights(sw, width, kernel);
  final rows = _weights(sh, height, kernel);

  // Across first, then down.
  final half = Float64List(width * sh * 3);
  for (var j = 0; j < sh; j++) {
    final line = 4 * ((y + j) * src.width + x);
    for (var i = 0; i < width; i++) {
      final (from, weights) = columns[i];
      var r = 0.0, g = 0.0, b = 0.0;
      for (var k = 0; k < weights.length; k++) {
        final at = line + 4 * (from + k);
        r += src.rgba[at] * weights[k];
        g += src.rgba[at + 1] * weights[k];
        b += src.rgba[at + 2] * weights[k];
      }
      final to = 3 * (j * width + i);
      half[to] = r;
      half[to + 1] = g;
      half[to + 2] = b;
    }
  }

  final out = Uint8List(width * height * 4);
  for (var j = 0; j < height; j++) {
    final (from, weights) = rows[j];
    for (var i = 0; i < width; i++) {
      for (var c = 0; c < 3; c++) {
        var v = 0.0;
        for (var k = 0; k < weights.length; k++) {
          v += half[3 * ((from + k) * width + i) + c] * weights[k];
        }
        out[4 * (j * width + i) + c] = v.round().clamp(0, 255);
      }
      out[4 * (j * width + i) + 3] = 255;
    }
  }
  return Pixels(width, height, out);
}

/// For each destination pixel: the first source one and the weights from there.
List<(int, Float64List)> _weights(int from, int to, Kernel kernel) {
  final scale = from / to;
  final stretch = math.max(scale, 1.0);
  final halfWidth = kernel.support * stretch;
  return List.generate(to, (x) {
    final center = (x + 0.5) * scale - 0.5;
    final first = math.max(0, (center - halfWidth).floor());
    final last = math.min(from, (center + halfWidth).ceil());
    final weights = Float64List(math.max(0, last - first));
    var total = 0.0;
    for (var k = first; k < last; k++) {
      final t = (center - k).abs() / stretch;
      if (t < kernel.support) {
        total += weights[k - first] = kernel.at(t);
      }
    }
    if (total != 0) {
      for (var k = 0; k < weights.length; k++) {
        weights[k] /= total;
      }
    }
    return (first, weights);
  });
}
