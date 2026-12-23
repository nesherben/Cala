import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../core/strings.dart';
import '../core/weather_failure.dart';
import '../domain/place.dart';

/// [label] distingue ciudades con el mismo nombre: «Toledo, Ohio, Estados
/// Unidos».
typedef CityMatch = ({Place place, String label});

class GeocodingApi {
  GeocodingApi(this._client);

  final http.Client _client;

  Future<List<CityMatch>> search(String name) async {
    final r = await getOrFail(
      _client,
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': name,
        'count': '6',
        'language': tr.code,
      }),
    );
    return parse(utf8.decode(r.bodyBytes, allowMalformed: true));
  }

  static List<CityMatch> parse(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      return [
        for (final c in (j['results'] as List? ?? const []).cast<Map>())
          _match(c),
      ];
    } catch (_) {
      throw WeatherFailure.service;
    }
  }

  static CityMatch _match(Map<dynamic, dynamic> c) {
    final name = c['name'] as String;
    final region = [
      c['admin1'],
      c['country'],
    ].whereType<String>().where((s) => s != name).toSet().join(', ');
    return (
      place: Place(
        name: name,
        lat: (c['latitude'] as num).toDouble(),
        lon: (c['longitude'] as num).toDouble(),
        timezone: c['timezone'] as String? ?? 'UTC',
        region: region.isEmpty ? null : region,
      ),
      label: region.isEmpty ? name : '$name, $region',
    );
  }
}
