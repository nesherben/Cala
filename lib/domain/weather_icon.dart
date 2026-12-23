import 'sky_kind.dart';

/// Los iconos de la aplicación, uno por cielo. El nombre va en el índice del widget
/// y el lado nativo (`WeatherIcon.kt`) elige con él el alias del manifiesto.
enum WeatherIcon {
  /// El de siempre: el de la tienda y el que queda sin datos recientes.
  partly,
  partlyNight,
  clear,
  moon,
  cloudy,
  fog,
  rain,
  snow,
  storm;

  factory WeatherIcon.of(SkyKind sky, {required bool dark}) => switch (sky) {
    SkyKind.clear => dark ? moon : clear,
    SkyKind.partly => dark ? partlyNight : partly,
    SkyKind.cloudy => cloudy,
    SkyKind.fog => fog,
    SkyKind.rain => rain,
    SkyKind.snow => snow,
    SkyKind.storm => storm,
  };

  /// Nombre de sus recursos en Android, sin mayúsculas.
  String get resource => switch (this) {
    partly => 'ic_launcher',
    partlyNight => 'ic_partly_night',
    _ => 'ic_$name',
  };
}
