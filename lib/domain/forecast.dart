import 'dart:math' as math;

import 'air.dart';
import 'place.dart';
import 'sky_kind.dart';

enum WeatherSource {
  openMeteo('Open-Meteo'),
  metNorway('MET Norway');

  const WeatherSource(this.label);
  final String label;
}

class HourPoint {
  const HourPoint({
    required this.timeUtc,
    required this.temp,
    required this.feelsLike,
    required this.humidity,
    required this.cloud,
    required this.windKmh,
    required this.sky,
    this.rainProbability,
    this.rainMm,
    this.gustKmh,
    this.uv,
    this.aqi,
    this.pollen,
    this.pollenKind,
  });

  factory HourPoint.fromJson(List<dynamic> j) => HourPoint(
    timeUtc: _date(j[0]),
    temp: _num(j[1])!,
    feelsLike: _num(j[2]),
    humidity: _num(j[3]),
    cloud: _num(j[4])!,
    windKmh: _num(j[5]),
    sky: SkyKind.values.byName(j[6] as String),
    rainProbability: _num(j[7]),
    rainMm: _num(j[8]),
    // Añadidos después: las previsiones guardadas antes no los llevan.
    gustKmh: j.length > 9 ? _num(j[9]) : null,
    uv: j.length > 10 ? _num(j[10]) : null,
    aqi: j.length > 11 ? _num(j[11]) : null,
    pollen: j.length > 12 ? j[12] as int? : null,
    pollenKind: j.length > 13 && j[13] != null
        ? Pollen.values.byName(j[13] as String)
        : null,
  );

  final DateTime timeUtc;
  final double temp;

  /// De 0 a 100.
  final double cloud;

  /// `null` si el servicio no trae el dato: no se inventa.
  final double? feelsLike, humidity, windKmh;

  /// De 0 a 100; `null` con MET Norway.
  final double? rainProbability;

  /// Cantidad en la hora que empieza.
  final double? rainMm;

  /// Rachas e índice UV; `null` con MET Norway.
  final double? gustKmh, uv;

  /// Índice europeo de calidad del aire.
  final double? aqi;

  /// Nivel de polen de su día, de 0 a 3, y la planta que lo da.
  final int? pollen;
  final Pollen? pollenKind;
  final SkyKind sky;

  List<dynamic> toJson() => [
    timeUtc.millisecondsSinceEpoch,
    temp,
    feelsLike,
    humidity,
    cloud,
    windKmh,
    sky.name,
    rainProbability,
    rainMm,
    gustKmh,
    uv,
    aqi,
    pollen,
    pollenKind?.name,
  ];

  HourPoint withAir(AirPoint air) => HourPoint(
    timeUtc: timeUtc,
    temp: temp,
    feelsLike: feelsLike,
    humidity: humidity,
    cloud: cloud,
    windKmh: windKmh,
    sky: sky,
    rainProbability: rainProbability,
    rainMm: rainMm,
    gustKmh: gustKmh,
    uv: uv,
    aqi: air.aqi,
    pollen: air.pollen,
    pollenKind: air.pollenKind,
  );
}

class DaySummary {
  const DaySummary({
    required this.date,
    required this.sky,
    required this.min,
    required this.max,
    required this.sunrise,
    required this.sunset,
    required this.alwaysUp,
  });

  /// Resumen a partir de las horas, cuando el servicio no lo da.
  factory DaySummary.fromHours(
    DateTime date,
    List<HourPoint> hours, {
    required DateTime? sunrise,
    required DateTime? sunset,
    required bool alwaysUp,
  }) => DaySummary(
    date: date,
    sky: hours.map((h) => h.sky).reduce((a, b) => a.index > b.index ? a : b),
    min: hours.map((h) => h.temp).reduce(math.min),
    max: hours.map((h) => h.temp).reduce(math.max),
    sunrise: sunrise,
    sunset: sunset,
    alwaysUp: alwaysUp,
  );

  factory DaySummary.fromJson(Map<String, dynamic> j) => DaySummary(
    date: _date(j['date']),
    sky: SkyKind.values.byName(j['sky'] as String),
    min: _num(j['min'])!,
    max: _num(j['max'])!,
    sunrise: j['sunrise'] == null ? null : _date(j['sunrise']),
    sunset: j['sunset'] == null ? null : _date(j['sunset']),
    alwaysUp: j['alwaysUp'] as bool,
  );

  /// Día del calendario de la ciudad, guardado como medianoche UTC.
  final DateTime date;
  final SkyKind sky;
  final double min, max;

  /// Instantes UTC; `null` con sol de medianoche o noche polar.
  final DateTime? sunrise, sunset;

  /// Sin amanecer ni anochecer: `true` con sol de medianoche.
  final bool alwaysUp;

  Map<String, dynamic> toJson() => {
    'date': date.millisecondsSinceEpoch,
    'sky': sky.name,
    'min': min,
    'max': max,
    'sunrise': sunrise?.millisecondsSinceEpoch,
    'sunset': sunset?.millisecondsSinceEpoch,
    'alwaysUp': alwaysUp,
  };
}

class Forecast {
  const Forecast({
    required this.place,
    required this.source,
    required this.fetchedAt,
    required this.expiresAt,
    required this.hours,
    required this.days,
    this.lastModified,
  });

  factory Forecast.fromJson(Map<String, dynamic> j) => Forecast(
    place: Place.fromJson(j['place'] as Map<String, dynamic>),
    source: WeatherSource.values.byName(j['source'] as String),
    fetchedAt: _date(j['fetchedAt']),
    expiresAt: _date(j['expiresAt']),
    lastModified: j['lastModified'] as String?,
    hours: [for (final h in j['hours'] as List) HourPoint.fromJson(h as List)],
    days: [
      for (final d in j['days'] as List)
        DaySummary.fromJson(d as Map<String, dynamic>),
    ],
  );

  final Place place;
  final WeatherSource source;
  final DateTime fetchedAt, expiresAt;

  /// Cabecera de MET Norway para renovar sin descargar de nuevo.
  final String? lastModified;
  final List<HourPoint> hours;
  final List<DaySummary> days;

  /// La misma previsión con el nombre que tiene ahora el lugar.
  Forecast named(Place p) => p.name == place.name && p.isHere == place.isHere
      ? this
      : Forecast.fromJson({
          ...toJson(),
          'place': p.withTimezone(place.timezone).toJson(),
        });

  /// Si lleva datos de aire o de polen.
  bool get hasAir => hours.any((h) => h.aqi != null || h.pollen != null);

  /// La misma previsión con el aire de cada hora.
  Forecast withAir(Map<DateTime, AirPoint> air) => air.isEmpty
      ? this
      : Forecast(
          place: place,
          source: source,
          fetchedAt: fetchedAt,
          expiresAt: expiresAt,
          lastModified: lastModified,
          hours: [
            for (final h in hours)
              h.withAir(air[h.timeUtc] ?? const AirPoint()),
          ],
          days: days,
        );

  Forecast renewed({
    required DateTime fetchedAt,
    required DateTime expiresAt,
  }) => Forecast(
    place: place,
    source: source,
    fetchedAt: fetchedAt,
    expiresAt: expiresAt,
    lastModified: lastModified,
    hours: hours,
    days: days,
  );

  Map<String, dynamic> toJson() => {
    'place': place.toJson(),
    'source': source.name,
    'fetchedAt': fetchedAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
    'lastModified': lastModified,
    'hours': [for (final h in hours) h.toJson()],
    'days': [for (final d in days) d.toJson()],
  };
}

DateTime _date(dynamic ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true);

double? _num(dynamic v) => (v as num?)?.toDouble();
