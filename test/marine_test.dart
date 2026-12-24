import 'dart:convert';
import 'dart:io';

import 'package:cala/core/units.dart';
import 'package:cala/data/marine_api.dart';
import 'package:cala/data/met_norway_api.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/weather_cache.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _noon = DateTime.utc(2026, 12, 23, 12);

String _body(double? wave, double? water) => jsonEncode({
  'hourly': {
    'time': [
      for (var i = 0; i < 24; i++)
        _noon.add(Duration(hours: i)).millisecondsSinceEpoch ~/ 1000,
    ],
    'wave_height': List.filled(24, wave),
    'sea_surface_temperature': List.filled(24, water),
  },
});

void main() {
  test('en la costa da olas y agua; en el interior, nada', () {
    final sea = MarineApi.parse(_body(1.2, 15))[_noon]!;
    expect((sea.wave, sea.temp), (1.2, 15));
    expect(MarineApi.parse(_body(null, null)), isEmpty);
  });

  group('en la previsión', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('cala'));
    tearDown(() => folder.deleteSync(recursive: true));
    final place = Place(
      name: 'Madrid',
      lat: 40.42,
      lon: -3.7,
      timezone: 'Europe/Madrid',
    );
    var now = _noon, asked = 0;
    http.Response Function() sea = () => http.Response('', 500);
    WeatherRepository repo() {
      final client = MockClient((r) async {
        if (r.url.host.startsWith('marine')) {
          asked++;
          return sea();
        }
        return http.Response(
          File('test/data/open_meteo_madrid.json').readAsStringSync(),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      return WeatherRepository(
        openMeteo: OpenMeteoApi(client),
        metNorway: MetNorwayApi(client, contact: ''),
        cache: WeatherCache(() async => folder),
        clock: () => now,
        sea: MarineApi(client),
      );
    }

    test('si falla, se vuelve a pedir; si no hay mar, no', () async {
      now = _noon;
      asked = 0;
      sea = () => http.Response('', 500);
      final first = await repo().load(place);
      expect((first.failure, first.forecast.seaAsked), (null, false));
      now = now.add(const Duration(minutes: 1));
      sea = () => http.Response(_body(null, null), 200);
      final second = await repo().load(place);
      expect((second.forecast.seaAsked, second.forecast.hasSea), (true, false));
      expect(asked, 2);
      await repo().load(place);
      expect(asked, 2);
    });

    test('se guarda, y al fallar después vale lo que ya se sabía', () async {
      now = _noon;
      sea = () => http.Response(_body(1.2, 15), 200);
      await repo().load(place);
      sea = () => http.Response('', 500);
      now = now.add(const Duration(hours: 1));
      final f = (await repo().load(place)).forecast;
      final h = f.hours.firstWhere((h) => h.timeUtc == _noon);
      expect((h.wave, h.seaTemp), (1.2, 15));
    });
  });

  test('con olas altas el mar se mueve más', () {
    final engine = SceneEngine(216, 278);
    // Cuántos píxeles vecinos cambian de color en el agua.
    int rough(double? wave) {
      final s = SceneState()
        ..advance(
          SceneParams(
            hour: 13,
            sky: SkyKind.clear,
            cloud: 0,
            windKmh: 10,
            sunrise: 7.6,
            sunset: 18.4,
            wave: wave,
          ),
          snap: true,
        );
      engine.render(s, 3);
      final p = engine.pixels;
      var n = 0;
      for (var y = 175; y < 215; y++) {
        for (var x = 1; x < 100; x++) {
          if (p[y * 216 + x] != p[y * 216 + x - 1]) n++;
        }
      }
      return n;
    }

    expect(rough(.2), rough(null));
    expect(rough(3), isNot(rough(null)));
  });

  test('cada medida en su unidad', () {
    const metric = Units();
    const us = Units(
      temperature: TemperatureUnit.fahrenheit,
      wind: WindUnit.mph,
      rain: RainUnit.inch,
    );
    expect('${us.wave(1)}', contains('ft'));
    expect('${us.snow(.254)}', '10 in');
    expect('${us.distance(1609.344 * 12)}', '12 mi');
    expect('${us.pressure(1013.25)}', contains('29'));
    expect('${metric.pressure(1013.25)}', '1013 hPa');
    expect('${metric.distance(24000)}', '24 km');
  });
}
