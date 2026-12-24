import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';
import '../domain/sea.dart';

/// Olas y temperatura del agua, de Open-Meteo. Son un añadido: si fallan, el tiempo
/// sale igual.
class MarineApi {
  MarineApi(this._client);

  static const _wait = Duration(seconds: 5);

  final http.Client _client;

  /// Por instante, y vacío si allí no hay mar. `null` si no se ha podido saber: nunca
  /// lanza.
  Future<Map<DateTime, SeaPoint>?> fetch(Place place) async {
    try {
      final r = await getOrFail(
        _client,
        Uri.https('marine-api.open-meteo.com', '/v1/marine', {
          'latitude': '${place.lat}',
          'longitude': '${place.lon}',
          'hourly': 'wave_height,sea_surface_temperature',
          'timezone': 'auto',
          'forecast_days': '8',
          'past_days': '${Forecast.pastDays}',
          'timeformat': 'unixtime',
        }),
        limit: _wait,
      );
      return parse(utf8.decode(r.bodyBytes, allowMalformed: true));
    } catch (_) {
      return null;
    }
  }

  static Map<DateTime, SeaPoint> parse(String body) {
    final h =
        (jsonDecode(body) as Map<String, dynamic>)['hourly']
            as Map<String, dynamic>;
    final times = h['time'] as List;
    final waves = h['wave_height'] as List;
    final water = h['sea_surface_temperature'] as List;
    return {
      for (var i = 0; i < times.length; i++)
        if (waves[i] != null || water[i] != null)
          DateTime.fromMillisecondsSinceEpoch(
            (times[i] as num).toInt() * 1000,
            isUtc: true,
          ): SeaPoint(
            wave: (waves[i] as num?)?.toDouble(),
            temp: (water[i] as num?)?.toDouble(),
          ),
    };
  }
}
