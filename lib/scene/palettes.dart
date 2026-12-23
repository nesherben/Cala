import 'dart:math' as math;

import 'scene_params.dart';

/// Cinco colores, de oscuro a claro, como 15 componentes RGB de 0 a 255.
class ScenePalette {
  const ScenePalette._(this._c);

  factory ScenePalette.hex(List<int> colors) => ScenePalette._([
    for (final c in colors) ...[
      (c >> 16 & 255).toDouble(),
      (c >> 8 & 255).toDouble(),
      (c & 255).toDouble(),
    ],
  ]);

  final List<double> _c;

  ScenePalette mix(ScenePalette other, double t) => ScenePalette._([
    for (var i = 0; i < 15; i++) lerp(_c[i], other._c[i], t),
  ]);

  int red(int i) => _c[i * 3].round();
  int green(int i) => _c[i * 3 + 1].round();
  int blue(int i) => _c[i * 3 + 2].round();

  /// Color en formato 0xAARRGGBB, para la interfaz.
  int argb(int i) => 0xFF000000 | red(i) << 16 | green(i) << 8 | blue(i);

  static final night = ScenePalette.hex(const [
    0x0b1026, 0x1b2350, 0x33427d, 0x7d90c0, 0xf6f0cf, //
  ]);
  static final dawn = ScenePalette.hex(const [
    0x2a1f3d, 0x7a3556, 0xcf5d5a, 0xf4a26b, 0xffe8bd, //
  ]);
  static final day = ScenePalette.hex(const [
    0x12324a, 0x1f6f9c, 0x4fa9c4, 0xa9dcd6, 0xfff7dd, //
  ]);
  static final dusk = ScenePalette.hex(const [
    0x231942, 0x5e3370, 0xb8476f, 0xf08a5d, 0xffe2a8, //
  ]);
  static final rain = ScenePalette.hex(const [
    0x0f2029, 0x24434f, 0x47707a, 0x8caaa6, 0xeef0d8, //
  ]);
  static final snow = ScenePalette.hex(const [
    0x26324a, 0x4c6084, 0x869fbb, 0xc6d6e2, 0xffffff, //
  ]);
  static final fog = ScenePalette.hex(const [
    0x2e3840, 0x56646b, 0x87959a, 0xbac3c0, 0xf2f0e4, //
  ]);
  static final storm = ScenePalette.hex(const [
    0x0c0a1d, 0x2a2148, 0x4b3f78, 0x8479a8, 0xfff3b0, //
  ]);

  /// Paleta del momento (sección 7.2 de las especificaciones).
  static ScenePalette forState(SceneState s) {
    final h = s.hour, sr = s.sunrise, ss = s.sunset, dark = s.night;
    // Lo cerca que está del amanecer o del anochecer, también si caen al otro
    // lado de la medianoche. Fuera de 0 a 24 ese día no hay.
    double near(double at) {
      var d = h - at;
      if (at > 0 && at < 24) d = (d + 12) % 24 - 12;
      return math.exp(-d * d / 1.3);
    }

    final rising = near(sr + .3), setting = near(ss - .3);
    final gold = math.max(rising, setting);
    var p = day.mix(night, dark);
    p = p.mix(dawn.mix(dusk, setting / (rising + setting + 1e-9)), gold * .95);
    for (final (amount, weather, weight) in [
      (s.rain * (1 - s.storm), rain, .85),
      (s.snow, snow, .8),
      (s.fog, fog, .75),
      (s.storm, storm, .9),
    ]) {
      if (amount > .01) {
        p = p.mix(weather.mix(night, dark * .6), amount * weight);
      }
    }
    return p;
  }
}
