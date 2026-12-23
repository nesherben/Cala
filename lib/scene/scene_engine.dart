import 'dart:typed_data';

import 'dither.dart';
import 'noise.dart';
import 'painters/orb_painter.dart';
import 'painters/sea_painter.dart';
import 'painters/sky_painter.dart';
import 'palettes.dart';
import 'scene_params.dart';
import 'tone_buffer.dart';

/// Calcula imágenes de la escena. No depende de la interfaz de Flutter, así que
/// puede generar una imagen suelta (pruebas, futuro widget de inicio).
class SceneEngine {
  SceneEngine(int width, int height)
    : _buffer = ToneBuffer(width, height),
      pixels = Uint32List(width * height);

  static final _noise = Noise(SceneRandom());

  final ToneBuffer _buffer;

  /// Resultado en RGBA. Se reutiliza en cada imagen.
  final Uint32List pixels;

  int get width => _buffer.width;
  int get height => _buffer.height;

  ScenePalette render(SceneState state, double seconds) {
    paintSky(_buffer, state, _noise, seconds);
    final glow = paintOrb(_buffer, state);
    paintSea(_buffer, state, _noise, seconds, glow);
    final palette = ScenePalette.forState(state);
    dither(_buffer, palette, pixels);
    return palette;
  }
}
