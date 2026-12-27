import 'dart:convert';
import 'dart:io';

import 'package:cala/core/strings.dart';
import 'package:cala/core/units.dart';
import 'package:cala/core/weather_failure.dart';
import 'package:cala/data/background_refresh.dart';
import 'package:cala/data/diary_store.dart';
import 'package:cala/data/festive_store.dart';
import 'package:cala/data/landscape_store.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/data/place_store.dart';
import 'package:cala/data/rain_alerts.dart';
import 'package:cala/data/units_store.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/data/widget_cities.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/diary.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/rain_alert.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sky_sign.dart';
import 'package:flutter_test/flutter_test.dart';

/// Las 12 del mediodía en la hora del móvil, sea cual sea.
final noon = DateTime(2026, 12, 24, 12).toUtc();
final valencia = Place(
  name: 'Valencia',
  lat: 39.47,
  lon: -.38,
  timezone: 'Europe/Madrid',
);

HourPoint hour(int i, SkyKind sky, {double chance = 80, double mm = 1}) =>
    HourPoint(
      timeUtc: noon.add(Duration(hours: i)),
      temp: 12,
      feelsLike: 11,
      humidity: 60,
      cloud: 50,
      windKmh: 10,
      sky: sky,
      rainProbability: chance,
      rainMm: sky.isWet ? mm : 0,
    );

Forecast forecast(List<HourPoint> hours, {Place? place}) => Forecast(
  place: place ?? valencia,
  source: WeatherSource.openMeteo,
  fetchedAt: noon,
  expiresAt: noon.add(const Duration(minutes: 30)),
  hours: hours,
  days: [
    for (var d = -2; d <= 1; d++)
      DaySummary(
        date: DateTime.utc(2026, 12, 24 + d),
        sign: SkySign.partly,
        min: 5,
        max: 15,
        sunrise: DateTime.utc(2026, 12, 24 + d, 7, 19),
        sunset: DateTime.utc(2026, 12, 24 + d, 16, 42),
        alwaysUp: false,
      ),
  ],
);

const dry = SkyKind.cloudy, wet = SkyKind.rain;

class _Places implements PlaceStore {
  @override
  Future<SavedPlaces?> read() async => (all: [valencia], active: 0);
  @override
  Future<void> write(SavedPlaces places) async {}
}

class _Units implements UnitsStore {
  @override
  Future<Units?> read() async => null;
  @override
  Future<void> write(Units units) async {}
}

class _Festive implements FestiveStore {
  @override
  Future<bool> read() async => false;
  @override
  Future<void> write(bool on) async {}
}

class _Landscape implements LandscapeStore {
  @override
  Future<LandscapeChoice> read() async => LandscapeChoice.auto;
  @override
  Future<void> write(LandscapeChoice choice) async {}
}

class _Repository implements WeatherRepository {
  _Repository(this.load_);
  final WeatherLoad load_;
  @override
  Future<WeatherLoad> load(Place place) async => load_;
  @override
  Future<Forecast?> saved(Place place) async => null;
  @override
  Future<void> keepOnly(List<Place> places) async {}
}

class _Publisher implements WidgetPublisher {
  final done = <bool>[];
  final cities = <String?>[];
  @override
  Future<void> publish(
    Forecast f,
    Units u, {
    bool festive = true,
    LandscapeChoice landscape = LandscapeChoice.auto,
    String? city,
  }) async {
    cities.add(city);
    done.add(festive);
  }
}

class _Alerts implements RainAlerts {
  bool on = true;
  DateTime? before;
  final shown = <String>[];
  @override
  Future<bool> isOn() async => on;
  @override
  Future<bool> set(bool on) async => on;
  @override
  Future<DateTime?> last() async => before;
  @override
  Future<void> show(
    String title,
    String text,
    DateTime start, {
    required String channel,
  }) async {
    shown.add('$title. $text');
    before = start;
  }
}

void main() {
  setUp(() => tr = const Strings('es'));

  group('lluvia que viene', () {
    RainAhead? ahead(List<HourPoint> hours, {int minute = 20}) =>
        rainAhead(forecast(hours), noon.add(Duration(minutes: minute)));

    test('avisa de la próxima hora, no de la que ya cae', () {
      expect(ahead([hour(0, dry), hour(1, wet)])?.start, hour(1, wet).timeUtc);
      expect(ahead([hour(0, wet), hour(1, wet)]), isNull);
      expect(ahead([hour(0, dry), hour(1, dry)]), isNull);
    });
    test('ni de la lejana ni de la dudosa', () {
      final far = [for (var i = 0; i < 3; i++) hour(i, dry), hour(3, wet)];
      expect(ahead(far), isNull);
      expect(ahead([hour(0, dry), hour(1, wet, chance: 30)]), isNull);
      expect(ahead([hour(0, dry), hour(1, wet, mm: .1)]), isNull);
    });
    test('una llovizna dudosa no tapa la tormenta de detrás', () {
      final found = ahead([
        hour(0, dry),
        hour(1, wet, chance: 30),
        hour(2, SkyKind.storm),
      ]);
      expect(found?.sky, SkyKind.storm);
    });
    test('sin la hora actual no se afirma nada', () {
      expect(ahead([hour(-3, dry), hour(1, wet)]), isNull);
      expect(ahead([hour(1, wet)]), isNull);
    });
  });

  group('con la app cerrada', () {
    late _Alerts alerts;
    late _Publisher publisher;
    late Directory folder;
    setUp(() {
      folder = Directory.systemTemp.createTempSync('cala_cities');
      addTearDown(() => folder.deleteSync(recursive: true));
      alerts = _Alerts();
      publisher = _Publisher();
    });
    Future<void> run({DateTime? now, WeatherFailure? failure}) {
      final repository = _Repository((
        forecast: forecast([hour(0, dry), hour(1, wet)]),
        failure: failure,
        downloaded: failure == null,
      ));
      return BackgroundRefresh(
        places: _Places(),
        units: _Units(),
        festive: _Festive(),
        landscape: _Landscape(),
        repository: repository,
        publisher: publisher,
        cities: WidgetCities(() async => folder, repository, publisher),
        alerts: alerts,
        clock: () => now ?? noon.add(const Duration(minutes: 5)),
        usualUnits: const Units(),
      ).run();
    }

    test('prepara también la ciudad fija de un widget', () async {
      final id = WidgetCities.idOf(valencia);
      File('${folder.path}/widget_pins.json')
          .writeAsStringSync(jsonEncode({'7': id, '9': 'quitada'}));
      final old = Directory('${folder.path}/widget_quitada')..createSync();
      File('${old.path}_sizes.json').writeAsStringSync('[]');
      Directory('${folder.path}/widget').createSync();
      await run();
      expect(publisher.cities, [null, id]);
      // Lo de una ciudad que ya no está se borra; lo de la aplicación, no.
      expect(old.existsSync(), isFalse);
      expect(File('${old.path}_sizes.json').existsSync(), isFalse);
      expect(Directory('${folder.path}/widget').existsSync(), isTrue);
    });
    test('deja la lista de ciudades al lado nativo', () async {
      final here = Place(
        name: Place.hereName,
        lat: 1,
        lon: 2,
        timezone: 'Europe/Madrid',
        isHere: true,
      );
      await WidgetCities(
        () async => folder,
        _Repository((
          forecast: forecast([hour(0, dry)]),
          failure: null,
          downloaded: true,
        )),
        publisher,
      ).save([valencia, here]);
      final list = jsonDecode(
        File('${folder.path}/widget_cities.json').readAsStringSync(),
      ) as List;
      expect(list.map((c) => (c as Map)['id']), ['39.47_-0.38', 'here']);
      expect((list.first as Map)['name'], 'Valencia');
    });

    test('deja al día el widget y avisa una sola vez', () async {
      await run();
      await run();
      expect(publisher.done, [false, false]);
      expect(alerts.shown, hasLength(1));
      expect(
        alerts.shown.single,
        startsWith('Lluvia en Valencia. Empieza hacia'),
      );
    });
    test('apagados, solo el widget', () async {
      alerts.on = false;
      await run();
      expect(publisher.done, hasLength(1));
      expect(alerts.shown, isEmpty);
    });
    test('sin red no toca nada', () async {
      await run(failure: WeatherFailure.offline);
      expect(publisher.done, isEmpty);
      expect(alerts.shown, isEmpty);
    });
    test('de noche no avisa', () {
      bool quiet(int h) => BackgroundRefresh.isQuiet(DateTime(2026, 12, 24, h));
      expect([21, 22, 3, 7, 8].map(quiet), [false, true, true, true, false]);
    });
  });

  group('diario', () {
    final hours = [for (var i = -60; i < 12; i++) hour(i, dry)];
    DiaryDay day(int d, Mood mood, {String note = ''}) => DiaryDay(
      date: DateTime.utc(2026, 12, d),
      minute: 1085,
      mood: mood,
      note: note,
      weather: weatherAt(forecast(hours), noon),
    );
    DiaryStore storeIn(Directory folder) => DiaryStore(() async => folder);
    Directory temp() {
      final folder = Directory.systemTemp.createTempSync('cala_diary');
      addTearDown(() => folder.deleteSync(recursive: true));
      return folder;
    }

    test('guarda el tiempo del momento, sin decir el lugar', () {
      final json = day(24, Mood.good, note: 'Paseo').toJson();
      expect((json['weather'] as Map)['sky'], dry.name);
      expect(
        '$json',
        isNot(contains(RegExp('Valencia|lat|lon|sunrise|timezone'))),
      );
      expect(
        DiaryDay.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>)
            .toJson(),
        json,
      );
    });
    test('sin previsión para ese momento, no inventa el tiempo', () {
      expect(
        weatherAt(forecast(hours), noon.add(const Duration(days: 30))),
        isNull,
      );
    });
    test('un día se cambia, no se repite, y nada se rellena', () async {
      final store = storeIn(temp());
      await store.put(day(24, Mood.low));
      await store.put(day(20, Mood.great));
      await store.put(day(24, Mood.good, note: 'Mejor'));
      final days = await store.read();
      expect(days.map((d) => d.date.day), [20, 24]);
      expect(days.last.mood, Mood.good);
      expect(days.last.note, 'Mejor');
      await store.clear();
      expect(await store.read(), isEmpty);
    });
    test('quita los paisajes automáticos y conserva los apuntes', () async {
      final folder = temp(), store = storeIn(folder);
      File('${folder.path}/diary.json').writeAsStringSync('[]');
      await store.put(day(24, Mood.good));
      await store.prepare();
      expect(File('${folder.path}/diary.json').existsSync(), isFalse);
      expect(await store.read(), hasLength(1));
    });
    test('los colores de una versión anterior se ponen al día', () async {
      final folder = temp(), store = storeIn(folder);
      final file = File('${folder.path}/journal.json');
      await store.put(day(24, Mood.bad, note: 'Se queda'));
      final now = file.readAsStringSync();
      file.writeAsStringSync(
        now.replaceAll('"ink":${Mood.bad.ink}', '"ink":4294967295'),
      );
      await store.prepare();
      expect(file.readAsStringSync(), now);
    });
    test('un archivo dañado se aparta, no se pisa', () async {
      final folder = temp(), store = storeIn(folder);
      File('${folder.path}/journal.json').writeAsStringSync('{"days":[');
      expect(await store.read(), isEmpty);
      expect(File('${folder.path}/journal.json.bad').existsSync(), isTrue);
      await store.put(day(24, Mood.good));
      expect(await store.read(), hasLength(1));
    });
    test('el widget encuentra lo que necesita dibujar', () async {
      final folder = temp();
      await storeIn(folder).put(day(24, Mood.bad));
      final json = jsonDecode(
        File('${folder.path}/journal.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((json['moods'] as List).map((m) => (m as Map)['name']), [
        for (final m in Mood.values) m.name,
      ]);
      final entry = (json['days'] as List).single as Map;
      expect(entry['date'], '2026-12-24');
      expect(json['icons'], contains((entry['weather'] as Map)['icon']));
    });
  });
}
