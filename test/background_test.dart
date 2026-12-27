import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cala/core/strings.dart';
import 'package:cala/core/units.dart';
import 'package:cala/core/weather_failure.dart';
import 'package:cala/data/background_refresh.dart';
import 'package:cala/data/diary_store.dart';
import 'package:cala/data/festive_store.dart';
import 'package:cala/data/landscape_store.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/data/notice_picture.dart';
import 'package:cala/data/place_store.dart';
import 'package:cala/data/rain_alerts.dart';
import 'package:cala/data/units_store.dart';
import 'package:cala/data/weather_alerts.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/data/widget_cities.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/diary.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/rain_alert.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sky_sign.dart';
import 'package:cala/domain/weather_news.dart';
import 'package:flutter_test/flutter_test.dart';

/// Las 12 del mediodía en la hora del móvil, sea cual sea.
final noon = DateTime(2026, 12, 24, 12).toUtc();
final valencia = Place(
  name: 'Valencia',
  lat: 39.47,
  lon: -.38,
  timezone: 'Europe/Madrid',
);

HourPoint hour(
  int i,
  SkyKind sky, {
  double chance = 80,
  double mm = 1,
  double temp = 12,
  double gust = 20,
}) => HourPoint(
  timeUtc: noon.add(Duration(hours: i)),
  temp: temp,
  gustKmh: gust,
  feelsLike: 11,
  humidity: 60,
  cloud: 50,
  windKmh: 10,
  sky: sky,
  rainProbability: chance,
  rainMm: sky.isWet ? mm : 0,
);

Forecast forecast(
  List<HourPoint> hours, {
  Place? place,
  double tomorrow = 15,
  SkySign next = SkySign.partly,
  SkySign today = SkySign.partly,
}) => Forecast(
  place: place ?? valencia,
  source: WeatherSource.openMeteo,
  fetchedAt: noon,
  expiresAt: noon.add(const Duration(minutes: 30)),
  hours: hours,
  days: [
    for (var d = -2; d <= 1; d++)
      DaySummary(
        date: DateTime.utc(2026, 12, 24 + d),
        sign: d == 1 ? next : today,
        min: 5,
        max: d == 1 ? tomorrow : 15,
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
  final pictures = <NoticePicture?>[];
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
    NoticePicture? picture,
  }) async {
    pictures.add(picture);
    shown.add('$title. $text');
    before = start;
  }
}

class _News implements WeatherAlerts {
  bool on = false;
  LastNews? before;
  final shown = <String>[];
  final pictures = <NoticePicture?>[];
  @override
  Future<bool> isOn() async => on;
  @override
  Future<bool> set(bool on) async => on;
  @override
  Future<LastNews?> last() async => before;
  @override
  Future<void> show(
    String title,
    String text, {
    required NewsKind kind,
    required DateTime now,
    required DateTime until,
    required String channel,
    NoticePicture? picture,
  }) async {
    pictures.add(picture);
    shown.add('$title. $text');
    before = (kind: kind, at: now);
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

  group('cambios del tiempo', () {
    /// Un día entero de antes y otro por delante; [change] cambia alguna hora.
    List<HourPoint> hours([Map<int, HourPoint> change = const {}]) => [
      for (var i = -24; i <= 24; i++) change[i] ?? hour(i, dry),
    ];
    final now = noon.add(const Duration(minutes: 5));
    NewsKind? kind(Map<int, HourPoint> change) =>
        weatherNews(forecast(hours(change)), now)?.kind;

    test('un día normal no da para un aviso', () => expect(kind({}), isNull));
    test('tormenta, nieve y viento, si aún no han llegado', () {
      expect(kind({9: hour(9, SkyKind.storm)}), NewsKind.storm);
      expect(kind({9: hour(9, SkyKind.snow)}), NewsKind.snow);
      expect(kind({9: hour(9, dry, gust: 72)}), NewsKind.gale);
      expect(kind({9: hour(9, dry, gust: 50)}), isNull);
      expect(kind({9: hour(9, SkyKind.storm, chance: 20)}), isNull);
      expect(
        kind({0: hour(0, dry, gust: 70), 1: hour(1, dry, gust: 72)}),
        isNull,
      );
    });
    test('calor y helada, solo el primer día', () {
      expect(kind({5: hour(5, dry, temp: 37)}), NewsKind.heat);
      expect(kind({18: hour(18, dry, temp: -2)}), NewsKind.frost);
      expect(
        kind({-20: hour(-20, dry, temp: 36), 5: hour(5, dry, temp: 37)}),
        isNull,
      );
      // Sin el día de antes no se sabe si es nuevo.
      final short = [hour(0, dry), hour(5, dry, temp: 37)];
      expect(weatherNews(forecast(short), now), isNull);
    });
    test('manda lo más importante', () {
      expect(
        kind({2: hour(2, dry, gust: 80), 9: hour(9, SkyKind.storm)}),
        NewsKind.storm,
      );
    });
    test('de mañana se habla por la tarde', () {
      // Las 18 en Valencia, a la hora que sea en el móvil.
      final late = DateTime.utc(2026, 12, 24, 17, 5);
      final all = [for (var i = -40; i <= 40; i++) hour(i, dry)];
      NewsKind? at(DateTime t, double max, [SkySign? next, SkySign? today]) =>
          weatherNews(
            forecast(
              all,
              tomorrow: max,
              next: next ?? SkySign.partly,
              today: today ?? SkySign.partly,
            ),
            t,
          )?.kind;
      expect(at(late, 8), NewsKind.colder);
      expect(at(late, 22), NewsKind.warmer);
      expect(at(late, 12), isNull);
      expect(at(late, 15, SkySign.clear, SkySign.rain), NewsKind.sun);
      expect(at(late, 15, SkySign.clear), isNull);
      expect(at(DateTime.utc(2026, 12, 24, 10, 5), 8), isNull);
    });
    test('uno al día, salvo que venga algo más importante', () {
      final last = (kind: NewsKind.gale, at: now);
      bool worth(NewsKind k, int h) =>
          isNewsworthy(k, now.add(Duration(hours: h)), last);
      expect(worth(NewsKind.sun, 3), isFalse);
      expect(worth(NewsKind.gale, 3), isFalse);
      expect(worth(NewsKind.storm, 3), isTrue);
      expect(worth(NewsKind.sun, 20), isTrue);
    });
  });

  group('con la app cerrada', () {
    late _Alerts alerts;
    late _News news;
    late _Publisher publisher;
    late Directory folder;
    setUp(() {
      folder = Directory.systemTemp.createTempSync('cala_cities');
      addTearDown(() => folder.deleteSync(recursive: true));
      alerts = _Alerts();
      news = _News();
      publisher = _Publisher();
    });
    Future<void> run({
      DateTime? now,
      WeatherFailure? failure,
      List<HourPoint>? hours,
      Units units = const Units(),
    }) {
      final repository = _Repository((
        forecast: forecast(hours ?? [hour(0, dry), hour(1, wet)]),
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
        news: news,
        clock: () => now ?? noon.add(const Duration(minutes: 5)),
        usualUnits: units,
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
      expect(alerts.pictures.single, isNotNull);
    });
    test('apagados, solo el widget', () async {
      alerts.on = false;
      await run();
      expect(publisher.done, hasLength(1));
      expect(alerts.shown, isEmpty);
    });
    test('avisa de un cambio, en las unidades elegidas', () async {
      news.on = true;
      final windy = [
        for (var i = -24; i <= 24; i++) hour(i, dry, gust: i == 9 ? 72 : 20),
      ];
      await run(hours: windy);
      await run(hours: windy);
      expect(news.shown, hasLength(1));
      expect(
        news.shown.single,
        matches(
          r'^Viene viento fuerte en Valencia\. (Hoy|Mañana), hacia las? \d+: '
          r'rachas de 72 km/h\.$',
        ),
      );
      news.before = null;
      await run(hours: windy, units: Units.of('US'));
      expect(news.shown.last, endsWith('rachas de 45 mph.'));
      // Con la escena de lo que viene, el doble de ancha que alta, y Cala en un cuadrado.
      final picture = news.pictures.last!;
      (int, int) size(Uint8List png) {
        final d = ByteData.sublistView(png);
        return (d.getUint32(16), d.getUint32(20));
      }

      expect(size(picture.scene), (220, 110));
      expect(size(picture.cat), (128, 128));
      expect(alerts.shown, isEmpty);
    });
    test('si avisa de la lluvia, no avisa además de lo demás', () async {
      news.on = true;
      await run(hours: [hour(0, dry), hour(1, SkyKind.storm)]);
      expect(alerts.shown, hasLength(1));
      expect(news.shown, isEmpty);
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
