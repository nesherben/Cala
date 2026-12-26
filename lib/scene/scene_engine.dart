import 'dart:typed_data';

import '../domain/landscape.dart';
import 'cat_play.dart';
import 'detail.dart';
import 'dither.dart';
import 'painters/digit_painter.dart';
import 'painters/feast_painter.dart';
import 'painters/front_painter.dart';
import 'painters/land_painter.dart';
import 'painters/life_painter.dart';
import 'painters/orb_painter.dart';
import 'painters/place_painter.dart';
import 'painters/pollen_painter.dart';
import 'painters/sea_painter.dart';
import 'painters/sky_painter.dart';
import 'painters/wind_painter.dart';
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
  SceneEngine(this.width, this.height, {this.round = false})
    : pixels = Uint32List(width * height);

  final int width, height;
  final bool round;

  _Stage? _now;

  /// Resultado en RGBA. Se reutiliza en cada imagen.
  final Uint32List pixels;

  /// Lo que va encima de [pixels], más fino. También se reutiliza.
  List<Detail> get details => _now?._buffer.details ?? const [];

  _Stage _stage(Landscape land) {
    final now = _now;
    if (now != null && now.land == land) return now;
    return _now = _Stage(width, height, round: round, land: land);
  }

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
    final b = _stage(state.land)
        .paint(state, seconds, play: play, falling: falling);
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
}

/// Los tonos de un paisaje. Guarda lo que no se mueve de una imagen a otra.
class _Stage {
  _Stage(int width, int height, {required bool round, required this.land})
    : _buffer = ToneBuffer(width, height, round: round, land: land),
      _land = ToneBuffer(width, height, round: round, land: land),
      _plants = ToneBuffer(width, height, round: round, land: land),
      _base = ToneBuffer(width, height, round: round, land: land);

  static final _scenery = Scenery();

  final Landscape land;
  final ToneBuffer _buffer, _land, _plants, _base;
  Object? _drawn;
  int? _seaStep;
  late final _relief = landRelief(_land, _scenery.noise);
  late final _wind = WindPainter(_relief, _scenery.noise);
  LandLook? _look;
  Glow? _glow;

  ToneBuffer paint(
    SceneState state,
    double seconds, {
    required CatPlay? play,
    required bool falling,
  }) {
    final Scenery(:noise, :drops) = _scenery;
    final b = _buffer;
    _paintBase(state, seconds);
    b.tones.setAll(0, _base.tones);
    b.details.clear();
    // La tierra, las casas y las nubes están quietas; el agua va en [_paintBase].
    paintFeastSky(b, state, _land, seconds);
    paintAurora(b, state, _land, noise, seconds);
    paintGulls(b, state, _land, seconds);
    paintLightning(b, state, _land, seconds);
    if (land.kind != LandKind.cove) {
      _wind.paint(b, state, _land.tones, _plants.tones, seconds);
    }
    paintPlace(b, state, _land, noise, seconds);
    paintSmoke(b, state, noise, seconds);
    paintTorrents(b, state, noise, seconds);
    paintBeam(b, state, noise, seconds);
    paintWindsock(b, state, seconds);
    paintFeastShore(b, state, noise, seconds);
    paintFishing(b, state, seconds);
    paintParasol(b, state);
    paintBoat(b, state, seconds, _glow);
    paintFog(b, state, noise);
    if (b.unit < .6) settle(b, 1 - state.night);
    if (falling) paintPrecipitation(b, state, drops, seconds);
    paintForeground(b, state, noise, seconds, play);
    paintFeastFront(b, state, noise, seconds);
    paintFireflies(b, state, seconds);
    return b;
  }

  /// Lo que está quieto y, debajo, el mar. Lo quieto se guarda y solo se repite si
  /// cambian la hora o el tiempo; el mar, además, ocho veces por segundo, una de cada dos imágenes.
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
      dragonAfloat(s),
    );
    final still = now == _drawn, step = (seconds * 8).floor();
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
    final time = step / 8;
    paintSea(b, s, noise, glow, time, _land);
    paintShore(b, s, noise, time);
    paintDinghy(b, s, time);
  }

  void _copyLand(LandLook look, ToneBuffer b) {
    if (look != _look) {
      paintLand(_land, _relief, look, _scenery.noise, plants: _plants);
      _look = look;
    }
    final from = _land.tones, to = b.tones;
    for (var i = 0, end = _buffer.horizon * _buffer.width; i < end; i++) {
      if (from[i] >= 0) to[i] = from[i];
    }
  }
}
