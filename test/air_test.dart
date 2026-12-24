import 'dart:convert';
import 'dart:io';

import 'package:cala/data/air_quality_api.dart';
import 'package:cala/data/met_norway_api.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/weather_cache.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/domain/air.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Desde la medianoche de Madrid del 23-12-2026.
final _start = DateTime.utc(2026, 12, 22, 23);

String _body({
  int hours = 48,
  double? Function(int hour)? aqi,
  Map<Pollen, double? Function(int hour)> pollen = const {},
}) => jsonEncode({
  'timezone': 'Europe/Madrid',
  'hourly': {
    'time': [
      for (var i = 0; i < hours; i++)
        _start.add(Duration(hours: i)).millisecondsSinceEpoch ~/ 1000,
    ],
    'european_aqi': [for (var i = 0; i < hours; i++) aqi?.call(i)],
    for (final MapEntry(:key, :value) in pollen.entries)
      '${key.name}_pollen': [for (var i = 0; i < hours; i++) value(i)],
  },
});

void main() {
  test('las bandas del índice europeo', () {
    expect(
      [0, 20, 21, 40, 60, 61, 80, 100, 101].map((v) => airBand(v.toDouble())),
      [0, 0, 1, 1, 2, 3, 3, 4, 5],
    );
  });

  test('el nivel de polen depende de la planta', () {
    expect(Pollen.olive.level(60), 2);
    expect(Pollen.grass.level(60), 3);
    expect(Pollen.ragweed.level(12), 3);
    expect(Pollen.birch.level(.4), 0);
    expect(Pollen.birch.level(1), 1);
  });

  test('el polen es la media del día local, de la planta peor', () {
    final air = AirQualityApi.parse(
      _body(
        aqi: (i) => i + .0,
        pollen: {
          // De día 120 y de noche nada: de media, 60.
          Pollen.olive: (i) => i < 24 ? (i.isEven ? 120 : 0) : 0,
          Pollen.grass: (i) => i < 24 ? 55 : 0,
        },
      ),
    );
    final first = air[_start]!,
        last = air[_start.add(const Duration(hours: 23))]!;
    expect((first.pollen, first.pollenKind), (3, Pollen.grass));
    expect((last.pollen, last.pollenKind), (3, Pollen.grass));
    final next = air[_start.add(const Duration(hours: 24))]!;
    expect((next.pollen, next.pollenKind, next.aqi), (0, null, 24));
  });

  test('fuera de Europa no hay polen, y un día a medias no cuenta', () {
    expect(AirQualityApi.parse(_body(aqi: (_) => 30))[_start]!.pollen, isNull);
    final air = AirQualityApi.parse(
      _body(pollen: {Pollen.birch: (i) => i < 30 ? 90 : null}),
    );
    expect(air[_start]!.pollen, 3);
    expect(air[_start.add(const Duration(hours: 25))], isNull);
  });

  group('en la previsión', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('cala'));
    tearDown(() => folder.deleteSync(recursive: true));
    final madrid = Place(
      name: 'Madrid',
      lat: 40.42,
      lon: -3.7,
      timezone: 'Europe/Madrid',
    );
    var now = DateTime.utc(2026, 12, 23, 12);
    http.Response Function() air = () => http.Response('', 500);
    WeatherRepository repo() {
      final client = MockClient(
        (r) async => r.url.host.startsWith('air')
            ? air()
            : http.Response(
                File('test/data/open_meteo_madrid.json').readAsStringSync(),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              ),
      );
      return WeatherRepository(
        openMeteo: OpenMeteoApi(client),
        metNorway: MetNorwayApi(client, contact: ''),
        cache: WeatherCache(() async => folder),
        clock: () => now,
        air: AirQualityApi(client),
      );
    }

    HourPoint noon(Forecast f) =>
        f.hours.firstWhere((h) => h.timeUtc == DateTime.utc(2026, 12, 23, 12));

    test('si falla, el tiempo sale igual', () async {
      final load = await repo().load(madrid);
      expect((load.failure, load.downloaded), (null, true));
      expect(load.forecast.hasAir, isFalse);
    });

    test(
      'si lo guardado aún vale pero no trae aire, se pide solo eso',
      () async {
        now = DateTime.utc(2026, 12, 23, 12);
        air = () => http.Response('', 500);
        final first = await repo().load(madrid);
        now = now.add(const Duration(minutes: 2));
        expect((await repo().load(madrid)).downloaded, isFalse);
        air = () => http.Response(_body(aqi: (_) => 72), 200);
        final second = await repo().load(madrid);
        expect(noon(second.forecast).aqi, 72);
        expect(second.forecast.fetchedAt, first.forecast.fetchedAt);
        expect(noon((await repo().saved(madrid))!).aqi, 72);
      },
    );

    test('se guarda, y al fallar después vale lo que ya se sabía', () async {
      now = DateTime.utc(2026, 12, 23, 12);
      air = () => http.Response(
        _body(aqi: (_) => 72, pollen: {Pollen.grass: (_) => 30}),
        200,
      );
      expect(noon((await repo().load(madrid)).forecast).aqi, 72);
      final saved = noon((await repo().saved(madrid))!);
      expect(
        (saved.aqi, saved.pollen, saved.pollenKind),
        (72, 2, Pollen.grass),
      );
      air = () => http.Response('', 500);
      now = now.add(const Duration(hours: 1));
      final later = await repo().load(madrid);
      expect(later.downloaded, isTrue);
      expect(noon(later.forecast).aqi, 72);
    });
  });

  test('una previsión guardada por una versión anterior se lee', () {
    final h = HourPoint.fromJson([0, 1, 1, 1, 1, 1, 'clear', 1, 1, 1, 1]);
    expect((h.aqi, h.pollen, h.pollenKind), (null, null, null));
  });
}
