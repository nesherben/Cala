import 'dart:math' as math;

import 'air.dart';
import 'place.dart';
import 'sea.dart';
import 'sky_kind.dart';
import 'sky_sign.dart';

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
    this.windFrom,
    this.visibility,
    this.pressure,
    this.snowDepth,
    this.wave,
    this.seaTemp,
    this.groundTemp,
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
    windFrom: j.length > 14 ? _num(j[14]) : null,
    visibility: j.length > 15 ? _num(j[15]) : null,
    pressure: j.length > 16 ? _num(j[16]) : null,
    snowDepth: j.length > 17 ? _num(j[17]) : null,
    wave: j.length > 18 ? _num(j[18]) : null,
    seaTemp: j.length > 19 ? _num(j[19]) : null,
    groundTemp: j.length > 20 ? _num(j[20]) : null,
  );

  final DateTime timeUtc;
  final double temp;

  /// De 0 a 100.
  final double cloud;

  /// `null` si el servicio no trae el dato: no se inventa.
  final double? feelsLike, humidity, windKmh;

  /// A cuántos grados se forma el rocío, con la fórmula de Magnus: desde unos 18 °C hay
  /// bochorno. Bajo cero es escarcha y manda el hielo, no el agua.
  double? get dewPoint {
    final wet = humidity;
    if (wet == null || wet <= 0) return null;
    final g = math.log(wet / 100) + 17.62 * temp / (243.12 + temp);
    return g < 0 ? 272.62 * g / (22.46 - g) : 243.12 * g / (17.62 - g);
  }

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

  /// De dónde viene el viento, en grados desde el norte.
  final double? windFrom;

  /// En metros, y la presión en hPa al nivel del mar.
  final double? visibility, pressure;

  /// Nieve en el suelo y altura de las olas, en metros; y el agua, en °C.
  final double? snowDepth, wave, seaTemp;

  /// Temperatura de la superficie del suelo; `null` con MET Norway.
  final double? groundTemp;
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
    windFrom,
    visibility,
    pressure,
    snowDepth,
    wave,
    seaTemp,
    groundTemp,
  ];

  HourPoint withAir(AirPoint air) =>
      _with(air, SeaPoint(wave: wave, temp: seaTemp));

  HourPoint withSea(SeaPoint sea) =>
      _with(AirPoint(aqi: aqi, pollen: pollen, pollenKind: pollenKind), sea);

  HourPoint _with(AirPoint air, SeaPoint sea) => HourPoint(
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
    windFrom: windFrom,
    visibility: visibility,
    pressure: pressure,
    snowDepth: snowDepth,
    wave: sea.wave,
    seaTemp: sea.temp,
    groundTemp: groundTemp,
  );
}

/// Cómo está el suelo.
enum Ground { dry, wet, dew, frost, ice, snow }

/// El suelo a la hora de [p]. Con un centímetro de nieve, nieve; si ha llovido en esa hora o
/// en las dos de antes, mojado, o con hielo bajo cero; si está tan frío como el punto de
/// rocío, rocío o escarcha. Sin su temperatura cuenta la del aire. `null` sin humedad.
Ground? groundAt(Iterable<HourPoint> hours, HourPoint p) {
  if ((p.snowDepth ?? 0) >= .01) return Ground.snow;
  final heat = p.groundTemp ?? p.temp;
  var rain = 0.0;
  for (final h in hours) {
    final ago = p.timeUtc.difference(h.timeUtc).inMinutes;
    if (ago >= 0 && ago <= 120) rain += h.rainMm ?? 0;
  }
  if (rain >= .2) return heat <= 0 ? Ground.ice : Ground.wet;
  final dew = p.dewPoint;
  if (dew == null) return null;
  if (heat > dew + .5) return Ground.dry;
  return heat <= 0 ? Ground.frost : Ground.dew;
}

class DaySummary {
  const DaySummary({
    required this.date,
    required this.sign,
    required this.min,
    required this.max,
    required this.sunrise,
    required this.sunset,
    required this.alwaysUp,
    this.sunHours,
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
    sign: SkySign.ofDay(hours, sunrise: sunrise, sunset: sunset),
    min: hours.map((h) => h.temp).reduce(math.min),
    max: hours.map((h) => h.temp).reduce(math.max),
    sunrise: sunrise,
    sunset: sunset,
    alwaysUp: alwaysUp,
  );

  factory DaySummary.fromJson(Map<String, dynamic> j) => DaySummary(
    date: _date(j['date']),
    sign: SkySign.values.byName(j['sky'] as String),
    min: _num(j['min'])!,
    max: _num(j['max'])!,
    sunrise: j['sunrise'] == null ? null : _date(j['sunrise']),
    sunset: j['sunset'] == null ? null : _date(j['sunset']),
    alwaysUp: j['alwaysUp'] as bool,
    sunHours: _num(j['sunHours']),
  );

  /// Día del calendario de la ciudad, guardado como medianoche UTC.
  final DateTime date;

  /// Su icono.
  final SkySign sign;
  final double min, max;

  /// Instantes UTC; `null` con sol de medianoche o noche polar.
  final DateTime? sunrise, sunset;

  /// Sin amanecer ni anochecer: `true` con sol de medianoche.
  final bool alwaysUp;

  /// Horas en que el sol dará de verdad, sin nubes que lo tapen.
  final double? sunHours;

  Map<String, dynamic> toJson() => {
    'date': date.millisecondsSinceEpoch,
    'sky': sign.name,
    'min': min,
    'max': max,
    'sunrise': sunrise?.millisecondsSinceEpoch,
    'sunset': sunset?.millisecondsSinceEpoch,
    'alwaysUp': alwaysUp,
    'sunHours': sunHours,
  };
}

/// Lo que se sabe del sitio, para elegir su paisaje. No cambia de un día a otro.
class Site {
  const Site({
    this.elevation,
    this.people,
    this.peopleAsked = false,
    this.rain,
    this.warmth,
  });

  factory Site.fromJson(Map<String, dynamic> j) => Site(
    elevation: _num(j['elevation']),
    people: j['people'] as int?,
    peopleAsked: j['peopleAsked'] as bool? ?? false,
    rain: _num(j['rain']),
    warmth: _num(j['warmth']),
  );

  /// Metros sobre el mar.
  final double? elevation;

  /// Habitantes; `null` si el buscador de ciudades no lo dice.
  final int? people;

  /// Si ya ha contestado, aunque no lo sepa.
  final bool peopleAsked;

  /// Lluvia en un año normal, en milímetros, y temperatura media.
  final double? rain, warmth;

  /// Lo nuevo, completado con lo que ya se sabía.
  Site or(Site? old) => Site(
    elevation: elevation ?? old?.elevation,
    people: peopleAsked ? people : old?.people,
    peopleAsked: peopleAsked || (old?.peopleAsked ?? false),
    rain: rain ?? old?.rain,
    warmth: warmth ?? old?.warmth,
  );

  Map<String, dynamic> toJson() => {
    'elevation': ?elevation,
    'people': ?people,
    'peopleAsked': peopleAsked,
    'rain': ?rain,
    'warmth': ?warmth,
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
    this.seaAsked = false,
    this.pastAsked = true,
    this.site,
  });

  /// Cuántos días anteriores a hoy se enseñan.
  static const pastDays = 7;

  factory Forecast.fromJson(Map<String, dynamic> j) => Forecast(
    place: Place.fromJson(j['place'] as Map<String, dynamic>),
    source: WeatherSource.values.byName(j['source'] as String),
    fetchedAt: _date(j['fetchedAt']),
    expiresAt: _date(j['expiresAt']),
    lastModified: j['lastModified'] as String?,
    seaAsked: j['seaAsked'] as bool? ?? false,
    pastAsked: j['pastAsked'] as bool? ?? false,
    site: j['site'] == null
        ? null
        : Site.fromJson(j['site'] as Map<String, dynamic>),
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

  /// Si el servicio del mar ha contestado, aunque sea que aquí no hay mar.
  final bool seaAsked;

  /// Si se pidió con los días pasados. Falso en lo guardado antes de la 1.8.5.
  final bool pastAsked;

  /// Cómo es el sitio; `null` si aún no se sabe.
  final Site? site;
  final List<HourPoint> hours;
  final List<DaySummary> days;

  /// La misma previsión con el nombre que tiene ahora el lugar.
  Forecast named(Place p) => p.name == place.name && p.isHere == place.isHere
      ? this
      : Forecast.fromJson({
          ...toJson(),
          'place': p.withTimezone(place.timezone).toJson(),
          // La gente era la del otro nombre: hay que volver a preguntarla.
          if (p.isHere && site != null)
            'site': Site(
              elevation: site!.elevation,
              rain: site!.rain,
              warmth: site!.warmth,
            ).toJson(),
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
          seaAsked: seaAsked,
          pastAsked: pastAsked,
          site: site,
          hours: [
            for (final h in hours)
              h.withAir(air[h.timeUtc] ?? const AirPoint()),
          ],
          days: days,
        );

  bool get hasSea => hours.any((h) => h.wave != null || h.seaTemp != null);

  /// La misma previsión con el mar de cada hora; [sea] es `null` si no se sabe.
  Forecast withSea(Map<DateTime, SeaPoint>? sea) => sea == null
      ? this
      : Forecast(
          place: place,
          source: source,
          fetchedAt: fetchedAt,
          expiresAt: expiresAt,
          lastModified: lastModified,
          seaAsked: true,
          pastAsked: pastAsked,
          site: site,
          hours: [
            for (final h in hours)
              h.withSea(sea[h.timeUtc] ?? const SeaPoint()),
          ],
          days: days,
        );

  Forecast withSite(Site? site) => Forecast(
    place: place,
    source: source,
    fetchedAt: fetchedAt,
    expiresAt: expiresAt,
    lastModified: lastModified,
    seaAsked: seaAsked,
    pastAsked: pastAsked,
    site: site,
    hours: hours,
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
    seaAsked: seaAsked,
    pastAsked: pastAsked,
    site: site,
    hours: hours,
    days: days,
  );

  Map<String, dynamic> toJson() => {
    'place': place.toJson(),
    'source': source.name,
    'fetchedAt': fetchedAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
    'lastModified': lastModified,
    'seaAsked': seaAsked,
    'pastAsked': pastAsked,
    'site': ?site?.toJson(),
    'hours': [for (final h in hours) h.toJson()],
    'days': [for (final d in days) d.toJson()],
  };
}

DateTime _date(dynamic ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true);

double? _num(dynamic v) => (v as num?)?.toDouble();
