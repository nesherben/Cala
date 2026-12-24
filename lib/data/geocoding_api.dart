import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/http_json.dart';
import '../core/strings.dart';
import '../core/weather_failure.dart';
import '../domain/forecast.dart';
import '../domain/place.dart';

/// [label] distingue ciudades con el mismo nombre: «Toledo, Ohio, Estados
/// Unidos».
typedef CityMatch = ({Place place, String label});

class GeocodingApi {
  GeocodingApi(this._client);

  final http.Client _client;

  Future<List<CityMatch>> search(String name) async =>
      parse(await _ask(name, 6));

  /// Cuánta gente vive en [place], buscándolo por su nombre: de los que se llaman
  /// igual, el mayor de los que están ahí mismo. `null` si no se ha podido preguntar: nunca lanza.
  Future<Site?> siteOf(Place place) async {
    if (place.isHere && place.spot == null) return null;
    try {
      return parseSite(
        // Es un añadido: la previsión no debe esperarlo mucho.
        await _ask(place.name, 10, limit: const Duration(seconds: 5)),
        place,
      );
    } catch (_) {
      return null;
    }
  }

  static const _near = 20.0;

  static Site parseSite(String body, Place place) {
    final j = jsonDecode(body) as Map<String, dynamic>;
    final name = place.name.toLowerCase();
    num? people;
    var best = _near, same = false;
    for (final c in (j['results'] as List? ?? const []).cast<Map>()) {
      final found = _match(c).place, km = found.kmTo(place);
      if (km > _near) continue;
      final lives = c['population'] as num?;
      if (found.name.toLowerCase() == name) {
        // Un barrio o un apeadero pueden llamarse como su ciudad: vale la mayor.
        if (!same || (lives ?? 0) > (people ?? 0)) people = lives;
        same = true;
      } else if (!same && km <= best) {
        (best, people) = (km, lives);
      }
    }
    return Site(people: people?.toInt(), peopleAsked: true);
  }

  Future<String> _ask(String name, int count, {Duration? limit}) async {
    final r = await getOrFail(
      _client,
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': name,
        'count': '$count',
        'language': tr.code,
      }),
      limit: limit ?? const Duration(seconds: 9),
    );
    return utf8.decode(r.bodyBytes, allowMalformed: true);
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
