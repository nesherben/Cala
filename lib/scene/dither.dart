import 'dart:typed_data';

import 'detail.dart';
import 'palettes.dart';
import 'scene_params.dart';
import 'tone_buffer.dart';

const _bayer = [
  0, 32, 8, 40, 2, 34, 10, 42, 48, 16, 56, 24, 50, 18, 58, 26, //
  12, 44, 4, 36, 14, 46, 6, 38, 60, 28, 52, 20, 62, 30, 54, 22, //
  3, 35, 11, 43, 1, 33, 9, 41, 51, 19, 59, 27, 49, 17, 57, 25, //
  15, 47, 7, 39, 13, 45, 5, 37, 63, 31, 55, 23, 61, 29, 53, 21, //
];

final _threshold = Float64List.fromList([
  for (final v in _bayer) (v + .5) / 64,
]);

/// Umbral de la trama en ese punto, entre 0 y 1.
double bayerAt(int x, int y) => _threshold[(y & 7) * 8 + (x & 7)];

/// Convierte cada tono en uno de los cinco colores, con trama Bayer 8×8.
///
/// [out] se lee como `PixelFormat.rgba8888`. Android e iOS son little-endian,
/// así que en cada entero de 32 bits el rojo es el byte bajo.
void dither(ToneBuffer b, ScenePalette palette, Uint32List out) {
  final colors = paletteInks(palette);
  final tones = b.tones, threshold = _threshold;
  final w = b.width, h = b.height;
  for (var y = 0, p = 0; y < h; y++) {
    final row = (y & 7) * 8;
    for (var x = 0; x < w; x++, p++) {
      final v = tones[p] * 4;
      var i = v.toInt();
      if (v - i > threshold[row + (x & 7)]) i++;
      out[p] = colors[i > 4 ? 4 : i];
    }
  }
}

/// Acabado de los widgets, el mismo en todos: la trama, solo en mitad de cada cambio de
/// tono. En todo lo demás se comía las casas y el agua era puntillo. [amount] baja a 0 de
/// noche: los tonos están tan juntos que los edificios se fundían con el cielo.
void settle(ToneBuffer b, [double amount = 1]) {
  if (amount <= 0) return;
  final t = b.tones;
  for (var p = 0; p < t.length; p++) {
    final v = t[p].clamp(0.0, 1.0) * 4, low = v.floorToDouble();
    final flat = low + smoothstep(.15, .85, v - low);
    t[p] = (v + (flat - v) * amount) / 4;
  }
}
