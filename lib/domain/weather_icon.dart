import 'sky_kind.dart';

/// Los iconos de la aplicación: siempre el faro y el gato, con los colores de la hora
/// y del cielo. El nombre va en el índice del widget y el lado nativo
/// (`WeatherIcon.kt`) elige con él el alias del manifiesto.
enum WeatherIcon {
  /// El de siempre: el de la tienda y el que queda sin datos recientes.
  dusk('ic_launcher'),
  dawn('ic_dawn'),
  day('ic_clear'),
  night('ic_moon'),
  cloudy('ic_cloudy'),
  cloudyNight('ic_partly_night'),
  fog('ic_fog'),
  fogNight('ic_fog_night'),
  rain('ic_rain'),
  rainNight('ic_rain_night'),
  snow('ic_snow'),
  snowNight('ic_snow_night'),
  storm('ic_storm'),
  stormNight('ic_storm_night');

  const WeatherIcon(this.resource);

  /// Con el cielo abierto manda la hora; si no, el tiempo, más oscuro de noche.
  /// Horas del día con decimales, como en la escena.
  factory WeatherIcon.of(
    SkyKind sky, {
    required double hour,
    required double sunrise,
    required double sunset,
  }) {
    final dark = hour < sunrise || hour > sunset;
    return switch (sky) {
      SkyKind.clear || SkyKind.partly =>
        (hour - sunrise).abs() <= 1
            ? dawn
            : (hour - sunset).abs() <= 1
            ? dusk
            : dark
            ? night
            : day,
      SkyKind.cloudy => dark ? cloudyNight : cloudy,
      SkyKind.fog => dark ? fogNight : fog,
      SkyKind.rain => dark ? rainNight : rain,
      SkyKind.snow => dark ? snowNight : snow,
      SkyKind.storm => dark ? stormNight : storm,
    };
  }

  /// Nombre de sus recursos en Android. Algunos vienen de la 1.3.0.
  final String resource;
}
