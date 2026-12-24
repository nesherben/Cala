import 'dart:io';

import 'package:cala/core/strings.dart';
import 'package:cala/core/units.dart';
import 'package:cala/core/weather_failure.dart';
import 'package:cala/data/background_refresh.dart';
import 'package:cala/data/diary_store.dart';
import 'package:cala/data/festive_store.dart';
import 'package:cala/data/place_store.dart';
import 'package:cala/data/rain_alerts.dart';
import 'package:cala/data/units_store.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/diary.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/rain_alert.dart';
import 'package:cala/domain/sky_kind.dart';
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
        sky: SkyKind.partly,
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
  @override
  Future<void> publish(Forecast f, Units u, {bool festive = true}) async =>
      done.add(festive);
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
    setUp(() {
      alerts = _Alerts();
      publisher = _Publisher();
    });
    Future<void> run({DateTime? now, WeatherFailure? failure}) =>
        BackgroundRefresh(
          places: _Places(),
          units: _Units(),
          festive: _Festive(),
          repository: _Repository((
            forecast: forecast([hour(0, dry), hour(1, wet)]),
            failure: failure,
            downloaded: failure == null,
          )),
          publisher: publisher,
          alerts: alerts,
          clock: () => now ?? noon.add(const Duration(minutes: 5)),
          usualUnits: const Units(),
        ).run();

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
    test('apunta hoy y los días pasados, sin decir el lugar', () {
      final seen = diaryFrom(forecast(hours), noon);
      expect(seen.today?.date, DateTime.utc(2026, 12, 24));
      expect(seen.today?.sky, dry);
      expect(seen.past.map((d) => d.date.day), [22, 23]);
      final json = seen.today!.toJson();
      expect(
        json.keys,
        isNot(contains(anyOf('lat', 'lon', 'place', 'sunrise'))),
      );
      expect('$json', isNot(contains('Valencia')));
      final again = DiaryDay.fromJson(json);
      expect(again.toJson(), json);
    });
    test('en el archivo: lo visto manda sobre lo rellenado', () async {
      final folder = Directory.systemTemp.createTempSync('cala_diary');
      addTearDown(() => folder.deleteSync(recursive: true));
      final store = DiaryStore(() async => folder);
      final seen = diaryFrom(forecast(hours), noon);
      await store.add(seen);
      // Al día siguiente, el 24 ya es pasado y no se pisa.
      await store.add((
        today: null,
        past: [
          DiaryDay.fromJson({...seen.today!.toJson(), 'sky': 'storm'}),
        ],
      ));
      final days = await store.read();
      expect(days.map((d) => d.date.day), [22, 23, 24]);
      expect(days.last.sky, dry);
      await store.clear();
      expect(await store.read(), isEmpty);
      File('${folder.path}/diary.json').writeAsStringSync('[{"y":1},');
      expect(await store.read(), isEmpty);
    });
  });
}
