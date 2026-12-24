import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';

/// Cuánto llueve y qué temperatura hace al año, de Open-Meteo. Sirve para elegir el
/// paisaje: si falla, el tiempo sale igual.
class ClimateApi {
  ClimateApi(this._client, this._clock);

  /// Varios años enteros: uno solo puede ser muy seco o muy lluvioso.
  static const _years = 3;

  final http.Client _client;
  final DateTime Function() _clock;

  /// `null` si no se ha podido saber: nunca lanza.
  Future<Site?> fetch(Place place) async {
    try {
      final last = _clock().toUtc().year - 1;
      final r = await getOrFail(
        _client,
        Uri.https('archive-api.open-meteo.com', '/v1/archive', {
          'latitude': '${place.lat}',
          'longitude': '${place.lon}',
          'start_date': '${last - _years + 1}-01-01',
          'end_date': '$last-12-31',
          'daily': 'precipitation_sum,temperature_2m_mean',
          'timezone': 'UTC',
        }),
        limit: const Duration(seconds: 5),
      );
      return parse(utf8.decode(r.bodyBytes, allowMalformed: true));
    } catch (_) {
      return null;
    }
  }

  static Site? parse(String body) {
    final daily =
        (jsonDecode(body) as Map<String, dynamic>)['daily']
            as Map<String, dynamic>;
    double? mean(String name) {
      final days = (daily[name] as List).whereType<num>().toList();
      // Con medio año no se sabe cómo es el año.
      if (days.length < 300) return null;
      return days.fold(0.0, (sum, v) => sum + v) / days.length;
    }

    final rain = mean('precipitation_sum'),
        warmth = mean('temperature_2m_mean');
    return rain == null || warmth == null
        ? null
        : Site(rain: rain * 365.25, warmth: warmth);
  }
}
