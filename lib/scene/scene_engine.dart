import 'dart:typed_data';

import 'dither.dart';
import 'painters/air_painter.dart';
import 'painters/front_painter.dart';
import 'painters/orb_painter.dart';
import 'painters/sea_painter.dart';
import 'painters/shore_painter.dart';
import 'painters/sky_painter.dart';
import 'palettes.dart';
import 'scene_params.dart';
import 'scenery.dart';
import 'tone_buffer.dart';

/// Calcula imágenes de la escena. No depende de la interfaz de Flutter, así que
/// puede generar una imagen suelta (pruebas, widget de inicio).
class SceneEngine {
  SceneEngine(int width, int height)
    : _buffer = ToneBuffer(width, height),
      pixels = Uint32List(width * height);

  static final _scenery = Scenery();

  final ToneBuffer _buffer;

  /// Resultado en RGBA. Se reutiliza en cada imagen.
  final Uint32List pixels;

  int get width => _buffer.width;
  int get height => _buffer.height;

  /// [temperature] es `null` si no hay dato o si no debe verse.
  /// [temperatureTop] y [temperatureLeft] dicen dónde van los dígitos; por
  /// defecto, donde en el prototipo.
  ScenePalette render(
    SceneState state,
    double seconds, {
    int? temperature,
    int? temperatureTop,
    int temperatureLeft = 9,
  }) {
    final Scenery(:noise, :stars, :clouds, :drops) = _scenery;
    final b = _buffer;
    paintSky(b, state, noise, seconds);
    paintStars(b, state, stars, seconds);
    final glow = paintOrb(b, state);
    paintHills(b, state, noise);
    paintClouds(b, state, clouds, seconds);
    paintLightning(b, state, noise, seconds);
    paintSea(b, state, noise, seconds, glow);
    paintBoat(b, seconds);
    paintCliff(b, state, noise, seconds);
    paintVillage(b, state, noise);
    paintLighthouse(b, state, noise, seconds);
    paintFog(b, state, noise, seconds);
    paintForeground(b, state, noise, seconds);
    paintPrecipitation(b, state, noise, drops, seconds);
    if (temperature != null) {
      paintTemperature(
        b,
        temperature,
        temperatureTop ?? (height * .17).round(),
        left: temperatureLeft,
      );
    }
    final palette = ScenePalette.forState(state);
    dither(b, palette, pixels);
    return palette;
  }
}
