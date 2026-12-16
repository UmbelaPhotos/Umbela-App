import 'dart:math' as math;
import 'dart:typed_data';

import 'pixels.dart';

/// The preprocessing of CLIP, the same the server does.
const clipSize = 224;

const _mean = [0.48145466, 0.4578275, 0.40821073];
const _std = [0.26862954, 0.26130258, 0.27577711];

/// The middle square of the photo at 224 pixels, planar RGB.
Float32List clipPixels(Pixels image) {
  final side = math.min(image.width, image.height);
  final square = resample(
    image,
    clipSize,
    clipSize,
    Kernel.catmullRom,
    x: (image.width - side) ~/ 2,
    y: (image.height - side) ~/ 2,
    srcWidth: side,
    srcHeight: side,
  );
  const plane = clipSize * clipSize;
  final out = Float32List(3 * plane);
  for (var i = 0; i < plane; i++) {
    for (var c = 0; c < 3; c++) {
      out[c * plane + i] = (square.rgba[4 * i + c] / 255 - _mean[c]) / _std[c];
    }
  }
  return out;
}

/// The last step of the multilingual text model, which is not in its ONNX file:
/// a 768 to 512 matrix, read from the safetensors file.
Float32List readDense(Uint8List file) {
  final header = ByteData.sublistView(file, 0, 8).getUint64(0, Endian.little);
  final data = ByteData.sublistView(file, 8 + header);
  if (data.lengthInBytes != 4 * 512 * 768) {
    throw const FormatException('not the expected dense layer');
  }
  return Float32List.fromList([
    for (var i = 0; i < 512 * 768; i++) data.getFloat32(4 * i, Endian.little),
  ]);
}

/// The vector of a sentence from the token vectors of the text model: their
/// mean, through [dense], normalized.
Float32List sentenceVector(List<double> tokens, Float32List dense) {
  final count = tokens.length ~/ 768;
  final mean = Float64List(768);
  for (var t = 0; t < count; t++) {
    for (var j = 0; j < 768; j++) {
      mean[j] += tokens[t * 768 + j] / count;
    }
  }
  final out = Float32List(512);
  for (var i = 0; i < 512; i++) {
    var v = 0.0;
    for (var j = 0; j < 768; j++) {
      v += dense[i * 768 + j] * mean[j];
    }
    out[i] = v;
  }
  return normalized(out);
}

Float32List normalized(List<double> v) {
  var norm = 0.0;
  for (final x in v) {
    norm += x * x;
  }
  norm = math.sqrt(norm);
  if (norm == 0) throw StateError('The model returned a zero vector.');
  return Float32List.fromList([for (final x in v) x / norm]);
}

/// The cosine similarity of two normalized vectors.
double similarity(Float32List a, Float32List b) {
  if (a.length != b.length) return 0;
  var dot = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
  }
  return dot;
}

/// Vectors travel as float32, little endian, like the phones and PCs store them.
Uint8List vectorBytes(Float32List v) =>
    v.buffer.asUint8List(0, v.lengthInBytes);

Float32List vectorOf(List<int> bytes) =>
    Uint8List.fromList(bytes).buffer.asFloat32List(0, bytes.length ~/ 4);
