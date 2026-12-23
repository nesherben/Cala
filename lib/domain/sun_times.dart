import 'dart:math' as math;

/// Amanecer y anochecer en UTC. Son `null` cuando el sol no cruza el horizonte;
/// entonces [alwaysUp] dice si es sol de medianoche o noche polar.
typedef SunTimes = ({DateTime? sunrise, DateTime? sunset, bool alwaysUp});

/// Ecuación del amanecer, con refracción. Error de un par de minutos.
/// [localNoon] es el mediodía del día pedido en la ciudad.
SunTimes sunTimes(double lat, double lon, DateTime localNoon) {
  const rad = math.pi / 180;
  final epoch = DateTime.utc(2000, 1, 1, 12);
  final days = localNoon.difference(epoch).inSeconds / 86400;
  final n = (days + lon / 360).round() - lon / 360;
  final m = (357.5291 + .98560028 * n) % 360 * rad;
  final c =
      1.9148 * math.sin(m) + .02 * math.sin(2 * m) + .0003 * math.sin(3 * m);
  final l = (m / rad + c + 180 + 102.9372) % 360 * rad;
  final transit = n + .0053 * math.sin(m) - .0069 * math.sin(2 * l);
  final sinDec = math.sin(l) * math.sin(23.4397 * rad);
  final cosDec = math.sqrt(1 - sinDec * sinDec);
  final cosHour =
      (math.sin(-.833 * rad) - math.sin(lat * rad) * sinDec) /
      (math.cos(lat * rad) * cosDec);
  if (cosHour < -1 || cosHour > 1) {
    return (sunrise: null, sunset: null, alwaysUp: cosHour < -1);
  }
  final half = math.acos(cosHour) / (2 * math.pi);
  DateTime at(double d) => epoch.add(Duration(seconds: (d * 86400).round()));
  return (
    sunrise: at(transit - half),
    sunset: at(transit + half),
    alwaysUp: false,
  );
}
