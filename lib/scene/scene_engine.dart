import 'dart:typed_data';

import 'cat_play.dart';
import 'dither.dart';
import 'painters/digit_painter.dart';
import 'painters/feast_painter.dart';
import 'painters/front_painter.dart';
import 'painters/land_painter.dart';
import 'painters/life_painter.dart';
import 'painters/orb_painter.dart';
import 'painters/pollen_painter.dart';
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
  int? _seaStep;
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
    CatPlay? play,
    // La esfera del reloj pone la lluvia y la nieve aparte.
    bool falling = true,
    // Verdes: en los archivos de cinco colores no caben.
    bool motes = false,
  }) {
    final Scenery(:noise, :drops) = _scenery;
    final b = _buffer;
    _paintBase(state, seconds);
    b.tones.setAll(0, _base.tones);
    // La tierra, las casas y las nubes están quietas; el agua va en [_paintBase].
    paintFeastSky(b, state, _land, seconds);
    paintGulls(b, state, _land, seconds);
    paintLightning(b, state, _land, seconds);
    paintSmoke(b, state, noise, seconds);
    paintTorrents(b, state, noise, seconds);
    paintBeam(b, state, noise, seconds);
    paintWindsock(b, state, seconds);
    paintFeastShore(b, state, noise, seconds);
    paintFishing(b, state, seconds);
    paintParasol(b, state);
    paintBoat(b, state, seconds, _glow);
    paintFog(b, state, noise);
    if (falling) paintPrecipitation(b, state, drops, seconds);
    paintForeground(b, state, noise, seconds, play);
    paintFeastFront(b, state, noise, seconds);
    paintFireflies(b, state, seconds);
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
    if (motes) paintPollen(pixels, width, height, state, seconds);
    return palette;
  }

  /// Lo que está quieto y, debajo, el mar. Lo quieto se guarda y solo se repite si
  /// cambian la hora o el tiempo; el mar, además, seis veces por segundo.
  void _paintBase(SceneState s, double seconds) {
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
      short(s.smog),
      short(s.surf),
      (s.wind * 10).round(),
      s.moonPhase,
    );
    final still = now == _drawn, step = (seconds * 6).floor();
    if (still && step == _seaStep) return;
    _drawn = now;
    _seaStep = step;
    final Scenery(:noise, :stars) = _scenery;
    final b = _base, glow = _glow = orbGlow(b, s);
    if (!still) {
      paintSky(b, s, noise);
      paintStars(b, s, stars);
      if (glow != null) paintOrb(b, s, glow);
      paintClouds(b, s, _scenery, glow);
      _copyLand(landLook(b, s, glow), b);
    }
    final time = step / 6;
    paintSea(b, s, noise, glow, time);
    paintShore(b, s, noise, time);
    paintDinghy(b, s, time);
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
