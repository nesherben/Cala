import 'dart:math' as math;

import '../core/strings.dart';
import 'forecast.dart';
import 'sky_kind.dart';

/// El icono del tiempo. Como [SkyKind], pero la lluvia dice cuánta cae. El nombre se guarda
/// y lo usan los widgets: no cambiarlo.
enum SkySign {
  clear,
  moon,
  partly,
  cloudy,
  fog,

  /// Lluvia de la que no se sabe la cantidad.
  rain,
  lightRain,
  heavyRain,

  /// Un día con lluvia solo a ratos.
  showers,
  snow,
  storm;

  factory SkySign.of(SkyKind sky, {bool dark = false}) => switch (sky) {
    SkyKind.clear => dark ? moon : clear,
    SkyKind.partly => partly,
    SkyKind.cloudy => cloudy,
    SkyKind.fog => fog,
    SkyKind.rain => rain,
    SkyKind.snow => snow,
    SkyKind.storm => storm,
  };

  /// El de una hora.
  factory SkySign.ofHour(HourPoint p, {bool dark = false}) =>
      switch ((p.sky, p.rainMm)) {
        (SkyKind.rain, final mm?) => mm >= _heavyHour ? heavyRain : lightRain,
        _ => SkySign.of(p.sky, dark: dark),
      };

  /// El de un día entero. Tormenta y nieve salen aunque duren una hora; la lluvia, según
  /// cuánta y cuántas horas, y cuatro gotas no cuentan. Sin nada que caiga, el cielo de en
  /// medio de las horas de sol, para que una hora suelta no marque el día.
  factory SkySign.ofDay(
    List<HourPoint> hours, {
    DateTime? sunrise,
    DateTime? sunset,
  }) {
    if (hours.any((h) => h.sky == SkyKind.storm)) return storm;
    if (hours.any((h) => h.sky == SkyKind.snow)) return snow;
    final wet = hours.where((h) => h.sky == SkyKind.rain).toList();
    if (wet.isNotEmpty) {
      if (wet.any((h) => h.rainMm == null)) {
        return wet.length <= _fewHours ? showers : rain;
      }
      final all = wet.fold(0.0, (sum, h) => sum + h.rainMm!);
      final most = wet.map((h) => h.rainMm!).reduce(math.max);
      if (most >= _heavyHour || all >= _heavyDay) return heavyRain;
      if (wet.length > _fewHours) return lightRain;
      if (wet.length > _dropsHours || all >= _dropsDay) return showers;
    }
    final dry = hours.where((h) => !h.sky.isWet).toList();
    if (dry.isEmpty) return showers;
    final light = [
      for (final h in dry)
        if (sunrise != null &&
            sunset != null &&
            !h.timeUtc.isBefore(sunrise) &&
            h.timeUtc.isBefore(sunset))
          h,
    ];
    final skies = [for (final h in light.isEmpty ? dry : light) h.sky.index]
      ..sort();
    return SkySign.of(SkyKind.values[skies[skies.length ~/ 2]]);
  }

  /// Milímetros en una hora, o en todo el día, desde los que la lluvia es fuerte.
  static const _heavyHour = 4.0, _heavyDay = 15.0;

  /// Hasta seis horas llueve a ratos; hasta dos y menos de un milímetro, cuatro gotas.
  static const _fewHours = 6, _dropsHours = 2, _dropsDay = 1.0;

  String get label => switch (this) {
    clear || moon => tr.clear,
    partly => tr.partly,
    cloudy => tr.cloudy,
    fog => tr.fog,
    rain => tr.rain,
    lightRain => tr.lightRain,
    heavyRain => tr.heavyRain,
    showers => tr.showers,
    snow => tr.snow,
    storm => tr.storm,
  };
}
