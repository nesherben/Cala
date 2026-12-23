import 'dart:io';
import 'dart:typed_data';

import '../scene/scene_colors.dart';

/// PNG de cinco colores con 4 bits por píxel. Es propio porque el de Flutter no
/// funciona en un isolate, y ocupa mucho menos que uno en color real.
Uint8List encodeIndexedPng(
  Uint32List pixels,
  int width,
  int height,
  SceneColors colors,
) {
  // La escena sale en RGBA de bytes; en enteros, el rojo es el byte bajo.
  final index = {
    for (var i = 4; i >= 0; i--)
      0xFF000000 |
              (colors.argb[i] & 255) << 16 |
              (colors.argb[i] >> 8 & 255) << 8 |
              (colors.argb[i] >> 16 & 255):
          i,
  };
  final stride = (width + 1) ~/ 2 + 1;
  final raw = Uint8List(stride * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      raw[y * stride + 1 + x ~/ 2] |=
          index[pixels[y * width + x]]! << (x.isEven ? 4 : 0);
    }
  }
  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 4)
    ..setUint8(9, 3);
  final out = BytesBuilder()
    ..add(const [137, 80, 78, 71, 13, 10, 26, 10])
    ..add(pngChunk('IHDR', header.buffer.asUint8List()))
    ..add(
      pngChunk('PLTE', [
        for (final c in colors.argb) ...[c >> 16 & 255, c >> 8 & 255, c & 255],
      ]),
    )
    ..add(pngChunk('IDAT', zlib.encode(raw)))
    ..add(pngChunk('IEND', const []));
  return out.takeBytes();
}

final _crcTable = Uint32List.fromList([
  for (var n = 0; n < 256; n++)
    [for (var k = 0; k < 8; k++) k]
        .fold(n, (c, _) => c.isOdd ? 0xEDB88320 ^ (c >> 1) : c >> 1),
]);

Uint8List pngChunk(String type, List<int> data) {
  final body = [...type.codeUnits, ...data];
  var crc = 0xFFFFFFFF;
  for (final b in body) {
    crc = _crcTable[(crc ^ b) & 255] ^ (crc >> 8);
  }
  final out = ByteData(body.length + 8)..setUint32(0, data.length);
  final bytes = out.buffer.asUint8List()..setAll(4, body);
  out.setUint32(body.length + 4, crc ^ 0xFFFFFFFF);
  return bytes;
}
