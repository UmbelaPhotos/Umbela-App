import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// The placeholder of a photo, from its thumbnail. Empty when the image cannot
/// be read.
Future<String> blurhashOf(Uint8List image) async {
  try {
    final codec = await ui.instantiateImageCodec(image, targetWidth: 32);
    final frame = (await codec.getNextFrame()).image;
    try {
      final data = await frame.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return '';
      return encodeBlurhash(
        data.buffer.asUint8List(),
        frame.width,
        frame.height,
      );
    } finally {
      frame.dispose();
      codec.dispose();
    }
  } catch (_) {
    return '';
  }
}

const _chars =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
    r'#$%*+,-.:;=?@[]^_{|}~';

String _base83(int value, int length) => [
  for (var i = 1; i <= length; i++)
    _chars[value ~/ pow(83, length - i).toInt() % 83],
].join();

double _toLinear(int value) {
  final x = value / 255;
  return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4).toDouble();
}

int _toSrgb(double value) {
  final x = value.clamp(0.0, 1.0);
  return x <= 0.0031308
      ? (x * 12.92 * 255 + 0.5).floor()
      : ((1.055 * pow(x, 1 / 2.4) - 0.055) * 255 + 0.5).floor();
}

/// The BlurHash algorithm (blurha.sh) over RGBA pixels, with 4x3 components
/// like the server's.
String encodeBlurhash(
  Uint8List rgba,
  int width,
  int height, {
  int x = 4,
  int y = 3,
}) {
  final factors = <List<double>>[];
  for (var j = 0; j < y; j++) {
    for (var i = 0; i < x; i++) {
      final norm = i == 0 && j == 0 ? 1.0 : 2.0;
      var r = 0.0, g = 0.0, b = 0.0;
      for (var py = 0; py < height; py++) {
        for (var px = 0; px < width; px++) {
          final basis =
              norm * cos(pi * i * px / width) * cos(pi * j * py / height);
          final at = 4 * (py * width + px);
          r += basis * _toLinear(rgba[at]);
          g += basis * _toLinear(rgba[at + 1]);
          b += basis * _toLinear(rgba[at + 2]);
        }
      }
      final scale = 1 / (width * height);
      factors.add([r * scale, g * scale, b * scale]);
    }
  }

  final dc = factors.first;
  final ac = factors.sublist(1);
  final out = StringBuffer(_base83((x - 1) + (y - 1) * 9, 1));

  var maximum = 1.0;
  if (ac.isEmpty) {
    out.write(_base83(0, 1));
  } else {
    final actual = ac.expand((f) => f).map((v) => v.abs()).reduce(max);
    final quantised = (actual * 166 - 0.5).floor().clamp(0, 82);
    maximum = (quantised + 1) / 166;
    out.write(_base83(quantised, 1));
  }
  out.write(
    _base83((_toSrgb(dc[0]) << 16) + (_toSrgb(dc[1]) << 8) + _toSrgb(dc[2]), 4),
  );

  int quantise(double v) {
    final scaled = v / maximum;
    final root = scaled.sign * sqrt(scaled.abs());
    return (root * 9 + 9.5).floor().clamp(0, 18);
  }

  for (final f in ac) {
    out.write(
      _base83(
        quantise(f[0]) * 19 * 19 + quantise(f[1]) * 19 + quantise(f[2]),
        2,
      ),
    );
  }
  return out.toString();
}
