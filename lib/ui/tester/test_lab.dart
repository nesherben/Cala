import 'dart:math' as math;

import 'package:flutter/services.dart' show appFlavor;

import '../../core/units.dart';
import '../../core/weather_failure.dart';
import '../../data/app_link.dart';
import '../../data/diary_store.dart';
import '../../data/festive_store.dart';
import '../../data/geocoding_api.dart';
import '../../data/landscape_store.dart';
import '../../data/lcd_store.dart';
import '../../data/location_service.dart';
import '../../data/notice_picture.dart';
import '../../data/place_store.dart';
import '../../data/share_store.dart';
import '../../data/sound_store.dart';
import '../../data/towns_store.dart';
import '../../data/units_store.dart';
import '../../data/updater.dart';
import '../../data/weather_alerts.dart';
import '../../data/weather_notice.dart';
import '../../data/weather_repository.dart';
import '../../data/widget_cities.dart';
import '../../data/widget_publisher.dart';
import '../../domain/air.dart';
import '../../domain/alert_plan.dart';
import '../../domain/city_time.dart';
import '../../domain/diary.dart';
import '../../domain/feast.dart';
import '../../domain/forecast.dart';
import '../../domain/landscape.dart';
import '../../domain/place.dart';
import '../../domain/sky_kind.dart';
import '../../domain/weather_news.dart';

/// `@TEST` en el buscador abre el modo tester. La versión de Play nunca lo lleva; en las
/// demás se quita al compilar, con `--dart-define=TESTER=false`.
const testerMode =
    appFlavor != 'play' && bool.fromEnvironment('TESTER', defaultValue: true);

bool isTesterCode(String text) =>
    testerMode && text.trim().toUpperCase() == '@TEST';

enum TestSun {
  normal('Normal'),
  always('Sol de medianoche'),
  never('Noche polar');

  const TestSun(this.label);
  final String label;
}

enum TestAnswer {
  ok('Bien'),
  slow('Lenta'),
  offline('Sin conexión', WeatherFailure.offline),
  timeout('Tarda demasiado', WeatherFailure.timeout),
  limited('Saturado', WeatherFailure.limited),
  service('Caído', WeatherFailure.service);

  const TestAnswer(this.label, [this.failure]);
  final String label;
  final WeatherFailure? failure;
}

enum TestLocation {
  ok('La encuentra'),
  denied('Sin permiso', LocationFailure.denied),
  forever('Denegado siempre', LocationFailure.deniedForever),
  off('Apagada', LocationFailure.turnedOff),
  lost('No la encuentra', LocationFailure.notFound);

  const TestLocation(this.label, [this.failure]);
  final String label;
  final LocationFailure? failure;
}

/// El tiempo inventado del modo tester y cómo contestan los servicios.
class TestLab {
  /// Con `null`, un cielo distinto cada tres horas.
  SkyKind? sky = SkyKind.partly;
  double temperature = 18, cloud = 45, wind = 12;

  /// Lluvia por hora, si el cielo la da, y humedad.
  double rain = 1.4, humidity = 65;

  /// Índice europeo del aire y nivel de polen, de 0 a 3.
  double aqi = 30;
  int pollen = 0;

  /// De dónde viene el viento, en grados, y altura de las olas en metros.
  double windFrom = 315, wave = .6;

  /// Fiesta o estación puesta a mano; con `null`, la del día en España.
  Feast? feast;

  /// Paisaje puesto a mano; con `null`, el de los ajustes.
  LandKind? land;
  bool coast = false;
  int people = 1, height = 1;
  LandStyle style = LandStyle.south;
  Season season = Season.summer;
  Town? town;

  Landscape? get landscape => switch (land) {
    null => null,
    final kind => Landscape(
      kind,
      coast: kind == LandKind.cove || coast && kind == LandKind.city,
      size: kind == LandKind.city ? people.clamp(3, 4) : people.clamp(0, 2),
      height: height,
      style: style,
      season: season,
      town: kind == LandKind.city ? town : null,
    ),
  };

  /// Días que se adelanta el reloj: cada noche tiene su fase de la luna.
  int days = 0;
  TestSun sun = TestSun.normal;
  TestAnswer answer = TestAnswer.ok;
  TestLocation location = TestLocation.ok;

  /// Si un fallo encuentra una previsión anterior guardada.
  bool saved = true;

  static final place = Place(
    name: 'TEST',
    lat: 40.42,
    lon: -3.7,
    timezone: 'Europe/Madrid',
  );

  DateTime now() => DateTime.now().toUtc().add(Duration(days: days));

  void setSky(SkyKind? value) {
    sky = value;
    if (value != null) cloud = value.usualCloud;
  }

  Forecast forecast(Place place, DateTime now, {Duration age = Duration.zero}) {
    final city = CityTime(place.timezone);
    final today = city.dateOf(now);
    final hours = <HourPoint>[], summaries = <DaySummary>[];
    for (var d = -Forecast.pastDays; d < 7; d++) {
      final date = today.add(Duration(days: d));
      final start = city.startOf(date), end = city.endOf(date);
      final ofDay = [
        for (var i = 0; start.add(Duration(hours: i)).isBefore(end); i++)
          _hour(start.add(Duration(hours: i)), i, d),
      ];
      hours.addAll(ofDay);
      final normal = sun == TestSun.normal;
      summaries.add(
        DaySummary.fromHours(
          date,
          ofDay,
          sunrise: normal ? start.add(const Duration(minutes: 450)) : null,
          sunset: normal ? start.add(const Duration(hours: 19)) : null,
          alwaysUp: sun == TestSun.always,
        ),
      );
    }
    return Forecast(
      place: place,
      source: WeatherSource.openMeteo,
      fetchedAt: now.subtract(age),
      expiresAt: now,
      hours: hours,
      days: summaries,
    );
  }

  HourPoint _hour(DateTime time, int hour, int day) {
    final kind = sky ?? SkyKind.values[(hour ~/ 3 + day) % 7];
    final temp = temperature + 4 * math.sin((hour - 9) / 12 * math.pi);
    return HourPoint(
      timeUtc: time,
      temp: temp,
      feelsLike: temp - wind / 10,
      humidity: humidity,
      cloud: sky == null ? kind.usualCloud : cloud,
      windKmh: wind,
      sky: kind,
      rainProbability: kind.isWet ? 80 : 0,
      rainMm: kind.isWet ? rain : 0,
      gustKmh: wind * 1.5,
      uv: math.max(0, 8 * math.sin((hour - 7) / 12 * math.pi)),
      aqi: aqi,
      pollen: pollen,
      pollenKind: pollen == 0
          ? null
          : Pollen.values[day % Pollen.values.length],
      windFrom: windFrom,
      visibility: kind == SkyKind.fog ? 400 : 24000,
      pressure: kind.isWet ? 1002 : 1021,
      snowDepth: kind == SkyKind.snow ? .12 : 0,
      groundTemp: temp - (hour < 8 || hour > 19 ? 4 : -3),
      wave: wave,
      seaTemp: 17,
    );
  }
}

/// Los servicios de la aplicación, sin red y sin guardar nada en el móvil.
class TestRepository implements WeatherRepository {
  TestRepository(this._lab);

  final TestLab _lab;

  @override
  Future<Forecast?> saved(Place place) async => null;
  @override
  Future<void> keepOnly(List<Place> places) async {}

  @override
  Future<WeatherLoad> load(Place place) async {
    if (_lab.answer != TestAnswer.ok && _lab.answer != TestAnswer.offline) {
      await Future<void>.delayed(
        Duration(seconds: _lab.answer == TestAnswer.slow ? 4 : 1),
      );
    }
    final failure = _lab.answer.failure;
    if (failure != null && !_lab.saved) throw failure;
    return (
      forecast: _lab.forecast(
        place,
        _lab.now(),
        age: Duration(hours: failure == null ? 0 : 5),
      ),
      failure: failure,
      downloaded: failure == null,
    );
  }
}

class TestGeocoding implements GeocodingApi {
  TestGeocoding(this._lab);

  final TestLab _lab;

  @override
  Future<Site?> siteOf(Place place) async => null;
  @override
  Future<List<CityMatch>> search(String name) async {
    if (_lab.answer == TestAnswer.slow) {
      await Future<void>.delayed(const Duration(seconds: 4));
    }
    if (_lab.answer.failure case final failure?) throw failure;
    return [
      for (final (i, region) in const ['Norte', 'Centro', 'Sur'].indexed)
        (
          place: Place(
            name: name,
            lat: 40.0 + i,
            lon: -3.7,
            timezone: 'Europe/Madrid',
            region: region,
          ),
          label: '$name, $region',
        ),
    ];
  }
}

class TestLocationService implements LocationService {
  TestLocationService(this._lab);

  final TestLab _lab;

  @override
  bool precise = false;
  @override
  Future<Place> locate() async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (_lab.location.failure case final failure?) throw failure;
    return Place(
      name: Place.hereName,
      lat: 39.68,
      lon: -.28,
      timezone: 'Europe/Madrid',
      isHere: true,
    );
  }

  bool _follows = false;
  @override
  Future<bool> follows() async => _follows;
  @override
  Future<bool> setFollows(bool on) async => _follows = on;
  @override
  Future<Place?> current({bool closed = false}) async => null;
  @override
  Future<String?> nameOf(Place place) async => 'Pueblo TEST';
  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
}

class TestPlaceStore implements PlaceStore {
  TestPlaceStore({required this.empty});

  final bool empty;

  @override
  Future<SavedPlaces?> read() async =>
      empty ? null : (all: [TestLab.place], active: 0);
  @override
  Future<void> write(SavedPlaces places) async {}
}

class TestUnitsStore implements UnitsStore {
  TestUnitsStore(this._units);

  final Units _units;

  @override
  Future<Units?> read() async => _units;
  @override
  Future<void> write(Units units) async {}
}

class TestShareStore implements ShareStore {
  @override
  Future<bool> read() async => false;
  @override
  Future<void> write(bool on) async {}
}

class TestLandscapeStore implements LandscapeStore {
  @override
  Future<LandscapeChoice> read() async => LandscapeChoice.auto;
  @override
  Future<void> write(LandscapeChoice choice) async {}
}

class TestLcdStore implements LcdStore {
  @override
  Future<bool> read() async => false;
  @override
  Future<void> write(bool on) async {}
}

class TestTownsStore implements TownsStore {
  @override
  Future<bool> read() async => true;
  @override
  Future<void> write(bool on) async {}
}

class TestFestiveStore implements FestiveStore {
  @override
  Future<bool> read() async => true;
  @override
  Future<void> write(bool on) async {}
}

/// Mes y medio inventado, para ver el diario lleno. Hoy está sin marcar.
class TestDiaryStore implements DiaryStore {
  TestDiaryStore(this._lab) {
    final today = dayOf(_lab.now());
    _days = [
      for (var i = 45; i > 0; i--)
        // Algún día se olvida, como en la vida.
        if (i % 11 != 4)
          DiaryDay(
            date: today.subtract(Duration(days: i)),
            minute: 600 + i * 37 % 700,
            mood: const [
              Mood.good,
              Mood.great,
              Mood.okay,
              Mood.good,
              Mood.low,
              Mood.great,
              Mood.okay,
              Mood.bad,
            ][(i * i + i ~/ 3) % 8],
            weather: DiaryWeather(
              hour: const [9.0, 18.75, 13.0, 22.0, 7.75][i * 3 % 5],
              sky: SkyKind.values[(i * i + i ~/ 3) % 7],
              cloud: SkyKind.values[(i * i + i ~/ 3) % 7].usualCloud,
              windKmh: 12,
              temp: 10 + i % 7,
              moon: i / 29.5 % 1,
            ),
          ),
    ];
  }

  final TestLab _lab;
  late List<DiaryDay> _days;

  @override
  Future<void> prepare() async {}
  @override
  Future<List<DiaryDay>> read() async => _days;
  @override
  Future<void> put(DiaryDay day) async => _days = [
    for (final d in _days)
      if (d.date != day.date) d,
    day,
  ];
  @override
  Future<List<DiaryDay>> add(List<DiaryDay> others) async =>
      _days = joinDays(_days, others);

  @override
  Future<void> clear() async => _days = [];
}

class TestAppLink implements AppLink {
  @override
  Future<AppScreen?> take() async => null;
}

class TestWeatherNotice implements WeatherNotice {
  bool _on = false;

  @override
  Future<bool> isOn() async => _on;
  @override
  Future<bool> set(bool on) async => _on = on;
}

class TestWeatherAlerts implements WeatherAlerts {
  AlertPlan plan_ = usualPlan;
  @override
  Future<AlertPlan> plan() async => plan_;
  @override
  Future<void> setPlan(AlertPlan plan) async => plan_ = plan;
  @override
  Future<String?> lastDaily() async => null;
  @override
  Future<void> showDaily(
    String title,
    String text, {
    required String id,
    required DateTime until,
    required String channel,
    NoticePicture? picture,
  }) async {}
  bool _on = false;

  @override
  Future<bool> isOn() async => _on;
  @override
  Future<bool> set(bool on) async => _on = on;
  @override
  Future<DateTime?> lastRain() async => null;
  @override
  Future<LastNews?> last() async => null;
  @override
  Future<void> showRain(
    String title,
    String text,
    DateTime start, {
    required String channel,
    NoticePicture? picture,
  }) async {}
  @override
  Future<void> show(
    String title,
    String text, {
    required NewsKind kind,
    required DateTime now,
    required DateTime until,
    required String channel,
    NoticePicture? picture,
  }) async {}
}

class TestSoundStore implements SoundStore {
  TestSoundStore(this._on);

  final bool _on;

  @override
  Future<bool> read() async => _on;
  @override
  Future<void> write(bool on) async {}
}

/// Una versión nueva que tarda unos segundos en bajar y no instala nada.
class TestUpdater implements Updater {
  int _asked = -1;

  @override
  Future<String> installed() async => '1.0.0';
  @override
  Future<Release?> latest() async => (version: '9.9.9', url: '', sha256: '');
  @override
  Future<void> start(Release r) async => _asked = 0;
  @override
  Future<Download?> status() async => _asked < 0
      ? null
      : (
          version: '9.9.9',
          state: switch (++_asked) {
            > 8 => 'ready',
            4 || 5 => 'waiting',
            _ => 'downloading',
          },
          progress: _asked / 8,
        );
  @override
  Future<void> clear() async => _asked = -1;
  @override
  Future<void> install() async {}
}

class TestPublisher implements WidgetPublisher {
  @override
  Future<void> preview(
    Forecast forecast,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
    required String city,
  }) async {}
  @override
  Future<void> publish(
    Forecast forecast,
    Units units, {
    bool festive = true,
    LandscapeChoice landscape = LandscapeChoice.auto,
    String? city,
  }) async {}
}

class TestWidgetCities implements WidgetCities {
  @override
  Future<void> preview(
    List<Place> places,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
  }) async {}
  @override
  Future<bool> isPinned(Place place) async => false;
  @override
  Future<void> save(List<Place> places) async {}
  @override
  Future<String?> touched() async => null;
  @override
  Future<void> update(
    List<Place> places,
    Forecast current,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
  }) async {}
}
