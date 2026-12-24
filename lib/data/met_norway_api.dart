import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../core/weather_failure.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';
import '../domain/sky_kind.dart';
import '../domain/sun_times.dart';

/// Servicio de respaldo. MET Norway exige identificarse con un contacto real:
/// sin [contact] queda apagado.
class MetNorwayApi {
  MetNorwayApi(this._client, {required this.contact});

  /// Fuera de los países nórdicos piden no renovar antes de 3 horas.
  static const minValidity = Duration(hours: 3);

  final http.Client _client;
  final String contact;

  bool get isEnabled => contact.isNotEmpty;

  /// [previous] permite renovar sin descargar de nuevo y completar las horas ya
  /// pasadas de hoy, que este servicio no trae.
  Future<Forecast> fetch(Place place, DateTime now, Forecast? previous) async {
    final renewable =
        previous != null &&
        previous.source == WeatherSource.metNorway &&
        previous.place.isSameSpot(place);
    final r = await getOrFail(
      _client,
      Uri.https('api.met.no', '/weatherapi/locationforecast/2.0/compact', {
        'lat': '${place.lat}',
        'lon': '${place.lon}',
      }),
      headers: {
        'User-Agent': 'Cala/1.0 $contact',
        if (renewable) 'If-Modified-Since': ?previous.lastModified,
      },
    );
    var expires = now.add(minValidity);
    final header = r.headers['expires'];
    if (header != null) {
      try {
        final t = HttpDate.parse(header);
        if (t.isAfter(expires)) expires = t;
      } on HttpException {
        // Cabecera ilegible: vale el mínimo.
      }
    }
    if (r.statusCode == 304) {
      if (!renewable) throw WeatherFailure.service;
      return previous.renewed(fetchedAt: now, expiresAt: expires);
    }
    return parse(
      utf8.decode(r.bodyBytes, allowMalformed: true),
      place,
      now,
      expires: expires,
      lastModified: r.headers['last-modified'],
      previous: previous,
    );
  }

  static Forecast parse(
    String body,
    Place place,
    DateTime now, {
    required DateTime expires,
    String? lastModified,
    Forecast? previous,
  }) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final steps = [
        for (final s in (j['properties'] as Map)['timeseries'] as List)
          _Step.fromJson(s as Map<String, dynamic>),
      ];
      if (steps.isEmpty) throw WeatherFailure.service;
      final city = CityTime(place.timezone);
      final today = city.dateOf(now);
      final past = [
        if (previous != null && previous.place.isSameSpot(place))
          ...previous.hours,
      ];
      final hours = <HourPoint>[];
      final days = <DaySummary>[];
      // Los días pasados, de lo que ya se sabía.
      for (var i = -Forecast.pastDays; i < 7; i++) {
        final date = DateTime.utc(today.year, today.month, today.day + i);
        final own = <HourPoint>[];
        for (final slot in city.slots(date, past)) {
          final point = _pointAt(slot.timeUtc, steps);
          if (point != null) {
            own.add(point);
          } else if (slot.timeUtc.isBefore(steps.first.time) &&
              slot.point != null) {
            own.add(slot.point!);
          }
        }
        if (own.isEmpty) continue;
        final sun = sunTimes(place.lat, place.lon, city.noonOf(date));
        hours.addAll(own);
        days.add(
          DaySummary.fromHours(
            date,
            own,
            sunrise: sun.sunrise,
            sunset: sun.sunset,
            alwaysUp: sun.alwaysUp,
          ),
        );
      }
      if (days.isEmpty || days.last.date.isBefore(today)) {
        throw WeatherFailure.service;
      }
      return Forecast(
        place: place,
        source: WeatherSource.metNorway,
        fetchedAt: now,
        expiresAt: expires,
        lastModified: lastModified,
        hours: hours,
        days: days,
      );
    } on WeatherFailure {
      rethrow;
    } catch (_) {
      throw WeatherFailure.service;
    }
  }

  /// Interpola los números; el símbolo es el del tramo que contiene la hora.
  static HourPoint? _pointAt(DateTime t, List<_Step> steps) {
    if (t.isBefore(steps.first.time)) return null;
    final i = steps.lastIndexWhere((s) => !s.time.isAfter(t));
    final a = steps[i];
    if (a.symbol == null) return null;
    final b = i + 1 < steps.length ? steps[i + 1] : null;
    if (b == null && t != a.time) return null;
    final f = b == null
        ? 0.0
        : t.difference(a.time).inSeconds / b.time.difference(a.time).inSeconds;
    double mix(double Function(_Step) of) =>
        b == null ? of(a) : of(a) + (of(b) - of(a)) * f;
    final temp = mix((s) => s.temp);
    final wind = mix((s) => s.wind), humidity = mix((s) => s.humidity);
    return HourPoint(
      timeUtc: t,
      temp: temp,
      feelsLike: feelsLike(temp, humidity, wind),
      humidity: humidity,
      cloud: mix((s) => s.cloud),
      windKmh: wind * 3.6,
      // Sin interpolar: entre 350° y 10° la media daría la vuelta.
      windFrom: a.windFrom,
      rainMm: a.rainMm,
      sky: SkyKind.fromMetSymbol(a.symbol!),
    );
  }

  /// Sensación térmica con el viento en m/s.
  static double feelsLike(double t, double humidity, double wind) {
    final e = humidity / 100 * 6.105 * math.exp(17.27 * t / (237.7 + t));
    return t + .33 * e - .7 * wind - 4;
  }
}

class _Step {
  _Step.fromJson(Map<String, dynamic> j)
    : time = DateTime.parse(j['time'] as String) {
    final data = j['data'] as Map<String, dynamic>;
    final now = (data['instant'] as Map)['details'] as Map;
    double v(String key) => (now[key] as num).toDouble();
    temp = v('air_temperature');
    humidity = v('relative_humidity');
    cloud = v('cloud_area_fraction');
    wind = v('wind_speed');
    windFrom = (now['wind_from_direction'] as num?)?.toDouble();
    for (final (key, length) in const [
      ('next_1_hours', 1),
      ('next_6_hours', 6),
    ]) {
      final next = data[key] as Map?;
      if (next == null) continue;
      symbol = (next['summary'] as Map)['symbol_code'] as String;
      final mm = (next['details'] as Map?)?['precipitation_amount'] as num?;
      // En los tramos de 6 horas, la media por hora.
      rainMm = mm == null ? null : mm / length;
      break;
    }
  }

  final DateTime time;
  late final double temp, humidity, cloud, wind;
  String? symbol;
  double? rainMm;
  late final double? windFrom;
}
