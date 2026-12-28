import 'dart:math' as math;

import 'lcd.dart';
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

  /// Tal como se enseña: en la pantalla LCD, los mismos tonos en un solo color.
  ScenePalette get shown {
    if (!lcd) return this;
    final low = lightOf(_c[0], _c[1], _c[2]);
    final high = lightOf(_c[12], _c[13], _c[14]);
    final out = <double>[];
    for (var i = 0; i < 15; i += 3) {
      final (r, g, b) = lcdTone(
        _c[i],
        _c[i + 1],
        _c[i + 2],
        low: low,
        high: high,
      );
      out.addAll([r, g, b]);
    }
    return ScenePalette._(out);
  }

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
    0x101d2a, 0x263f58, 0x496a87, 0x8ea8b8, 0xe9f0ee, //
  ]);
  static final snow = ScenePalette.hex(const [
    0x26324a, 0x4c6084, 0x869fbb, 0xc6d6e2, 0xffffff, //
  ]);
  static final fog = ScenePalette.hex(const [
    0x30383e, 0x5b656b, 0x8c9599, 0xbfc4c4, 0xf3f1ea, //
  ]);
  static final storm = ScenePalette.hex(const [
    0x101317, 0x2a2f36, 0x4c535c, 0x868e97, 0xfff1b8, //
  ]);
  static final cloudy = ScenePalette.hex(const [
    0x1e2a34, 0x455868, 0x758995, 0xb5c1c7, 0xf5f2e8, //
  ]);

  static final smog = ScenePalette.hex(const [
    0x1b1a1e, 0x3c3a3e, 0x6c6764, 0xaba396, 0xf3ecd9, //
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
    // [blue]: cuánto azul de la noche toma. La tormenta sigue gris también a oscuras.
    for (final (amount, weather, weight, blue) in [
      (s.overcast, cloudy, .75, .7),
      (s.rain * (1 - s.storm), rain, .88, .6),
      (s.snow, snow, .8, .6),
      (s.fog, fog, .85, .5),
      (s.storm, storm, .96, .25),
    ]) {
      if (amount > .01) {
        p = p.mix(weather.mix(night, dark * blue), amount * weight);
      }
    }
    // El aire sucio agrisa, pero deja ver la hora y el cielo.
    if (s.smog > .01) p = p.mix(smog.mix(night, dark * .5), s.smog * .4);
    return p.shown;
  }
}
