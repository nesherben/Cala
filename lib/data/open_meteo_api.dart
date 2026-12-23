import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../core/weather_failure.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';
import '../domain/sky_kind.dart';
import '../domain/sun_times.dart';

class OpenMeteoApi {
  OpenMeteoApi(this._client);

  static const validity = Duration(minutes: 30);

  final http.Client _client;

  Future<Forecast> fetch(Place place, DateTime now) async {
    final r = await getOrFail(
      _client,
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${place.lat}',
        'longitude': '${place.lon}',
        'hourly':
            'temperature_2m,apparent_temperature,relative_humidity_2m,'
            'precipitation_probability,weather_code,cloud_cover,wind_speed_10m',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset',
        'timezone': 'auto',
        'forecast_days': '7',
        'timeformat': 'unixtime',
      }),
    );
    return parse(r.body, place, now);
  }

  static Forecast parse(String body, Place asked, DateTime now) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final place = asked.withTimezone(j['timezone'] as String);
      final hours = _hours(j['hourly'] as Map<String, dynamic>);
      if (hours.isEmpty) throw WeatherFailure.service;
      return Forecast(
        place: place,
        source: WeatherSource.openMeteo,
        fetchedAt: now,
        expiresAt: now.add(validity),
        hours: hours,
        days: _days(j['daily'] as Map<String, dynamic>, place, hours),
      );
    } on TypeError {
      throw WeatherFailure.service;
    } on FormatException {
      throw WeatherFailure.service;
    }
  }

  static List<HourPoint> _hours(Map<String, dynamic> h) {
    double? at(String key, int i) =>
        ((h[key] as List?)?[i] as num?)?.toDouble();
    final time = h['time'] as List;
    return [
      for (var i = 0; i < time.length; i++)
        if ((at('temperature_2m', i), at('weather_code', i)) case (
          final temp?,
          final code?,
        ))
          HourPoint(
            timeUtc: _instant(time[i])!,
            temp: temp,
            feelsLike: at('apparent_temperature', i),
            humidity: at('relative_humidity_2m', i),
            rainProbability: at('precipitation_probability', i),
            cloud: at('cloud_cover', i) ?? 50,
            windKmh: at('wind_speed_10m', i),
            sky: SkyKind.fromWmo(code.toInt()),
          ),
    ];
  }

  static List<DaySummary> _days(
    Map<String, dynamic> d,
    Place place,
    List<HourPoint> hours,
  ) {
    final city = CityTime(place.timezone);
    final time = d['time'] as List;
    // Open-Meteo usa un desfase fijo para toda la semana: con un cambio de hora
    // por medio, sus días no empiezan a medianoche. Solo se usa el primero.
    final first = city.dateOf(
      _instant(time.first)!.add(const Duration(hours: 12)),
    );
    final out = <DaySummary>[];
    for (var i = 0; i < time.length; i++) {
      final date = DateTime.utc(first.year, first.month, first.day + i);
      final own = [for (final s in city.slots(date, hours)) ?s.point];
      final code = (d['weather_code'] as List)[i] as num?;
      final max = (d['temperature_2m_max'] as List)[i] as num?;
      final min = (d['temperature_2m_min'] as List)[i] as num?;
      if (own.isEmpty && (code == null || max == null || min == null)) continue;
      final sun = _sun(d, i, place, city.noonOf(date));
      final fallback = own.isEmpty
          ? null
          : DaySummary.fromHours(
              date,
              own,
              sunrise: sun.sunrise,
              sunset: sun.sunset,
              alwaysUp: sun.alwaysUp,
            );
      out.add(
        DaySummary(
          date: date,
          sky: code == null ? fallback!.sky : SkyKind.fromWmo(code.toInt()),
          min: min?.toDouble() ?? fallback!.min,
          max: max?.toDouble() ?? fallback!.max,
          sunrise: sun.sunrise,
          sunset: sun.sunset,
          alwaysUp: sun.alwaysUp,
        ),
      );
    }
    return out;
  }

  /// En la noche polar el servicio no da `null`, sino amanecer igual a
  /// anochecer; con sol de medianoche, un día entero entre ambos.
  static SunTimes _sun(
    Map<String, dynamic> d,
    int i,
    Place place,
    DateTime noon,
  ) {
    final rise = _instant((d['sunrise'] as List?)?[i]);
    final set = _instant((d['sunset'] as List?)?[i]);
    if (rise != null && set != null) {
      final light = set.difference(rise).inMinutes;
      if (light > 0 && light < 24 * 60 - 1) {
        return (sunrise: rise, sunset: set, alwaysUp: false);
      }
    }
    return sunTimes(place.lat, place.lon, noon);
  }

  static DateTime? _instant(dynamic seconds) => seconds == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          (seconds as num).toInt() * 1000,
          isUtc: true,
        );
}
