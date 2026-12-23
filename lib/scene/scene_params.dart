import 'dart:math' as math;

import '../domain/sky_kind.dart';

double lerp(double a, double b, double t) => a + (b - a) * t;

double smoothstep(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Lo único que la escena sabe del tiempo.
class SceneParams {
  const SceneParams({
    required this.hour,
    required this.sky,
    required this.cloud,
    required this.windKmh,
    required this.sunrise,
    required this.sunset,
    this.temperature,
  });

  /// Horas locales con decimales, de 0 a 24.
  final double hour, sunrise, sunset;
  final SkyKind sky;

  /// De 0 a 100.
  final double cloud;
  final double windKmh;

  /// Grados enteros; `null` si no hay dato.
  final int? temperature;

  @override
  bool operator ==(Object other) =>
      other is SceneParams &&
      other.hour == hour &&
      other.sky == sky &&
      other.cloud == cloud &&
      other.windKmh == windKmh &&
      other.sunrise == sunrise &&
      other.sunset == sunset &&
      other.temperature == temperature;

  @override
  int get hashCode =>
      Object.hash(hour, sky, cloud, windKmh, sunrise, sunset, temperature);
}

/// Estado visual: persigue a [SceneParams] poco a poco para que nada salte.
class SceneState {
  double hour = 12, sunrise = 7.5, sunset = 18.5;
  double cloud = 0, rain = 0, snow = 0, fog = 0, storm = 0;
  double wind = 3;

  /// 1 con el cielo tapado del todo: no se ve el disco del sol ni de la luna.
  double cover = 0;

  /// Recorrido del viento acumulado imagen a imagen. Con `null` se calcula como
  /// el prototipo, segundos × viento, que da saltos si el viento cambia.
  double? windRun;

  double run(double seconds) => windRun ?? seconds * wind;

  /// Avance de cada imagen hacia el valor nuevo.
  static const step = .16;

  /// 0 de día, 1 de noche.
  double get night =>
      1 -
      smoothstep(sunrise - 1, sunrise + .6, hour) *
          (1 - smoothstep(sunset - .6, sunset + 1, hour));

  void advance(SceneParams p, {bool snap = false}) {
    final e = snap ? 1.0 : step;
    final wet = switch (p.sky) {
      SkyKind.rain || SkyKind.storm || SkyKind.snow => true,
      _ => false,
    };
    // El centésimo evita quedarse justo en el cambio de hora, como el prototipo.
    hour = lerp(hour, p.hour + .01, e);
    cloud = lerp(cloud, math.max(p.cloud / 100, wet ? .85 : 0), e);
    // Las referencias del prototipo llegan hasta el 95 % justo.
    cover = lerp(cover, p.cloud > 95 ? 1 : 0, e);
    rain = lerp(rain, switch (p.sky) {
      SkyKind.rain => .75,
      SkyKind.storm => 1,
      _ => 0,
    }, e);
    snow = lerp(snow, p.sky == SkyKind.snow ? 1 : 0, e);
    fog = lerp(fog, p.sky == SkyKind.fog ? 1 : 0, e);
    storm = lerp(storm, p.sky == SkyKind.storm ? 1 : 0, e);
    sunrise = lerp(sunrise, p.sunrise, e);
    sunset = lerp(sunset, p.sunset, e);
    wind = lerp(wind, p.windKmh.clamp(3.0, 60.0), e);
  }
}
