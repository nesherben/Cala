import 'dart:convert';
import 'dart:io';

import 'package:cala/core/weather_failure.dart';
import 'package:cala/data/geocoding_api.dart';
import 'package:cala/data/met_norway_api.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/weather_cache.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/domain/city_time.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sky_sign.dart';
import 'package:cala/domain/sun_times.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final madrid = Place(
  name: 'Madrid',
  lat: 40.4168,
  lon: -3.7038,
  timezone: 'Europe/Madrid',
);
final now = DateTime.utc(2026, 12, 23, 17, 30);

String fixture(String name) => File('test/data/$name.json').readAsStringSync();

void main() {
  test('el punto de rocío sale de la temperatura y la humedad', () {
    HourPoint at(double temp, double? humidity) => HourPoint(
      timeUtc: DateTime.utc(2026),
      temp: temp,
      feelsLike: null,
      humidity: humidity,
      cloud: 0,
      windKmh: null,
      sky: SkyKind.clear,
    );
    expect(at(20, 100).dewPoint, closeTo(20, .01));
    expect(at(25, 60).dewPoint, closeTo(16.7, .1));
    expect(at(0, 50).dewPoint, closeTo(-8.2, .1));
    expect(at(20, null).dewPoint, isNull);
  });

  test('el suelo: seco, mojado, rocío, escarcha, hielo o nieve', () {
    HourPoint at(int hour, double ground, {double rain = 0, double snow = 0}) =>
        HourPoint(
          timeUtc: DateTime.utc(2026, 1, 1, hour),
          temp: 5,
          feelsLike: null,
          humidity: 90,
          cloud: 0,
          windKmh: null,
          sky: SkyKind.clear,
          rainMm: rain,
          snowDepth: snow,
          groundTemp: ground,
        );
    Ground? of(HourPoint p, [List<HourPoint> before = const []]) =>
        groundAt([...before, p], p);
    // Con 5 °C y un 90 % de humedad, el rocío sale a 3,5 °C.
    expect(of(at(6, 6)), Ground.dry);
    expect(of(at(6, 2)), Ground.dew);
    expect(of(at(6, -1)), Ground.frost);
    expect(of(at(6, 6, rain: 1)), Ground.wet);
    expect(of(at(6, -1, rain: 1)), Ground.ice);
    expect(of(at(6, -1, snow: .05)), Ground.snow);
    // Sigue mojado dos horas después de llover, y a la tercera ya no.
    expect(of(at(8, 6), [at(6, 6, rain: 1)]), Ground.wet);
    expect(of(at(9, 6), [at(6, 6, rain: 1)]), Ground.dry);
  });

  group('Open-Meteo', () {
    test('lee una respuesta real', () {
      final f = OpenMeteoApi.parse(fixture('open_meteo_madrid'), madrid, now);
      expect(f.days.length, 7);
      // 8 días pedidos, menos la última hora, que no tiene fila siguiente.
      expect(f.hours.length, 191);
      expect(f.days.first.date, DateTime.utc(2026, 12, 23));
      expect(f.days.first.max, closeTo(12.7, .5));
      final city = CityTime(f.place.timezone);
      final slots = city.slots(f.days.first.date, f.hours);
      expect(slots.map((s) => s.hour), List.generate(24, (i) => i));
      expect(slots.every((s) => s.point != null), isTrue);
      final rise = city.clockHours(f.days.first.sunrise!, f.days.first.date);
      expect(rise, closeTo(8.58, .05));
    });

    test('noche polar en Tromsø', () {
      final f = OpenMeteoApi.parse(
        fixture('open_meteo_tromso'),
        Place(name: 'Tromsø', lat: 69.65, lon: 18.96, timezone: 'Europe/Oslo'),
        now,
      );
      expect(f.days.every((d) => d.sunrise == null && !d.alwaysUp), isTrue);
    });

    test('zona con media hora', () {
      final f = OpenMeteoApi.parse(
        fixture('open_meteo_delhi'),
        Place(name: 'Delhi', lat: 28.61, lon: 77.21, timezone: 'Asia/Kolkata'),
        now,
      );
      final slots = CityTime('Asia/Kolkata').slots(f.days[0].date, f.hours);
      expect(slots.length, 24);
      expect(slots.every((s) => s.point != null), isTrue);
    });

    test('aguanta campos nulos y avisa si no se entiende', () {
      final j = jsonDecode(fixture('open_meteo_madrid')) as Map;
      (j['hourly'] as Map)['temperature_2m'][5] = null;
      (j['hourly'] as Map)['precipitation_probability'][6] = null;
      (j['daily'] as Map)['temperature_2m_max'][0] = null;
      (j['daily'] as Map)['sunrise'][0] = null;
      final f = OpenMeteoApi.parse(jsonEncode(j), madrid, now);
      expect(f.hours.length, 190);
      expect(f.days.first.max, greaterThan(5));
      expect(f.days.first.sunrise, isNotNull);
      expect(
        () => OpenMeteoApi.parse('<html>', madrid, now),
        throwsA(WeatherFailure.service),
      );
      expect(
        () => OpenMeteoApi.parse('{}', madrid, now),
        throwsA(WeatherFailure.service),
      );
    });

    test('la lluvia de una fila es de la hora anterior', () {
      final j = jsonDecode(fixture('open_meteo_madrid')) as Map;
      final h = j['hourly'] as Map;
      for (var i = 0; i < 192; i++) {
        h['weather_code'][i] = i == 17 ? 63 : 0;
        h['precipitation'][i] = i == 17 ? 2.5 : 0;
      }
      final f = OpenMeteoApi.parse(jsonEncode(j), madrid, now);
      final slots = CityTime('Europe/Madrid').slots(f.days[0].date, f.hours);
      expect(slots[16].point!.sky, SkyKind.rain);
      expect(slots[16].point!.rainMm, 2.5);
      expect(slots.where((s) => s.point!.sky.isWet).length, 1);
      // Una sola hora, pero de más de un milímetro.
      expect(f.days[0].sign, SkySign.showers);
      expect(f.days[1].sign, SkySign.clear);
    });

    test('listas cortas o vacías son un fallo del servicio', () {
      for (final broken in [
        (Map<dynamic, dynamic> j) =>
            ((j['hourly'] as Map)['temperature_2m'] as List).length = 5,
        (Map<dynamic, dynamic> j) =>
            ((j['daily'] as Map)['time'] as List).clear(),
        (Map<dynamic, dynamic> j) => j.remove('daily'),
      ]) {
        final j = jsonDecode(fixture('open_meteo_madrid')) as Map;
        broken(j);
        expect(
          () => OpenMeteoApi.parse(jsonEncode(j), madrid, now),
          throwsA(WeatherFailure.service),
        );
      }
    });

    test('lee una previsión guardada por la versión anterior', () {
      final f = OpenMeteoApi.parse(fixture('open_meteo_madrid'), madrid, now);
      final j = jsonDecode(jsonEncode(f.toJson())) as Map<String, dynamic>;
      for (final h in j['hours'] as List) {
        (h as List).length = 9;
      }
      expect(Forecast.fromJson(j).hours.first.uv, isNull);
    });

    test('se guarda y se recupera igual', () {
      final f = OpenMeteoApi.parse(fixture('open_meteo_madrid'), madrid, now);
      final copy = Forecast.fromJson(
        jsonDecode(jsonEncode(f.toJson())) as Map<String, dynamic>,
      );
      expect(jsonEncode(copy.toJson()), jsonEncode(f.toJson()));
    });
  });

  group('MET Norway', () {
    Forecast read({Forecast? previous}) => MetNorwayApi.parse(
      fixture('met_madrid'),
      madrid,
      now,
      expires: now.add(const Duration(hours: 3)),
      previous: previous,
    );

    test('interpola y cubre los tramos de 6 horas', () {
      final f = read();
      expect(f.days.length, 7);
      final byTime = {for (final h in f.hours) h.timeUtc: h};
      expect(byTime[DateTime.utc(2026, 12, 23, 17)]!.temp, 8.6);
      expect(
        byTime[DateTime.utc(2026, 12, 23, 17)]!.windKmh,
        closeTo(11.16, .01),
      );
      // Cuarto día completo: allí el servicio ya solo da una hora de cada seis.
      final slots = CityTime('Europe/Madrid').slots(f.days[3].date, f.hours);
      expect(slots.where((s) => s.point != null).length, 24);
      expect(f.hours.every((h) => h.rainProbability == null), isTrue);
    });

    test('las horas pasadas salen de lo guardado o quedan sin datos', () {
      final city = CityTime('Europe/Madrid');
      final alone = read();
      final empty = city.slots(alone.days.first.date, alone.hours);
      expect(empty.length, 24);
      expect(empty[3].point, isNull);
      final before = OpenMeteoApi.parse(
        fixture('open_meteo_madrid'),
        madrid,
        now,
      );
      final joined = read(previous: before);
      final full = city.slots(joined.days.first.date, joined.hours);
      expect(full.every((s) => s.point != null), isTrue);
    });

    test('tabla de símbolos', () {
      const table = {
        'clearsky_day': SkyKind.clear,
        'fair_night': SkyKind.clear,
        'partlycloudy_day': SkyKind.partly,
        'cloudy': SkyKind.cloudy,
        'fog': SkyKind.fog,
        'lightrainshowers_day': SkyKind.rain,
        'heavyrainandthunder': SkyKind.storm,
        'lightsleet': SkyKind.snow,
        'snowshowersandthunder_day': SkyKind.storm,
        'heavysnow': SkyKind.snow,
      };
      table.forEach((k, v) => expect(SkyKind.fromMetSymbol(k), v, reason: k));
    });
  });

  test('tabla de códigos de Open-Meteo', () {
    const table = {
      0: SkyKind.clear,
      1: SkyKind.clear,
      2: SkyKind.partly,
      3: SkyKind.cloudy,
      45: SkyKind.fog,
      48: SkyKind.fog,
      51: SkyKind.rain,
      67: SkyKind.rain,
      71: SkyKind.snow,
      77: SkyKind.snow,
      80: SkyKind.rain,
      82: SkyKind.rain,
      85: SkyKind.snow,
      86: SkyKind.snow,
      95: SkyKind.storm,
      99: SkyKind.storm,
    };
    table.forEach((k, v) => expect(SkyKind.fromWmo(k), v, reason: '$k'));
  });

  test('búsqueda de ciudades', () {
    final r = GeocodingApi.parse(fixture('geocoding_toledo'));
    expect(r.length, 6);
    expect(r.first.label, 'Toledo, Ohio, Estados Unidos');
    expect(r.first.place.timezone, 'America/New_York');
    expect(GeocodingApi.parse('{"generationtime_ms":1}'), isEmpty);
  });

  group('calendario', () {
    final city = CityTime('Europe/Madrid');

    test('días de 23 y 25 horas', () {
      final spring = city.slots(DateTime.utc(2027, 3, 28), []);
      expect(spring.length, 23);
      expect(spring.map((s) => s.hour), isNot(contains(2)));
      final autumn = city.slots(DateTime.utc(2026, 10, 25), []);
      expect(autumn.length, 25);
      expect(autumn.where((s) => s.hour == 2).length, 2);
    });

    test('la fecha es la de la ciudad y no la del móvil', () {
      expect(
        CityTime('Pacific/Auckland').dateOf(now),
        DateTime.utc(2026, 12, 24),
      );
    });

    test('Open-Meteo con cambio de hora a mitad de semana', () {
      // Desfase fijo de verano: desde el domingo sus días empiezan a las 23.
      final start =
          DateTime.utc(2026, 10, 22, 22).millisecondsSinceEpoch ~/ 1000;
      List<int> daily(int add) => [
        for (var i = 0; i < 7; i++) start + i * 86400 + add,
      ];
      final f = OpenMeteoApi.parse(
        jsonEncode({
          'timezone': 'Europe/Madrid',
          'hourly': {
            'time': [for (var i = 0; i < 192; i++) start + i * 3600],
            'temperature_2m': [for (var i = 0; i < 192; i++) i],
            'weather_code': List.filled(192, 0),
          },
          'daily': {
            'time': daily(0),
            'weather_code': List.filled(7, 0),
            'temperature_2m_max': List.filled(7, 20),
            'temperature_2m_min': List.filled(7, 10),
            'sunrise': daily(8 * 3600),
            'sunset': daily(19 * 3600),
          },
        }),
        madrid,
        DateTime.utc(2026, 10, 23, 10),
      );
      expect(f.days.map((d) => d.date.day), [23, 24, 25, 26, 27, 28, 29]);
      final monday = city.slots(DateTime.utc(2026, 10, 26), f.hours);
      expect(monday.length, 24);
      expect(monday.first.point!.temp, 73);
    });
  });

  group('sol', () {
    test('Madrid en diciembre, con menos de 5 minutos de error', () {
      final f = OpenMeteoApi.parse(fixture('open_meteo_madrid'), madrid, now);
      final city = CityTime('Europe/Madrid');
      for (final d in f.days) {
        final own = sunTimes(madrid.lat, madrid.lon, city.noonOf(d.date));
        for (final (a, b) in [
          (own.sunrise, d.sunrise),
          (own.sunset, d.sunset),
        ]) {
          expect(a!.difference(b!).inSeconds.abs(), lessThan(300));
        }
      }
    });

    test('Tromsø y el otro lado del mundo', () {
      final oslo = CityTime('Europe/Oslo');
      final winter = sunTimes(
        69.65,
        18.96,
        oslo.noonOf(DateTime.utc(2026, 12, 23)),
      );
      expect((winter.sunrise, winter.alwaysUp), (null, false));
      final summer = sunTimes(
        69.65,
        18.96,
        oslo.noonOf(DateTime.utc(2026, 6, 21)),
      );
      expect((summer.sunrise, summer.alwaysUp), (null, true));
      final date = DateTime.utc(2026, 12, 23), apia = CityTime('Pacific/Apia');
      final samoa = sunTimes(-13.83, -171.77, apia.noonOf(date));
      expect(apia.clockHours(samoa.sunrise!, date), inInclusiveRange(5, 8));
    });
  });

  group('repositorio', () {
    late Directory folder;
    late DateTime clock;
    late List<http.Request> requests;
    http.Response Function(http.Request) main = (_) => http.Response('', 500);
    http.Response Function(http.Request) backup = main;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('cala');
      clock = now;
      requests = [];
      main = (_) => http.Response(fixture('open_meteo_madrid'), 200);
      backup = (_) => http.Response(
        fixture('met_madrid'),
        200,
        headers: {'last-modified': 'Wed, 23 Dec 2026 16:59:28 GMT'},
      );
    });
    tearDown(() => folder.deleteSync(recursive: true));

    WeatherRepository build({String contact = 'x'}) {
      final client = MockClient((r) async {
        requests.add(r);
        return r.url.host == 'api.met.no' ? backup(r) : main(r);
      });
      return WeatherRepository(
        openMeteo: OpenMeteoApi(client),
        metNorway: MetNorwayApi(client, contact: contact),
        cache: WeatherCache(() async => folder),
        clock: () => clock,
      );
    }

    Never offline(http.Request _) => throw const SocketException('sin red');

    test('correcto, y 30 minutos sin volver a preguntar', () async {
      final repo = build();
      expect((await repo.load(madrid)).downloaded, isTrue);
      clock = now.add(const Duration(minutes: 29));
      expect((await repo.load(madrid)).downloaded, isFalse);
      expect(requests.length, 1);
      expect(requests.single.url.queryParameters['latitude'], '40.42');
      clock = now.add(const Duration(minutes: 31));
      expect((await repo.load(madrid)).downloaded, isTrue);
    });

    test('lo guardado sin días pasados se pide otra vez, una sola', () async {
      final repo = build();
      final fresh = (await repo.load(madrid)).forecast;
      final cache = WeatherCache(() async => folder);
      await cache.write(Forecast.fromJson(fresh.toJson()..remove('pastAsked')));
      expect((await repo.load(madrid)).downloaded, isTrue);
      expect((await repo.load(madrid)).downloaded, isFalse);
      // Sin red vale lo que hubiera.
      await cache.write(Forecast.fromJson(fresh.toJson()..remove('pastAsked')));
      main = offline;
      backup = offline;
      expect((await repo.load(madrid)).forecast.days, isNotEmpty);
    });

    test('con un 429 usa el respaldo y no insiste en una hora', () async {
      main = (_) => http.Response('', 429);
      final repo = build();
      final r = await repo.load(madrid);
      expect(r.forecast.source, WeatherSource.metNorway);
      expect(r.failure, isNull);
      expect(requests.last.headers['User-Agent'], 'Cala/1.0 x');
      await repo.load(
        Place(name: 'B', lat: 41, lon: 2, timezone: 'Europe/Madrid'),
      );
      expect(requests.where((q) => q.url.host != 'api.met.no').length, 1);
    });

    test('renueva MET Norway con un 304', () async {
      main = (_) => http.Response('', 500);
      final repo = build();
      await repo.load(madrid);
      clock = now.add(const Duration(hours: 4));
      backup = (r) {
        expect(r.headers['If-Modified-Since'], 'Wed, 23 Dec 2026 16:59:28 GMT');
        return http.Response('', 304);
      };
      expect((await repo.load(madrid)).forecast.fetchedAt, clock);
    });

    test('ambos caídos: lo guardado con aviso, o el fallo', () async {
      final repo = build();
      await repo.load(madrid);
      main = offline;
      backup = offline;
      clock = now.add(const Duration(hours: 5));
      final r = await repo.load(madrid);
      expect(r.failure, WeatherFailure.offline);
      expect(r.forecast.fetchedAt, now);
      expect(
        repo.load(Place(name: 'B', lat: 41, lon: 2, timezone: 'UTC')),
        throwsA(WeatherFailure.offline),
      );
    });

    test('sin contacto no se llama a MET Norway', () async {
      main = offline;
      await expectLater(
        build(contact: '').load(madrid),
        throwsA(WeatherFailure.offline),
      );
      expect(requests.length, 1);
    });

    test('la pausa por límite sobrevive a cerrar la aplicación', () async {
      main = (_) => http.Response('', 429);
      await build().load(madrid);
      requests.clear();
      clock = now.add(const Duration(minutes: 50));
      await build().load(
        Place(name: 'B', lat: 41, lon: 2, timezone: 'Europe/Madrid'),
      );
      expect(requests.every((r) => r.url.host == 'api.met.no'), isTrue);
    });

    test(
      'cada ciudad conserva lo suyo, también desde la versión anterior',
      () async {
        final repo = build();
        final other = Place(name: 'B', lat: 41, lon: 2, timezone: 'UTC');
        await Future.wait([repo.load(madrid), repo.load(other)]);
        expect((await repo.saved(madrid))!.place.name, 'Madrid');
        expect((await repo.saved(other))!.place.name, 'B');
        File('${folder.path}/forecast_40.42_-3.7.json')
            .renameSync('${folder.path}/forecast.json');
        expect((await repo.saved(madrid))!.place.name, 'Madrid');
      },
    );

    test('de las ciudades quitadas no queda rastro', () async {
      final repo = build();
      final other = Place(name: 'B', lat: 41, lon: 2, timezone: 'UTC');
      await repo.load(madrid);
      await repo.load(other);
      final own = File('${folder.path}/forecast_40.42_-3.7.json');
      own.renameSync('${folder.path}/forecast.json');
      File('${folder.path}/pause.txt').writeAsStringSync('1');
      await repo.keepOnly([madrid]);
      expect(
        {for (final f in folder.listSync()) f.uri.pathSegments.last},
        {'forecast_40.42_-3.7.json', 'pause.txt'},
      );
      expect(await repo.saved(madrid), isNotNull);
    });

    test('una respuesta con letras rotas usa lo guardado', () async {
      await build().load(madrid);
      clock = now.add(const Duration(hours: 2));
      main = (_) => http.Response.bytes([0xff, 0xfe, 0x7b], 200);
      final r = await build().load(madrid);
      expect(r.forecast.source, WeatherSource.metNorway);
    });

    test('un archivo dañado no rompe nada', () async {
      File('${folder.path}/forecast_40.42_-3.7.json').writeAsStringSync('{mal');
      expect((await build().load(madrid)).downloaded, isTrue);
    });
  });

  testWidgets('tiempo agotado', (tester) async {
    final api = OpenMeteoApi(
      MockClient(
        (_) => Future.delayed(const Duration(minutes: 1), () {
          return http.Response('', 200);
        }),
      ),
    );
    final result = expectLater(
      api.fetch(madrid, now),
      throwsA(WeatherFailure.timeout),
    );
    await tester.pump(const Duration(seconds: 10));
    await result;
    await tester.pump(const Duration(minutes: 1));
  });
}
