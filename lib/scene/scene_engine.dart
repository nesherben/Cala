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
  String unit,
});

/// Calcula imágenes de la escena. No depende de la interfaz de Flutter, así que
/// puede generar una imagen suelta (pruebas, compartir, widget de inicio).
///
/// La composición se adapta al ancho y al alto: en cada formato sale entera.
class SceneEngine {
  SceneEngine(int width, int height, {bool round = false})
    : _buffer = ToneBuffer(width, height, round: round),
      _land = ToneBuffer(width, height, round: round),
      _base = ToneBuffer(width, height, round: round),
      pixels = Uint32List(width * height);

  static final _scenery = Scenery();

  final ToneBuffer _buffer, _land, _base;
  Object? _drawn;
  late final _relief = landRelief(_land, _scenery.noise);
  LandLook? _look;
  Glow? _glow;

  /// Resultado en RGBA. Se reutiliza en cada imagen.
  final Uint32List pixels;

  int get width => _buffer.width;
  int get height => _buffer.height;

  ScenePalette render(
    SceneState state,
    double seconds, {
    TemperatureLabel? temperature,
  }) {
    final Scenery(:noise, :drops) = _scenery;
    final b = _buffer;
    _paintBase(state);
    b.tones.setAll(0, _base.tones);
    // Solo se mueven el velero, la luz del faro y lo que cae del cielo.
    paintLightning(b, state, _land, seconds);
    paintBeam(b, state, noise, seconds);
    paintBoat(b, state, seconds, _glow);
    paintFog(b, state, noise);
    paintPrecipitation(b, state, drops, seconds);
    paintForeground(b, state, noise);
    if (temperature case final t?) {
      paintTemperature(
        b,
        t.value,
        top: t.top,
        left: t.left,
        size: t.size,
        from: t.from,
        progress: t.progress,
        unit: t.unit,
      );
    }
    final palette = ScenePalette.forState(state);
    dither(b, palette, pixels);
    return palette;
  }

  /// Lo que está quieto. Se guarda y solo se repite si cambian la hora o el
  /// tiempo, así que casi siempre sale gratis.
  void _paintBase(SceneState s) {
    // Con menos decimales: el final de cada cambio ya no se ve.
    int short(double v) => (v * 1000).round();
    final now = (
      short(s.hour),
      short(s.sunrise),
      short(s.sunset),
      short(s.cloud),
      short(s.cover),
      short(s.rain),
      short(s.snow),
      short(s.fog),
      short(s.storm),
      (s.wind * 10).round(),
      s.moonPhase,
    );
    if (now == _drawn) return;
    _drawn = now;
    final Scenery(:noise, :stars) = _scenery;
    final b = _base, glow = _glow = orbGlow(b, s);
    paintSky(b, s, noise);
    paintStars(b, s, stars);
    if (glow != null) paintOrb(b, s, glow);
    paintClouds(b, s, _scenery, glow);
    paintGulls(b, s);
    _copyLand(landLook(b, s, glow), b);
    paintSea(b, s, noise, glow);
    paintShore(b, s, noise);
    paintDinghy(b, s);
  }

  void _copyLand(LandLook look, ToneBuffer b) {
    if (look != _look) {
      paintLand(_land, _relief, look, _scenery.noise);
      _look = look;
    }
    final from = _land.tones, to = b.tones;
    for (var i = 0, end = _buffer.horizon * width; i < end; i++) {
      if (from[i] >= 0) to[i] = from[i];
    }
  }
}
