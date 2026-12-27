import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../core/weather_failure.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';
import '../domain/sky_kind.dart';
import '../domain/sky_sign.dart';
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
            'precipitation_probability,precipitation,weather_code,cloud_cover,'
            'wind_speed_10m,wind_gusts_10m,uv_index,wind_direction_10m,'
            'visibility,pressure_msl,snow_depth,soil_temperature_0cm',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,'
            'sunshine_duration',
        'timezone': 'auto',
        // Uno de más: la última hora necesita la fila siguiente.
        'forecast_days': '8',
        'past_days': '${Forecast.pastDays}',
        'timeformat': 'unixtime',
      }),
    );
    return parse(utf8.decode(r.bodyBytes, allowMalformed: true), place, now);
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
        site: Site(elevation: (j['elevation'] as num?)?.toDouble()),
        hours: hours,
        days: _days(j['daily'] as Map<String, dynamic>, place, hours, now),
      );
    } on WeatherFailure {
      rethrow;
    } catch (_) {
      // Cualquier respuesta que no se entienda es un fallo del servicio.
      throw WeatherFailure.service;
    }
  }

  /// En cada fila, la lluvia, su probabilidad, las rachas, el UV y el código del
  /// cielo son de la hora **anterior**; el resto es del instante. Para enseñar
  /// la hora que empieza, los primeros se toman de la fila siguiente.
  static List<HourPoint> _hours(Map<String, dynamic> h) {
    double? at(String key, int i) =>
        ((h[key] as List?)?[i] as num?)?.toDouble();
    final times = [for (final t in h['time'] as List) _instant(t)!];
    final row = {for (var i = 0; i < times.length; i++) times[i]: i};
    final out = <HourPoint>[];
    for (var i = 0; i < times.length; i++) {
      final next = row[times[i].add(const Duration(hours: 1))];
      if (next == null) continue;
      final temp = at('temperature_2m', i), code = at('weather_code', next);
      if (temp == null || code == null) continue;
      out.add(
        HourPoint(
          timeUtc: times[i],
          temp: temp,
          feelsLike: at('apparent_temperature', i),
          humidity: at('relative_humidity_2m', i),
          cloud: at('cloud_cover', i) ?? 50,
          windKmh: at('wind_speed_10m', i),
          sky: SkyKind.fromWmo(code.toInt()),
          rainProbability: at('precipitation_probability', next),
          rainMm: at('precipitation', next),
          gustKmh: at('wind_gusts_10m', next),
          uv: at('uv_index', next),
          windFrom: at('wind_direction_10m', i),
          visibility: at('visibility', i),
          pressure: at('pressure_msl', i),
          snowDepth: at('snow_depth', i),
          groundTemp: at('soil_temperature_0cm', i),
        ),
      );
    }
    return out;
  }

  static List<DaySummary> _days(
    Map<String, dynamic> d,
    Place place,
    List<HourPoint> hours,
    DateTime now,
  ) {
    final city = CityTime(place.timezone);
    final end = city.dateOf(now).add(const Duration(days: 7));
    final time = d['time'] as List;
    // Open-Meteo usa un desfase fijo para toda la semana: con un cambio de hora
    // por medio, sus días no empiezan a medianoche. Solo se usa el primero.
    final first = city.dateOf(
      _instant(time.first)!.add(const Duration(hours: 12)),
    );
    final out = <DaySummary>[];
    for (var i = 0; i < time.length; i++) {
      final date = DateTime.utc(first.year, first.month, first.day + i);
      if (!date.isBefore(end)) break;
      final own = [for (final s in city.slots(date, hours)) ?s.point];
      final code = (d['weather_code'] as List)[i] as num?;
      final max = (d['temperature_2m_max'] as List)[i] as num?;
      final min = (d['temperature_2m_min'] as List)[i] as num?;
      if (own.isEmpty && (code == null || max == null || min == null)) continue;
      final sun = _sun(d, i, place, city.noonOf(date));
      final shine = (d['sunshine_duration'] as List?)?[i] as num?;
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
          // El de las horas, para que el icono y las barras digan lo mismo.
          sign: fallback?.sign ?? SkySign.of(SkyKind.fromWmo(code!.toInt())),
          min: min?.toDouble() ?? fallback!.min,
          max: max?.toDouble() ?? fallback!.max,
          sunrise: sun.sunrise,
          sunset: sun.sunset,
          alwaysUp: sun.alwaysUp,
          sunHours: shine == null ? null : shine / 3600,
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
