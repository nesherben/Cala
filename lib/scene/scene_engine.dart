import 'dart:typed_data';

import 'dither.dart';
import 'painters/digit_painter.dart';
import 'painters/front_painter.dart';
import 'painters/land_painter.dart';
import 'painters/orb_painter.dart';
import 'painters/sea_painter.dart';
import 'painters/sky_painter.dart';
import 'palettes.dart';
import 'scene_params.dart';
import 'scenery.dart';
import 'tone_buffer.dart';

/// La temperatura que va dentro de la imagen: dónde, de qué alto y, si está
/// cambiando, desde cuál.
typedef TemperatureLabel = ({
  int value,
  int top,
  int left,
  int size,
  int? from,
  double progress,
});

/// Calcula imágenes de la escena. No depende de la interfaz de Flutter, así que
/// puede generar una imagen suelta (pruebas, compartir, widget de inicio).
///
/// La composición se adapta al ancho y al alto: en cada formato sale entera.
class SceneEngine {
  SceneEngine(int width, int height)
    : _buffer = ToneBuffer(width, height),
      _land = ToneBuffer(width, height),
      pixels = Uint32List(width * height);

  static final _scenery = Scenery();

  final ToneBuffer _buffer, _land;
  LandLook? _look;

  /// Resultado en RGBA. Se reutiliza en cada imagen.
  final Uint32List pixels;

  int get width => _buffer.width;
  int get height => _buffer.height;

  ScenePalette render(
    SceneState state,
    double seconds, {
    TemperatureLabel? temperature,
  }) {
    final Scenery(:noise, :stars, :drops) = _scenery;
    final b = _buffer;
    final glow = orbGlow(b, state);
    paintSky(b, state, noise, seconds);
    paintStars(b, state, stars, seconds);
    if (glow != null) paintOrb(b, state, glow);
    paintClouds(b, state, _scenery, seconds);
    paintLightning(b, state, noise, seconds);
    paintGulls(b, state, seconds);
    _copyLand(landLook(b, state, glow));
    paintBeam(b, state, noise, seconds);
    paintSea(b, state, noise, seconds, glow);
    paintShore(b, state, noise, seconds);
    paintBoats(b, state, seconds);
    paintFog(b, state, noise, seconds);
    paintPrecipitation(b, state, drops, seconds);
    paintForeground(b, state, noise, seconds);
    if (temperature case final t?) {
      paintTemperature(
        b,
        t.value,
        top: t.top,
        left: t.left,
        size: t.size,
        from: t.from,
        progress: t.progress,
      );
    }
    final palette = ScenePalette.forState(state);
    dither(b, palette, pixels);
    return palette;
  }

  void _copyLand(LandLook look) {
    if (look != _look) {
      paintLand(_land, look, _scenery.noise);
      _look = look;
    }
    final from = _land.tones, to = _buffer.tones;
    for (var i = 0, end = _buffer.horizon * width; i < end; i++) {
      if (from[i] >= 0) to[i] = from[i];
    }
  }
}
