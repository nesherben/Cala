import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../domain/air.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';

/// Aire y polen de CAMS (Copernicus), servidos por Open-Meteo. Son un añadido: si
/// fallan, el tiempo sale igual.
class AirQualityApi {
  AirQualityApi(this._client);

  static const _wait = Duration(seconds: 5);

  /// Con menos horas, la media no es la del día.
  static const _minHours = 12;

  final http.Client _client;

  /// Por instante. Vacío si no se ha podido saber: nunca lanza.
  Future<Map<DateTime, AirPoint>> fetch(Place place) async {
    try {
      final r = await getOrFail(
        _client,
        Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
          'latitude': '${place.lat}',
          'longitude': '${place.lon}',
          'hourly': [
            'european_aqi',
            for (final p in Pollen.values) '${p.name}_pollen',
          ].join(','),
          'timezone': 'auto',
          'forecast_days': '7',
          'past_days': '${Forecast.pastDays}',
          'timeformat': 'unixtime',
        }),
        limit: _wait,
      );
      return parse(utf8.decode(r.bodyBytes, allowMalformed: true));
    } catch (_) {
      return const {};
    }
  }

  static Map<DateTime, AirPoint> parse(String body) {
    final j = jsonDecode(body) as Map<String, dynamic>;
    final h = j['hourly'] as Map<String, dynamic>;
    final city = CityTime(j['timezone'] as String);
    final times = [
      for (final t in h['time'] as List)
        DateTime.fromMillisecondsSinceEpoch(
          (t as num).toInt() * 1000,
          isUtc: true,
        ),
    ];
    double? at(String key, int i) =>
        ((h[key] as List?)?[i] as num?)?.toDouble();
    final days = [for (final t in times) city.dateOf(t)];
    // De cada día, la planta de nivel más alto; a igual nivel, la que más tiene.
    final worst = <DateTime, (int, double, Pollen)>{};
    for (final day in days.toSet()) {
      for (final p in Pollen.values) {
        final grains = [
          for (var i = 0; i < times.length; i++)
            if (days[i] == day) ?at('${p.name}_pollen', i),
        ];
        if (grains.length < _minHours) continue;
        final mean = grains.reduce((a, b) => a + b) / grains.length;
        final level = p.level(mean), old = worst[day];
        if (old == null || level > old.$1 || level == old.$1 && mean > old.$2) {
          worst[day] = (level, mean, p);
        }
      }
    }
    return {
      for (var i = 0; i < times.length; i++)
        if ((at('european_aqi', i), worst[days[i]])
            case (final aqi, final pollen) when aqi != null || pollen != null)
          times[i]: AirPoint(
            aqi: aqi,
            pollen: pollen?.$1,
            pollenKind: pollen == null || pollen.$1 == 0 ? null : pollen.$3,
          ),
    };
  }
}
