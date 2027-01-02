import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cala/app.dart';
import 'package:cala/core/strings.dart';
import 'package:cala/core/units.dart';
import 'package:cala/core/weather_failure.dart';
import 'package:cala/data/app_link.dart';
import 'package:cala/data/backup_store.dart';
import 'package:cala/data/battery.dart';
import 'package:cala/data/diary_file.dart';
import 'package:cala/data/diary_store.dart';
import 'package:cala/data/drive_backup.dart';
import 'package:cala/data/festive_store.dart';
import 'package:cala/data/geocoding_api.dart';
import 'package:cala/data/image_sharer.dart';
import 'package:cala/data/landscape_store.dart';
import 'package:cala/data/lcd_store.dart';
import 'package:cala/data/location_service.dart';
import 'package:cala/data/met_norway_api.dart';
import 'package:cala/data/notice_picture.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/place_store.dart';
import 'package:cala/data/share_store.dart';
import 'package:cala/data/sound_player.dart';
import 'package:cala/data/sound_store.dart';
import 'package:cala/data/towns_store.dart';
import 'package:cala/data/units_store.dart';
import 'package:cala/data/updater.dart';
import 'package:cala/data/wallpaper.dart';
import 'package:cala/data/wallpaper_look.dart';
import 'package:cala/data/weather_alerts.dart';
import 'package:cala/data/weather_cache.dart';
import 'package:cala/data/weather_notice.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/data/widget_cities.dart';
import 'package:cala/data/widget_pinner.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/air.dart';
import 'package:cala/domain/alert_plan.dart';
import 'package:cala/domain/backup.dart';
import 'package:cala/domain/diary.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sea.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sound_mix.dart';
import 'package:cala/domain/wallpaper_spot.dart';
import 'package:cala/domain/weather_news.dart';
import 'package:cala/scene/bitmaps.dart';
import 'package:cala/scene/lcd.dart';
import 'package:cala/scene/pixel_scene.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/ui/diary/diary_card.dart';
import 'package:cala/ui/home/home_controller.dart';
import 'package:cala/ui/home/hour_bars.dart';
import 'package:cala/ui/home/refresh_strip.dart';
import 'package:cala/ui/providers.dart';
import 'package:cala/ui/sound/sound_button.dart';
import 'package:cala/ui/tester/test_lab.dart';
import 'package:cala/ui/tester/tester_screen.dart';
import 'package:cala/ui/update/cat_progress.dart';
import 'package:cala/ui/widgets/scene_theme.dart';
import 'package:cala/ui/widgets/sky_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final madrid = Place(
  name: 'Madrid',
  lat: 40.42,
  lon: -3.7,
  timezone: 'Europe/Madrid',
);
final start = DateTime.utc(2026, 12, 23, 17, 30);

class FakeStore implements PlaceStore {
  FakeStore(Place? place)
    : saved = place == null ? null : (all: [place], active: 0);
  SavedPlaces? saved;
  Place? get place => saved?.all[saved!.active];
  List<String> get names => [for (final p in saved!.all) p.name];
  @override
  Future<SavedPlaces?> read() async => saved;
  @override
  Future<void> write(SavedPlaces p) async => saved = p;
}

/// Una ciudad cualquiera; todas reciben el tiempo de Madrid.
Place city(String name, double lat, {String? region}) => Place(
  name: name,
  lat: lat,
  lon: 1,
  timezone: 'Europe/Madrid',
  region: region,
);

class FakeCache implements WeatherCache {
  FakeCache(Forecast? forecast) {
    if (forecast != null) write(forecast);
  }
  final saved = <(double, double), Forecast>{};
  @override
  Future<Forecast?> read(Place p) async => saved[(p.lat, p.lon)];
  @override
  Future<void> write(Forecast f) async => saved[(f.place.lat, f.place.lon)] = f;
  @override
  Future<void> keepOnly(List<Place> places) async => saved.removeWhere(
    (spot, _) => !places.any((p) => (p.lat, p.lon) == spot),
  );
  @override
  Future<DateTime?> readPause() async => null;
  @override
  Future<void> writePause(DateTime until) async {}
}

class FakeLocation implements LocationService {
  LocationFailure? failure;
  int asked = 0;
  double here = 41;
  bool openedApp = false, openedLocation = false;

  /// Dónde está ahora el móvil, si se ha movido.
  double? moved;
  int looked = 0;
  bool following = false, allowed = true;
  int followAsked = 0;
  @override
  Future<bool> follows() async => following;
  @override
  Future<bool> setFollows(bool on) async {
    if (on) followAsked++;
    return following = on && allowed;
  }

  @override
  bool precise = false;
  @override
  Future<Place?> current({bool closed = false}) async {
    looked++;
    return moved == null
        ? null
        : Place(
            name: Place.hereName,
            lat: moved!,
            lon: 2,
            timezone: 'Europe/Madrid',
            isHere: true,
          );
  }

  /// Lo que contesta el servicio de mapas.
  String? town;
  @override
  Future<String?> nameOf(Place place) async => town;
  @override
  Future<Place> locate() async {
    asked++;
    if (failure case final f?) throw f;
    return Place(
      name: Place.hereName,
      lat: here,
      lon: 2,
      timezone: 'Europe/Madrid',
      isHere: true,
    );
  }

  @override
  Future<void> openAppSettings() async => openedApp = true;
  @override
  Future<void> openLocationSettings() async => openedLocation = true;
}

class FakePublisher implements WidgetPublisher {
  @override
  Future<void> preview(
    Forecast forecast,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
    required String city,
  }) async {}

  /// Lo que tarda en dibujar, si se quiere ver la espera.
  Completer<void>? wait;
  final published = <Forecast>[];
  final units = <Units>[];
  final festive = <bool>[];
  final landscapes = <LandscapeChoice>[];
  @override
  Future<void> publish(
    Forecast f,
    Units u, {
    bool festive = true,
    LandscapeChoice landscape = LandscapeChoice.auto,
    String? city,
  }) async {
    landscapes.add(landscape);
    this.festive.add(festive);
    published.add(f);
    units.add(u);
    await wait?.future;
  }
}

class FakeWidgetCities extends TestWidgetCities {
  String? touch;
  List<Place>? saved;
  int previews = 0;
  @override
  Future<void> preview(
    List<Place> places,
    Units units, {
    required bool festive,
    required LandscapeChoice landscape,
  }) async => previews++;
  @override
  Future<void> save(List<Place> places) async => saved = places;
  @override
  Future<String?> touched() async {
    final id = touch;
    touch = null;
    return id;
  }
}

class FakeUpdater implements Updater {
  final done = <String>[];
  Release? release = (version: '2.0.0', url: 'u', sha256: 's');
  Download? going;
  bool broken = false;
  @override
  Future<String> installed() async => '1.4.0';
  @override
  Future<Release?> latest() async {
    done.add('latest');
    if (broken) throw const SocketException('sin red');
    return release;
  }

  @override
  Future<void> start(Release r) async {
    done.add('start');
    going = (version: r.version, state: 'downloading', progress: .42);
  }

  @override
  Future<Download?> status() async => going;
  @override
  Future<void> clear() async => going = null;
  @override
  Future<void> install() async => done.add('install');
}

class FakePinner implements WidgetPinner {
  bool can = true, works = true;
  final added = <HomeWidget>[];
  List<PlacedWidget> there = const [];
  final choosing = <int>[];
  @override
  Future<List<PlacedWidget>> placed() async => there;
  @override
  Future<void> chooseCity(int id) async => choosing.add(id);
  @override
  Future<bool> canAdd() async => can;
  @override
  Future<bool> add(HomeWidget widget) async {
    added.add(widget);
    return works;
  }
}

class FakeWallpaper implements Wallpaper {
  WallpaperInfo? can;
  bool prepared = false, works = true;
  int previews = 0;
  Uint8List? png;
  WallpaperSpot? spot;
  @override
  Future<WallpaperInfo?> info() async => can;
  @override
  Future<void> prepare() async => prepared = true;
  @override
  Future<LiveResult> openLive() async {
    previews++;
    return works ? LiveResult.asked : LiveResult.failed;
  }

  @override
  Future<bool> set(Uint8List png, WallpaperSpot spot) async {
    this.png = png;
    this.spot = spot;
    return works;
  }
}

class FakeLook implements WallpaperLookStore {
  WallpaperLook look = WallpaperLookStore.none;
  Uint8List? png;
  @override
  Future<WallpaperLook> read() async => look;
  @override
  Future<void> write(WallpaperLook look, [Uint8List? png]) async {
    this.look = look;
    this.png = png;
  }
}

class FakeUnits implements UnitsStore {
  Units? saved;
  @override
  Future<Units?> read() async => saved;
  @override
  Future<void> write(Units units) async => saved = units;
}

class FakeSharer implements ImageSharer {
  final shared = <Uint8List>[];
  bool broken = false;
  @override
  Future<void> share(Uint8List png) async {
    if (broken) throw PlatformException(code: 'share');
    shared.add(png);
  }

  @override
  Future<void> clean() async {}
}

class FakeShareStore implements ShareStore {
  bool on = false;
  @override
  Future<bool> read() async => on;
  @override
  Future<void> write(bool value) async => on = value;
}

class FakeFestiveStore implements FestiveStore {
  bool on = true;
  @override
  Future<bool> read() async => on;
  @override
  Future<void> write(bool value) async => on = value;
}

class FakeLcdStore implements LcdStore {
  bool on = false;
  @override
  Future<bool> read() async => on;
  @override
  Future<void> write(bool value) async => on = value;
}

class FakeTownsStore implements TownsStore {
  bool on = true;
  @override
  Future<bool> read() async => on;
  @override
  Future<void> write(bool value) async => on = value;
}

class FakeLandscapeStore implements LandscapeStore {
  LandscapeChoice choice = LandscapeChoice.auto;
  @override
  Future<LandscapeChoice> read() async => choice;
  @override
  Future<void> write(LandscapeChoice value) async => choice = value;
}

class FakeDiary implements DiaryStore {
  final days = <DateTime, DiaryDay>{};
  bool full = false;
  @override
  Future<void> prepare() async {}
  @override
  Future<List<DiaryDay>> read() async =>
      days.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  @override
  Future<void> put(DiaryDay day) async {
    if (full) throw const FileSystemException('Sin espacio');
    days[day.date] = day;
  }

  @override
  Future<List<DiaryDay>> add(List<DiaryDay> others) async {
    for (final d in others) {
      days.putIfAbsent(d.date, () => d);
    }
    return read();
  }

  @override
  Future<void> clear() async => days.clear();
}

class FakeFile implements DiaryFile {
  List<DiaryDay>? days;
  BackupProblem? problem;
  @override
  Future<bool> save(List<DiaryDay> value) async {
    days = value;
    return true;
  }

  @override
  Future<List<DiaryDay>?> open() async {
    if (problem case final p?) throw BackupException(p);
    return days;
  }
}

class FakeBackups implements BackupStore {
  BackupNote? note;
  @override
  Future<BackupNote?> read() async => note;
  @override
  Future<void> write(BackupNote? n) async => note = n;
}

/// Un Drive de mentira, con la copia que tenga.
class FakeDrive implements DriveBackup {
  List<DiaryDay>? days;
  BackupProblem? problem;
  @override
  Future<BackupCopy?> read({bool ask = false, bool choose = false}) async {
    if (problem case final p?) throw BackupException(p);
    return days == null ? null : (id: 'a', saved: start, days: days!);
  }

  @override
  Future<BackupCopy> write(
    List<DiaryDay> days, {
    String? id,
    bool ask = false,
  }) async => (id: 'a', saved: start, days: this.days = days);

  @override
  Future<void> delete(String id) async => days = null;
}

class FakeLink implements AppLink {
  AppScreen? touched;
  @override
  Future<AppScreen?> take() async {
    final t = touched;
    touched = null;
    return t;
  }
}

class FakeNotice implements WeatherNotice {
  bool on = false, allowed = true;
  @override
  Future<bool> isOn() async => on;
  @override
  Future<bool> set(bool value) async => on = value && allowed;
}

class FakeBattery implements Battery {
  bool on = false;
  int opened = 0;
  @override
  Future<bool> saving() async => on;
  @override
  Future<void> openSaver() async => opened++;
}

class FakeAlerts implements WeatherAlerts {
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
  bool on = false, allowed = true;
  @override
  Future<bool> isOn() async => on;
  @override
  Future<bool> set(bool value) async => on = value && allowed;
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

class FakeSoundStore implements SoundStore {
  bool on = false;
  @override
  Future<bool> read() async => on;
  @override
  Future<void> write(bool value) async => on = value;
}

class FakeSounds implements SoundPlayer {
  Map<SoundLayer, double> mix = const {};
  int volume = 0;
  bool lent = false;
  @override
  void play(Map<SoundLayer, double> next) => mix = next;
  @override
  void showVolume() => volume++;
  @override
  void lend(bool value) => lent = value;
}

class World {
  World({Place? place, Forecast? saved})
    : store = FakeStore(place),
      cache = FakeCache(saved);

  final FakeStore store;
  final FakeCache cache;
  final location = FakeLocation();
  final publisher = FakePublisher();
  final widgetCities = FakeWidgetCities();
  final sharer = FakeSharer();
  final units = FakeUnits();
  final pinner = FakePinner();
  final wallpaper = FakeWallpaper();
  final look = FakeLook();
  final shareStore = FakeShareStore();
  final festiveStore = FakeFestiveStore();
  final lcdStore = FakeLcdStore();
  final townsStore = FakeTownsStore();
  final landscapeStore = FakeLandscapeStore();
  final diary = FakeDiary();
  final file = FakeFile();
  DriveBackup? drive;
  final backups = FakeBackups();
  final link = FakeLink();
  final alerts = FakeAlerts();
  final battery = FakeBattery();
  final notice = FakeNotice();
  final soundStore = FakeSoundStore();
  final sounds = FakeSounds();
  FakeUpdater? updater;
  DateTime now = start;
  WeatherFailure? down;
  int requests = 0;

  /// Cuánto tarda en llegar el tiempo.
  Duration delay = Duration.zero;

  static String _read(String name) =>
      File('test/data/$name.json').readAsStringSync();

  late final _client = MockClient((r) async {
    requests++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (down == WeatherFailure.offline) throw const SocketException('sin red');
    if (down == WeatherFailure.limited) return http.Response('', 429);
    return http.Response(
      _read(
        r.url.path.contains('search')
            ? 'geocoding_toledo'
            : 'open_meteo_madrid',
      ),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  Widget app() => ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(() => now),
      httpProvider.overrideWithValue(_client),
      placeStoreProvider.overrideWithValue(store),
      locationProvider.overrideWithValue(location),
      widgetPinnerProvider.overrideWithValue(pinner),
      wallpaperProvider.overrideWithValue(wallpaper),
      shareStoreProvider.overrideWithValue(shareStore),
      festiveStoreProvider.overrideWithValue(festiveStore),
      lcdStoreProvider.overrideWithValue(lcdStore),
      townsStoreProvider.overrideWithValue(townsStore),
      landscapeStoreProvider.overrideWithValue(landscapeStore),
      diaryStoreProvider.overrideWithValue(diary),
      diaryFileProvider.overrideWithValue(file),
      driveBackupProvider.overrideWithValue(drive),
      backupStoreProvider.overrideWithValue(backups),
      appLinkProvider.overrideWithValue(link),
      weatherNoticeProvider.overrideWithValue(notice),
      weatherAlertsProvider.overrideWithValue(alerts),
      batteryProvider.overrideWithValue(battery),
      widgetPublisherProvider.overrideWithValue(publisher),
      wallpaperLookProvider.overrideWithValue(look),
      widgetCitiesProvider.overrideWithValue(widgetCities),
      imageSharerProvider.overrideWithValue(sharer),
      unitsStoreProvider.overrideWithValue(units),
      soundStoreProvider.overrideWithValue(soundStore),
      soundPlayerProvider.overrideWithValue(sounds),
      updaterProvider.overrideWithValue(updater),
      appVersionProvider.overrideWith((_) async => '1.2.3'),
      repositoryProvider.overrideWithValue(
        WeatherRepository(
          openMeteo: OpenMeteoApi(_client),
          metNorway: MetNorwayApi(_client, contact: ''),
          cache: cache,
          clock: () => now,
        ),
      ),
      geocodingProvider.overrideWithValue(GeocodingApi(_client)),
    ],
    child: const CalaApp(),
  );
}

/// La escena se mueve siempre: `pumpAndSettle` no acabaría nunca.
Future<void> settle(WidgetTester tester, [VoidCallback? onFrame]) async {
  for (var i = 0; i < 12; i++) {
    onFrame?.call();
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> open(
  WidgetTester tester,
  World w, {
  VoidCallback? onFrame,
  double textScale = 1,
  bool still = false,
  Size size = const Size(411, 914),
  List<Locale> locales = const [Locale('es', 'ES')],
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..localesTestValue = locales;
  if (still) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(w.app());
  await settle(tester, onFrame);
}

Forecast saved({Duration age = const Duration(hours: 2)}) => OpenMeteoApi.parse(
  File('test/data/open_meteo_madrid.json').readAsStringSync(),
  madrid,
  start.subtract(age),
);

/// Ningún texto se queda sin sitio dentro de sus líneas.
void expectNoCuts(WidgetTester tester) {
  for (final p in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText),
  )) {
    expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
    // Ninguna palabra se parte entre dos líneas.
    final text = p.text.toPlainText();
    for (final word in RegExp(r'[^\s-]+').allMatches(text)) {
      final boxes = p.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
      );
      // Un símbolo de otro tamaño puede ir algo más bajo; otra línea empieza más abajo.
      expect(
        boxes.every((b) => b.top < boxes.first.bottom - 2),
        isTrue,
        reason: 'partida: ${word[0]} en «$text»',
      );
    }
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await settle(tester);
}

/// Sube al principio de la página, donde está «Volver», y lo toca.
Future<void> goBack(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
  await settle(tester);
  await tapText(tester, 'Volver');
}

void main() {
  setUpAll(() async {
    final font = FontLoader('CalaPixel')
      ..addFont(
        Future.value(
          File('assets/fonts/CalaPixel-Regular.ttf')
              .readAsBytesSync()
              .buffer
              .asByteData(),
        ),
      );
    await font.load();
  });

  testWidgets('con datos: hoy a la hora actual de la ciudad', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    expect(find.text('Madrid'), findsOneWidget);
    expect(find.text('18:30 hoy'), findsOneWidget);
    expect(find.text('Ahora'), findsNothing);
    expect(find.text('08:35'), findsOneWidget);
    expect(find.text('Hoy 23'), findsOneWidget);
    expect(find.text('Mar 29'), findsOneWidget);
    expect(find.textContaining('Datos de Open-Meteo'), findsOneWidget);
    expect(w.publisher.published, hasLength(1));
  });

  testWidgets('barras, días y Ahora', (tester) async {
    await open(tester, World(place: madrid));
    final bars = tester.getRect(find.byType(HourBars));
    await tester.tapAt(
      Offset(bars.left + bars.width * 3.5 / 24, bars.top + 40),
    );
    await settle(tester);
    expect(find.text('03:00 hoy'), findsOneWidget);
    await tapText(tester, 'Vie 25');
    expect(find.text('03:00 viernes'), findsOneWidget);
    // Al tocar el día se han ido por arriba.
    await tester.ensureVisible(find.byType(HourBars));
    await tester.pump();
    final moved = tester.getRect(find.byType(HourBars));
    await tester.dragFrom(
      Offset(moved.left + 60, moved.top + 40),
      Offset(bars.width - 65, 0),
    );
    await settle(tester);
    expect(find.text('23:00 viernes'), findsOneWidget);
    await tapText(tester, 'Ahora');
    expect(find.text('18:30 hoy'), findsOneWidget);
  });

  testWidgets('arrastrar hacia arriba sobre las barras desplaza la pantalla', (
    tester,
  ) async {
    await open(tester, World(place: madrid), size: const Size(360, 640));
    final before = tester.getTopLeft(find.byType(HourBars));
    await tester.dragFrom(before + const Offset(50, 40), const Offset(0, -150));
    await settle(tester);
    expect(
      tester.getTopLeft(find.byType(HourBars)).dy,
      lessThan(before.dy - 80),
    );
    expect(find.text('18:30 hoy'), findsOneWidget);
  });

  testWidgets('Ver el día avanza, se para al final y con otra acción', (
    tester,
  ) async {
    await open(tester, World(place: madrid));
    await tester.tap(find.text('Ver el día'));
    await tester.pump();
    expect(find.text('00:00 hoy'), findsOneWidget);
    expect(find.text('Parar'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('02:00 hoy'), findsOneWidget);
    await tapText(tester, 'Jue 24');
    expect(find.text('Ver el día'), findsOneWidget);
    await tester.ensureVisible(find.text('Ver el día'));
    await tester.pump();
    await tester.tap(find.text('Ver el día'));
    for (var i = 0; i < 26; i++) {
      await tester.pump(const Duration(milliseconds: 650));
    }
    expect(find.text('23:00 jueves'), findsOneWidget);
    expect(find.text('Ver el día'), findsOneWidget);
  });

  testWidgets('la hora avanza sola si no se ha elegido otra', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    w.now = start.add(const Duration(minutes: 40));
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(find.text('19:10 hoy'), findsOneWidget);
  });

  testWidgets('sin conexión con datos guardados', (tester) async {
    final w = World(place: madrid, saved: saved())
      ..down = WeatherFailure.offline;
    await open(tester, w);
    expect(find.textContaining('Sin conexión. Datos de las'), findsOneWidget);
    expect(find.text('18:30 hoy'), findsOneWidget);
    w.down = null;
    await tapText(tester, 'Reintentar');
    expect(find.textContaining('Sin conexión'), findsNothing);
  });

  testWidgets('sin conexión y sin datos, o con datos de otro día', (
    tester,
  ) async {
    for (final f in [null, saved(age: const Duration(hours: 2))]) {
      final w = World(place: madrid, saved: f)..down = WeatherFailure.offline;
      if (f != null) w.now = start.add(const Duration(days: 9));
      await open(tester, w);
      expect(find.text('Sin conexión.'), findsOneWidget);
      expect(find.text('Sin datos'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('al deslizar con datos válidos dice cuándo son', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    await tester.fling(find.text('Madrid'), const Offset(0, 400), 1000);
    await settle(tester);
    await settle(tester);
    expect(find.textContaining('Actualizado a las'), findsOneWidget);
    expect(w.requests, 1);
  });

  testWidgets('primer arranque: no pide permiso hasta tocar', (tester) async {
    final w = World();
    await open(tester, w);
    expect(find.text('Usar mi ubicación'), findsOneWidget);
    expect((w.location.asked, w.requests), (0, 0));
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text('18:30 hoy'), findsOneWidget);
    expect(w.store.place?.name, Place.hereName);
  });

  testWidgets('al volver vale el sitio guardado con la app detrás', (
    tester,
  ) async {
    final w = World()
      ..location.town = 'Sagunto'
      ..location.precise = true;
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text('Sagunto'), findsOneWidget);
    // Lo que hace `background_refresh.dart` al moverse.
    final all = w.store.saved!.all;
    final there = Place(
      name: Place.hereName,
      lat: 41,
      lon: -1.1,
      timezone: 'Europe/Madrid',
      isHere: true,
      spot: 'Teruel',
    );
    final box = ProviderScope.containerOf(
      tester.element(find.byType(HourBars)),
    );
    await tester.runAsync(() => box.read(repositoryProvider).load(there));
    w.store.saved = (
      all: [for (final p in all) p.isHere ? there : p],
      active: w.store.saved!.active,
    );
    w.publisher.published.clear();
    w.now = w.now.add(const Duration(minutes: 2));
    unawaited(box.read(homeProvider.notifier).resume());
    await settle(tester);
    expect(find.text('Teruel'), findsOneWidget);
    expect(
      w.publisher.published.map((f) => f.place.name),
      everyElement('Teruel'),
    );
  });

  testWidgets('al día siguiente vuelve a la hora actual', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    final home = ProviderScope.containerOf(
      tester.element(find.byType(HourBars)),
    ).read(homeProvider.notifier)..selectSlot(23);
    await settle(tester);
    expect(find.text('23:00 hoy'), findsOneWidget);
    // Las 8:30 de Madrid.
    w.now = w.now.add(const Duration(hours: 14));
    home.resume();
    await settle(tester);
    expect(find.text('08:30 hoy'), findsOneWidget);
    expect(find.text('Ahora'), findsNothing);
  });

  testWidgets('al abrir no se ve otra cala antes que la ciudad', (
    tester,
  ) async {
    final w = World(place: madrid);
    await open(tester, w);
    final places = <Object?>{};
    // De cero otra vez, mirando cada fotograma.
    await tester.pumpWidget(const SizedBox());
    await open(
      tester,
      w,
      onFrame: () {
        for (final s in tester.widgetList<PixelScene>(
          find.byType(PixelScene),
        )) {
          places.add(s.place);
        }
      },
    );
    expect(places, hasLength(1));
    expect(places, isNot(contains(null)));
  });

  testWidgets('moverse un poco no vacía la escena; ir a otra ciudad, sí', (
    tester,
  ) async {
    final w = World(place: city('Una', 40.41));
    await open(tester, w);
    Object? shown() => tester.widget<PixelScene>(find.byType(PixelScene)).place;
    final home = ProviderScope.containerOf(
      tester.element(find.byType(HourBars)),
    ).read(homeProvider.notifier);
    final before = shown();
    unawaited(home.choose(city('Una', 40.42)));
    await settle(tester);
    expect(w.store.place?.lat, 40.42);
    expect(shown(), before);
    unawaited(home.choose(city('Otra', 10)));
    await settle(tester);
    expect(shown(), isNot(before));
  });

  testWidgets('el widget de una ciudad abre esa ciudad', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    final home = ProviderScope.containerOf(
      tester.element(find.byType(HourBars)),
    ).read(homeProvider.notifier);
    unawaited(home.choose(city('Una', 10)));
    await settle(tester);
    expect(w.store.place?.name, 'Una');
    expect(w.widgetCities.saved, hasLength(2));
    w.widgetCities.touch = WidgetCities.idOf(madrid);
    unawaited(home.resume());
    await settle(tester);
    expect(w.store.place?.name, 'Madrid');
    // Una ciudad que ya no está no cambia nada.
    w.widgetCities.touch = '1.0_1.0';
    unawaited(home.resume());
    await settle(tester);
    expect(w.store.place?.name, 'Madrid');
  });

  testWidgets('quitar una ciudad no cancela otra que se carga', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    final home = ProviderScope.containerOf(
      tester.element(find.byType(HourBars)),
    ).read(homeProvider.notifier);
    for (final (name, lat) in const [('Una', 10.0), ('Dos', 20.0)]) {
      unawaited(home.choose(city(name, lat)));
      await settle(tester);
    }
    w.delay = const Duration(milliseconds: 300);
    unawaited(home.choose(city('Tres', 30)));
    await tester.pump(const Duration(milliseconds: 50));
    home.remove(w.store.saved!.all.firstWhere((p) => p.name == 'Una'));
    await settle(tester);
    expect(w.store.place?.name, 'Tres');
    expect(w.store.names, ['Madrid', 'Dos', 'Tres']);
  });

  testWidgets('la ubicación sigue al móvil sin pedir permiso', (tester) async {
    final w = World()..location.town = 'Sagunto';
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    expect((w.location.asked, w.location.looked), (1, 0));
    final home = ProviderScope.containerOf(
      tester.element(find.byType(HourBars)),
    ).read(homeProvider.notifier);
    // Un kilómetro: no es otro sitio.
    w.location
      ..moved = 41.01
      ..town = 'Teruel';
    w.now = w.now.add(const Duration(minutes: 10));
    home.resume();
    await settle(tester);
    expect(find.text('Sagunto'), findsOneWidget);
    w.location.moved = 42;
    w.now = w.now.add(const Duration(minutes: 1));
    home.resume();
    await settle(tester);
    expect(w.location.looked, 1, reason: 'se mira cada cinco minutos');
    w.now = w.now.add(const Duration(minutes: 10));
    home.resume();
    await settle(tester);
    await settle(tester);
    expect(find.text('Teruel'), findsOneWidget);
    expect((w.location.asked, w.location.looked), (1, 2));
    expect(w.store.names, ['Teruel']);
  });

  testWidgets('desde el borde se arrastran las horas', (tester) async {
    final zones = <List<Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('cala/platform'),
      (call) async {
        if (call.method == 'keepBackOut') {
          zones.add(call.arguments as List<Object?>);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('cala/platform'),
        null,
      ),
    );
    await open(tester, World()..location.town = 'Sagunto');
    await tapText(tester, 'Usar mi ubicación');
    await tester.drag(find.byType(HourBars), const Offset(0, -40));
    await settle(tester);
    final dots = tester.view.devicePixelRatio;
    final bars = tester.getRect(find.byType(HourBars));
    // De lado a lado, y a la altura de las barras también tras desplazarse.
    expect(zones.last.first, 0);
    expect(zones.last[1], closeTo((bars.top - 12) * dots, 1));
    expect(zones.last[2], closeTo(tester.view.physicalSize.width, 1));
    // Android no hace caso a más de 200 por borde.
    expect(
      ((zones.last[3]! as int) - (zones.last[1]! as int)) / dots,
      lessThan(200),
    );
    // Con otra pantalla delante, «atrás» vuelve a ser «atrás».
    await tapText(tester, 'Buscar');
    expect(zones.last, isEmpty);
    await tester.tap(find.text('Cerrar').last);
    await settle(tester);
    expect(zones.last, hasLength(4));
    // Y el dedo que empieza en el margen, junto a las barras, mueve la hora.
    expect(find.text('18:30 hoy'), findsOneWidget);
    final y = tester.getRect(find.byType(HourBars)).center.dy;
    final finger = await tester.startGesture(Offset(1, y));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(Offset(bars.left + bars.width * 2.5 / 24 - 31, 0));
    await tester.pump();
    expect(find.text('02:00 hoy'), findsOneWidget);
    await finger.up();
    await settle(tester);
  });

  testWidgets('con la ubicación precisa, corrige la ciudad', (tester) async {
    final w = World()
      ..location.town = 'Sagunto'
      ..location.precise = true;
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text('Sagunto'), findsOneWidget);
    // Un kilómetro más allá empieza otra.
    w.location
      ..moved = 41.01
      ..town = 'Teruel';
    w.now = w.now.add(const Duration(minutes: 10));
    ProviderScope.containerOf(tester.element(find.byType(HourBars)))
        .read(homeProvider.notifier)
        .resume();
    await settle(tester);
    await settle(tester);
    expect(find.text('Teruel'), findsOneWidget);
    expect(w.store.names, ['Teruel']);
    // Y al tocar el botón sin haberse movido.
    w.location.town = 'Cuenca';
    await tapText(tester, 'Buscar');
    await tapText(tester, 'Actualizar mi ubicación');
    await settle(tester);
    expect(w.store.place?.spot, 'Cuenca');
    expect(w.publisher.published.last.place.name, 'Cuenca');
  });

  testWidgets('con letra grande, los grados no caen al suelo', (tester) async {
    for (final locale in const [Locale('es'), Locale('en')]) {
      await tester.pumpWidget(const SizedBox());
      final w = World()..location.town = 'Southampton';
      await open(
        tester,
        w,
        size: const Size(320, 640),
        textScale: 2,
        locales: [locale],
      );
      await tapText(tester, tr.useLocation);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
      await settle(tester);
      expectNoCuts(tester);
      final scene = tester.widget<PixelScene>(find.byType(PixelScene));
      expect(scene.temperatureTop, lessThan(250));
      // «Ver el día» y «Ahora» caben los dos.
      ProviderScope.containerOf(tester.element(find.byType(HourBars)))
          .read(homeProvider.notifier)
          .selectSlot(3);
      await settle(tester);
      expect(tester.getRect(find.text(tr.now)).right, lessThan(320));
    }
  });

  testWidgets('la ubicación dice en qué ciudad está', (tester) async {
    final w = World()..location.town = 'Sagunto';
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text('Sagunto'), findsOneWidget);
    expect(find.text('Mi ubicación'), findsOneWidget);
    expect(w.store.place?.spot, 'Sagunto');
    expect(w.publisher.published.last.place.name, 'Sagunto');
    // También en la lista.
    await tapText(tester, 'Buscar');
    expect(find.text('Sagunto'), findsNWidgets(2));
    expect(find.text('Mi ubicación'), findsNWidgets(2));
  });

  testWidgets('sin servicio de mapas, lo vuelve a intentar', (tester) async {
    final w = World();
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text('Mi ubicación'), findsOneWidget);
    w.location.town = 'Sagunto';
    await tester.fling(find.text('Mi ubicación'), const Offset(0, 400), 1000);
    await settle(tester);
    await settle(tester);
    expect(find.text('Sagunto'), findsOneWidget);
    // La previsión no se ha perdido por el camino.
    expect(find.text('18:30 hoy'), findsOneWidget);
    expect(w.requests, 1);
  });

  testWidgets('fallos de ubicación con su salida', (tester) async {
    final w = World();
    await open(tester, w);
    w.location.failure = LocationFailure.denied;
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text(LocationFailure.denied.message), findsOneWidget);
    expect(find.text('Abrir ajustes de la app'), findsNothing);
    w.location.failure = LocationFailure.deniedForever;
    await tapText(tester, 'Usar mi ubicación');
    await tapText(tester, 'Abrir ajustes de la app');
    expect(w.location.openedApp, isTrue);
    w.location.failure = LocationFailure.turnedOff;
    await tapText(tester, 'Usar mi ubicación');
    await tapText(tester, 'Abrir ajustes de ubicación');
    expect(w.location.openedLocation, isTrue);
  });

  testWidgets('buscar ciudad: resultados, fallo y elección', (tester) async {
    final w = World();
    await open(tester, w);
    await tapText(tester, 'Buscar ciudad');
    w.down = WeatherFailure.offline;
    await tester.enterText(find.byType(TextField), 'Tol');
    await settle(tester);
    expect(find.textContaining('No he podido buscar'), findsOneWidget);
    w.down = WeatherFailure.limited;
    await tester.enterText(find.byType(TextField), 'Tole');
    await settle(tester);
    expect(find.textContaining('Puedes usar tu ubicación'), findsOneWidget);
    w.down = null;
    await tester.enterText(find.byType(TextField), 'Toledo');
    await settle(tester);
    expect(find.textContaining('Toledo,'), findsNWidgets(6));
    // Si el tiempo no carga, la hoja sigue abierta y no se cambia de ciudad.
    w.down = WeatherFailure.offline;
    await tapText(tester, 'Toledo, Ohio, Estados Unidos');
    expect(find.textContaining('No he podido cargar'), findsOneWidget);
    expect(w.store.place, isNull);
    w.down = null;
    await tapText(tester, 'Toledo, Ohio, Estados Unidos');
    await settle(tester);
    expect(find.byType(TextField), findsNothing);
    expect(w.store.place?.name, 'Toledo');
  });

  testWidgets('cerrar la búsqueda mientras carga no vacía la pantalla', (
    tester,
  ) async {
    final w = World(place: madrid);
    await open(tester, w);
    await tapText(tester, 'Buscar');
    await tester.enterText(find.byType(TextField), 'Toledo');
    await settle(tester);
    w.delay = const Duration(milliseconds: 120);
    await tester.ensureVisible(find.text('Toledo, Ohio, Estados Unidos'));
    await tester.tap(find.text('Toledo, Ohio, Estados Unidos'));
    await tester.pump();
    await tester.ensureVisible(find.text('Cerrar'));
    await tester.tap(find.text('Cerrar'));
    await settle(tester);
    expect(find.byType(HourBars), findsOneWidget);
    expect(find.text('Toledo'), findsOneWidget);
  });

  testWidgets('una respuesta lenta de la ciudad anterior no pisa a la nueva', (
    tester,
  ) async {
    final w = World(place: madrid)..delay = const Duration(seconds: 3);
    await open(tester, w);
    w.delay = Duration.zero;
    await tapText(tester, 'Buscar');
    await tester.enterText(find.byType(TextField), 'Toledo');
    await settle(tester);
    await tapText(tester, 'Toledo, Ohio, Estados Unidos');
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.text('Toledo'), findsOneWidget);
    expect(w.cache.saved, contains((41.66, -83.56)));
  });

  testWidgets('con el reloj del móvil algo atrasado a medianoche hay datos', (
    tester,
  ) async {
    final w = World(place: madrid)..now = DateTime.utc(2026, 12, 22, 22, 58);
    await open(tester, w);
    expect(find.text('23:58 hoy'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('un toque de vibración por cada hora cruzada', (tester) async {
    var taps = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') taps++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await open(tester, World(place: madrid));
    final bars = tester.getRect(find.byType(HourBars));
    await tester.tapAt(Offset(bars.left + 5, bars.top + 40));
    await tester.pump();
    expect(taps, 1);
    await tester.tapAt(Offset(bars.left + 5, bars.top + 40));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('la semana entera se ve sin desplazar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 50, bottom: 24);
    addTearDown(tester.view.resetPadding);
    await open(tester, World(place: madrid));
    final days = tester.getRect(
      find
          .byWidgetPredicate(
            (w) => w is PixelIcon && signBitmaps.containsValue(w.map),
          )
          .last,
    );
    // Bajo el icono quedan la máxima y la mínima, unos 50 dp.
    expect(days.bottom + 50, lessThan(914 - 24));
    expect(find.text('UV'), findsOneWidget);
    expect(find.text('Rachas'), findsOneWidget);
    expect(find.text('Cantidad'), findsOneWidget);
    expect(find.text('Sin lluvia prevista'), findsOneWidget);
  });

  group('tus ciudades', () {
    final sevilla = city('Sevilla', 37), lugo = city('Lugo', 43);
    World world([List<Place>? all]) {
      final w = World(place: madrid);
      w.store.saved = (all: all ?? [madrid, sevilla, lugo], active: 0);
      return w;
    }

    Forecast of(Place p, [Duration age = const Duration(hours: 2)]) =>
        OpenMeteoApi.parse(
          File('test/data/open_meteo_madrid.json').readAsStringSync(),
          p,
          start.subtract(age),
        );

    testWidgets('se cambia entre guardadas sin conexión', (tester) async {
      final w = world()..down = WeatherFailure.offline;
      await w.cache.write(of(madrid));
      await w.cache.write(of(sevilla));
      await open(tester, w);
      await tapText(tester, 'Buscar');
      expect(find.text('Tus ciudades'), findsOneWidget);
      expect(find.text('Quitar'), findsNWidgets(2));
      await tapText(tester, 'Sevilla');
      expect(find.text('Tus ciudades'), findsNothing);
      expect(find.text('Sevilla'), findsOneWidget);
      expect(w.store.place!.name, 'Sevilla');
      expect(w.publisher.published.last.place.name, 'Sevilla');
      expect(w.store.names, ['Madrid', 'Sevilla', 'Lugo']);
    });

    testWidgets('sin datos de hoy avisa y no cambia', (tester) async {
      final w = world()..down = WeatherFailure.offline;
      await w.cache.write(of(madrid));
      await open(tester, w);
      await tapText(tester, 'Buscar');
      await tapText(tester, 'Sevilla');
      expect(find.textContaining('No hay datos guardados'), findsOneWidget);
      expect(w.store.place!.name, 'Madrid');
    });

    testWidgets('una previsión que ya no llega a hoy no se abre', (
      tester,
    ) async {
      final w = world();
      await open(tester, w);
      w
        ..down = WeatherFailure.offline
        ..now = start.add(const Duration(days: 12));
      await w.cache.write(of(sevilla));
      final home = ProviderScope.containerOf(
        tester.element(find.byType(HourBars)),
      ).read(homeProvider.notifier);
      await expectLater(home.choose(sevilla), throwsA(WeatherFailure.offline));
      expect(w.store.place!.name, 'Madrid');
      expect(w.publisher.published.last.place.name, 'Madrid');
    });

    testWidgets('quitar y deshacer', (tester) async {
      final w = world();
      await w.cache.write(of(sevilla));
      await open(tester, w);
      await tapText(tester, 'Buscar');
      await tester.tap(find.text('Quitar').first);
      await settle(tester);
      expect(w.store.names, ['Madrid', 'Lugo']);
      expect(find.text('Has quitado Sevilla.'), findsOneWidget);
      await tapText(tester, 'Deshacer');
      expect(w.store.names, ['Madrid', 'Sevilla', 'Lugo']);
      await tester.tap(find.text('Quitar').first);
      await settle(tester);
      expect(w.cache.saved, contains((37.0, 1.0)));
      await tapText(tester, 'Cerrar');
      await settle(tester);
      expect(w.cache.saved, isNot(contains((37.0, 1.0))));
    });

    testWidgets('se borra lo de toda ciudad quitada, también lo tardío', (
      tester,
    ) async {
      final w = world();
      await w.cache.write(of(sevilla));
      await w.cache.write(of(lugo));
      await open(tester, w);
      await tapText(tester, 'Buscar');
      // Quitar una y abrir otra guardada.
      await tester.tap(find.text('Quitar').last);
      await settle(tester);
      w.delay = const Duration(seconds: 3);
      await tapText(tester, 'Sevilla');
      expect(w.store.place!.name, 'Sevilla');
      expect(w.cache.saved, isNot(contains((43.0, 1.0))));
      // El widget no espera a la red.
      expect(w.publisher.published.last.place.name, 'Sevilla');
      // Sevilla se está renovando: se cambia y se quita antes de que llegue.
      await tapText(tester, 'Buscar');
      await tapText(tester, 'Madrid');
      await tapText(tester, 'Buscar');
      await tapText(tester, 'Quitar');
      await tapText(tester, 'Cerrar');
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(w.store.names, ['Madrid']);
      expect(w.cache.saved.keys, [(40.42, -3.7)]);
    });

    testWidgets('si falla la nueva, la quitada aún se puede devolver', (
      tester,
    ) async {
      final w = world();
      await open(tester, w);
      await tapText(tester, 'Buscar');
      await tester.tap(find.text('Quitar').first);
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Toledo');
      await settle(tester);
      w.down = WeatherFailure.offline;
      await tapText(tester, 'Toledo, Ohio, Estados Unidos');
      expect(w.store.names, ['Madrid', 'Lugo']);
      await tapText(tester, 'Deshacer');
      expect(w.store.names, ['Madrid', 'Sevilla', 'Lugo']);
    });

    testWidgets('mientras busca la ubicación no se toca la lista', (
      tester,
    ) async {
      final w = world();
      await open(tester, w);
      await tapText(tester, 'Buscar');
      w.delay = const Duration(seconds: 2);
      await tapText(tester, 'Usar mi ubicación');
      await tester.tap(find.text('Quitar').first, warnIfMissed: false);
      await settle(tester);
      expect(w.store.names, ['Madrid', 'Sevilla', 'Lugo']);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(w.store.place!.isHere, isTrue);
    });

    testWidgets('la sexta no pide nada hasta que se quita una', (tester) async {
      final w = world([
        madrid,
        sevilla,
        lugo,
        city('Vigo', 42),
        city('Jaca', 42.5),
      ]);
      await open(tester, w);
      await tapText(tester, 'Buscar');
      await tapText(tester, 'Usar mi ubicación');
      expect(w.location.asked, 0);
      await tester.enterText(find.byType(TextField), 'Toledo');
      await settle(tester);
      final before = w.requests;
      await tapText(tester, 'Toledo, Ohio, Estados Unidos');
      expect(w.requests, before);
      expect(
        find.text('Ya tienes 5 ciudades. Quita una para añadir Toledo.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Quitar').first);
      await settle(tester);
      await tapText(tester, 'Toledo, Ohio, Estados Unidos');
      expect(w.store.names, ['Madrid', 'Lugo', 'Vigo', 'Jaca', 'Toledo']);
      expect(w.store.place!.region, 'Ohio, Estados Unidos');
    });

    testWidgets('una repetida no se duplica y la ubicación se sustituye', (
      tester,
    ) async {
      final w = world([madrid]);
      await open(tester, w);
      final home = ProviderScope.containerOf(
        tester.element(find.byType(HourBars)),
      ).read(homeProvider.notifier);
      await home.choose(
        Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'UTC'),
      );
      expect(w.store.names, ['Madrid']);
      await home.choose(await w.location.locate());
      w.location.here = 41.5;
      await home.choose(await w.location.locate());
      await settle(tester);
      expect(w.store.names, ['Madrid', Place.hereName]);
      expect(w.store.place!.lat, 41.5);
      expect(w.cache.saved, isNot(contains((41.0, 2.0))));
    });

    for (final (size, scale) in const [
      (Size(320, 640), 1.0),
      (Size(320, 640), 2.0),
      (Size(411, 914), 1.3),
    ]) {
      testWidgets('cabe a ${size.width} con letra $scale', (tester) async {
        final w = world([
          madrid,
          city('Santa Cruz de Tenerife', 28),
          city('Toledo', 39, region: 'Castilla-La Mancha, España'),
          city('Toledo', 41, region: 'Ohio, Estados Unidos'),
          city('Lugo', 43),
        ]);
        await open(tester, w, size: size, textScale: scale);
        await tapText(tester, 'Buscar');
        expect(find.text('Ohio, Estados Unidos'), findsOneWidget);
        expectNoCuts(tester);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('TalkBack distingue qué ciudad se quita', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, world());
      expect(find.bySemanticsLabel('Buscar o cambiar de ciudad'), findsOne);
      await tapText(tester, 'Buscar');
      expect(find.bySemanticsLabel('Quitar Sevilla'), findsOneWidget);
      handle.dispose();
    });
  });

  testWidgets('compartir, y su aviso si falla', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    Future<void> share() async {
      await tester.ensureVisible(find.text('Compartir'));
      await tester.runAsync(() async {
        await tester.tap(find.text('Compartir'));
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      await settle(tester);
    }

    await share();
    expect(w.sharer.shared.single.length, greaterThan(10000));
    w.sharer.broken = true;
    await share();
    expect(find.text('No se ha podido compartir.'), findsOneWidget);
  });

  testWidgets('la ciudad donde estoy solo sale en la imagen si se enciende', (
    tester,
  ) async {
    final w = World()..location.town = 'Sagunto';
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    Future<Uint8List> share() async {
      await tester.ensureVisible(find.text('Compartir'));
      await tester.runAsync(() async {
        await tester.tap(find.text('Compartir'));
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      await settle(tester);
      return w.sharer.shared.last;
    }

    const label = 'Compartir con ubicación';
    // Al lado del botón, a la misma altura.
    final button = tester.getRect(find.text('Compartir'));
    final toggle = tester.getRect(find.text(label));
    expect(toggle.left, greaterThan(button.right));
    expect(toggle.center.dy, closeTo(button.center.dy, 2));
    final secret = await share();
    expect(await share(), secret);
    await tapText(tester, label);
    expect(w.shareStore.on, isTrue);
    final named = await share();
    expect(named, isNot(secret));
    await tapText(tester, label);
    expect(w.shareStore.on, isFalse);
    expect(await share(), secret);
  });

  testWidgets('con una ciudad buscada no hay interruptor', (tester) async {
    await open(tester, World(place: madrid));
    expect(find.text('Compartir con ubicación'), findsNothing);
  });

  testWidgets('el interruptor se recuerda y se lee con TalkBack', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final w = World()
      ..location.town = 'Sagunto'
      ..shareStore.on = true;
    await open(tester, w);
    await tapText(tester, 'Usar mi ubicación');
    expect(
      tester.getSemantics(find.bySemanticsLabel('Compartir con ubicación')),
      isSemantics(isToggled: true, hasToggledState: true, hasTapAction: true),
    );
    handle.dispose();
  });

  group('primer arranque animado', () {
    double hour(WidgetTester tester) =>
        tester.widget<PixelScene>(find.byType(PixelScene)).params.hour;

    testWidgets('cambia de escena y para al buscar y al elegir', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      expect(hour(tester), 19);
      expect(find.text('Compartir'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(hour(tester), 22);
      await tapText(tester, 'Buscar ciudad');
      await tester.pump(const Duration(seconds: 9));
      expect(hour(tester), 22);
      await tapText(tester, 'Cerrar');
      expect(w.requests, 0);
      await tapText(tester, 'Usar mi ubicación');
      final chosen = hour(tester);
      await tester.pump(const Duration(seconds: 9));
      expect(hour(tester), chosen);
    });

    testWidgets('quieto con «quitar animaciones»', (tester) async {
      await open(tester, World(), still: true);
      await tester.pump(const Duration(seconds: 9));
      expect(hour(tester), 19);
    });

    testWidgets('se puede leer la privacidad antes de dar la ubicación', (
      tester,
    ) async {
      await open(tester, World());
      await tapText(tester, 'Fuentes y privacidad');
      expect(find.text('Privacidad'), findsOneWidget);
      // El resumen está a la vista, y el texto entero al tocarlo.
      expect(
        find.textContaining('solo si enciendes «Seguir mi ubicación»'),
        findsNothing,
      );
      await tapText(tester, 'Tu ubicación');
      expect(
        find.textContaining('solo si enciendes «Seguir mi ubicación»'),
        findsOneWidget,
      );
    });
  });

  testWidgets('una franja protege la barra de estado al desplazar', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 50);
    await open(tester, World(place: madrid), size: const Size(411, 700));
    final strip = find.byWidgetPredicate(
      (w) => w is Positioned && w.height == 50,
    );
    expect(strip, findsNothing);
    await tester.drag(find.byType(HourBars), const Offset(0, -300));
    await settle(tester);
    expect(strip, findsOneWidget);
  });

  testWidgets('sin animaciones no hay Ver el día', (tester) async {
    await open(tester, World(place: madrid), still: true);
    expect(find.text('Ver el día'), findsNothing);
    expect(find.text('18:30 hoy'), findsOneWidget);
  });

  testWidgets('TalkBack lee y mueve las barras', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, World(place: madrid));
    final node = tester.getSemantics(find.byType(HourBars));
    expect(node.value, matches(r'^18 horas, \d+ grados?, '));
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await settle(tester);
    expect(find.text('19:00 hoy'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('la temperatura baja si crece la letra', (tester) async {
    await open(tester, World(place: madrid));
    double top() =>
        tester.widget<PixelScene>(find.byType(PixelScene)).temperatureTop!;
    final before = top();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await settle(tester);
    expect(top(), greaterThan(before + 20));
  });

  for (final width in [320.0, 411.0]) {
    testWidgets('letra al 200 % sin cortes a $width dp', (tester) async {
      for (final w in [
        World(place: madrid),
        World(place: madrid, saved: saved())..down = WeatherFailure.offline,
        World(),
      ]) {
        await open(tester, w, textScale: 2, size: Size(width, 700));
        expect(tester.takeException(), isNull);
        expectNoCuts(tester);
        await tester.pumpWidget(const SizedBox());
      }
      await open(
        tester,
        World(place: madrid),
        textScale: 2,
        size: Size(width, 700),
      );
      await tapText(tester, 'Buscar');
      await tester.enterText(find.byType(TextField), 'Toledo');
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Cerrar');
      await tapText(tester, 'Fuentes y privacidad');
      await tester.scrollUntilVisible(
        find.text('Licencias'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('las unidades son las del país hasta que se elijan', (
    tester,
  ) async {
    final w = World(place: madrid);
    await open(tester, w, locales: const [Locale('es', 'US')]);
    expect(find.textContaining('mph'), findsWidgets);
    expect(find.textContaining('km/h'), findsNothing);
    final hot = w.publisher.units.last;
    expect(hot.temperature, TemperatureUnit.fahrenheit);
    await tapText(tester, 'Ajustes');
    await tapText(tester, '°C');
    await tapText(tester, 'km/h');
    // El widget también se dibuja de nuevo, y queda guardado.
    expect(w.publisher.units.last.temperature, TemperatureUnit.celsius);
    expect(w.units.saved?.wind, WindUnit.kmh);
    expect(w.units.saved?.rain, RainUnit.inch);
    await goBack(tester);
    expect(find.textContaining('mph'), findsNothing);
    expect(find.textContaining('km/h'), findsWidgets);
    // Al abrir otra vez, manda lo elegido y no el país.
    await tester.pumpWidget(const SizedBox());
    await open(tester, w, locales: const [Locale('es', 'US')]);
    expect(find.textContaining('km/h'), findsWidgets);
  });

  testWidgets('el paisaje se elige en los ajustes y se recuerda', (
    tester,
  ) async {
    final w = World(place: madrid);
    await open(tester, w);
    expect(w.publisher.landscapes.last, LandscapeChoice.auto);
    await tapText(tester, 'Ajustes');
    // Plegado enseña el elegido.
    expect(find.text('Montaña'), findsNothing);
    await tapText(tester, 'Según el lugar');
    await tapText(tester, 'Montaña');
    expect(w.landscapeStore.choice, LandscapeChoice.mountain);
    expect(w.publisher.landscapes.last, LandscapeChoice.mountain);
    LandKind drawn() => tester
        .widgetList<PixelScene>(find.byType(PixelScene))
        .last
        .params
        .land
        .kind;
    await goBack(tester);
    expect(drawn(), LandKind.mountain);
    // Al abrir otra vez, sigue elegido.
    await tester.pumpWidget(const SizedBox());
    await open(tester, w);
    expect(drawn(), LandKind.mountain);
  });

  testWidgets('el fondo propio de las ciudades se puede quitar', (
    tester,
  ) async {
    addTearDown(() => townsOn = true);
    final w = World(place: madrid)
      ..landscapeStore.choice = LandscapeChoice.city;
    await open(tester, w);
    Landscape drawn() =>
        tester.widgetList<PixelScene>(find.byType(PixelScene)).last.params.land;
    expect(drawn().town, Town.madrid);
    await tapText(tester, 'Ajustes');
    final before = w.publisher.published.length;
    await tapText(tester, tr.towns);
    expect(w.townsStore.on, isFalse);
    // Los widgets se dibujan de nuevo.
    expect(w.publisher.published.length, before + 1);
    await goBack(tester);
    expect(drawn().town, isNull);
    expect(drawn().kind, LandKind.city);
    await tapText(tester, 'Ajustes');
    await tapText(tester, tr.towns);
    expect(w.townsStore.on, isTrue);
    await goBack(tester);
    expect(drawn().town, Town.madrid);
  });

  testWidgets('la pantalla LCD lo deja todo en grises al momento', (
    tester,
  ) async {
    addTearDown(() => lcd = false);
    final w = World(place: madrid);
    await open(tester, w);
    // Un solo tono: el verde manda un poco y el azul es el menor.
    bool gray() =>
        SceneTheme.notifierOf(tester.element(find.text(tr.lcd))).value.argb
            .every((c) {
              final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
              return g - r >= 0 && g - r < 12 && r - b >= 0 && r - b < 36;
            });
    await tapText(tester, 'Ajustes');
    expect(gray(), isFalse);
    final before = w.publisher.published.length;
    await tapText(tester, tr.lcd);
    expect(w.lcdStore.on, isTrue);
    expect(gray(), isTrue);
    expect(w.publisher.published.length, before + 1);
    await tapText(tester, tr.lcd);
    expect(gray(), isFalse);
    expect(w.lcdStore.on, isFalse);
  });

  testWidgets('la fiesta es la de la ciudad y se puede quitar', (tester) async {
    final w = World(place: madrid)..now = DateTime.utc(2026, 12, 24, 11);
    await open(tester, w);
    expect(find.textContaining('Navidad'), findsOneWidget);
    expect(w.publisher.festive.last, isTrue);
    await tapText(tester, 'Ajustes');
    await tapText(tester, 'Fiestas y estaciones');
    expect(w.festiveStore.on, isFalse);
    await tapText(tester, 'Compartir con ubicación');
    expect(w.shareStore.on, isTrue);
    // Los widgets se dibujan de nuevo, sin adornos.
    expect(w.publisher.festive.last, isFalse);
    await goBack(tester);
    expect(find.textContaining('Navidad'), findsNothing);
    // Al abrir otra vez, sigue quitado.
    await tester.pumpWidget(const SizedBox());
    await open(tester, w);
    expect(find.textContaining('Navidad'), findsNothing);
  });

  testWidgets('la copia en Drive: conectar, restaurar y borrar', (
    tester,
  ) async {
    final old = DiaryDay(
      date: DateTime.utc(2026, 12, 20),
      minute: 600,
      mood: Mood.great,
    );
    final drive = FakeDrive()..days = [old];
    final w = World(place: madrid)..drive = drive;
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    expect(find.text('Copia del diario'), findsOneWidget);
    expect(find.text('Restaurar'), findsNothing);
    expectNoCuts(tester);
    await tapText(tester, 'Conectar con Google Drive');
    expect(find.text('Restaurar'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Ver la copia');
    expect(
      find.text('La copia tiene 1 día que no está en este móvil.'),
      findsOne,
    );
    expectNoCuts(tester);
    await tapText(tester, 'Restaurar');
    expect(find.text('Ha vuelto 1 día.'), findsOneWidget);
    expect(w.diary.days.values.single.mood, Mood.great);
    expect(w.backups.note?.id, 'a');
    // Sin red se dice, y la copia sigue apuntada.
    drive.problem = BackupProblem.offline;
    await tapText(tester, 'Guardar ahora');
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    drive.problem = null;
    await tapText(tester, 'Borrar la copia');
    expect(drive.days, isNotNull);
    await tapText(tester, '¿Borrarla de Drive?');
    expect(drive.days, isNull);
    expect(w.backups.note?.auto, isFalse);
    expect(w.diary.days, hasLength(1));
    await tapText(tester, 'Desconectar');
    expect(w.backups.note, isNull);
    expect(find.text('Sin conectar'), findsOneWidget);
    // Vence el temporizador de la copia automática.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('el diario se lleva y se trae en un archivo', (tester) async {
    final w = World(place: madrid);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    expect(find.text('Llevar el diario'), findsOneWidget);
    // Sin nada apuntado no hay qué guardar, pero sí se puede traer.
    expect(find.text('Guardar archivo'), findsNothing);
    await tapText(tester, 'Traer archivo');
    expect(find.textContaining('añadido'), findsNothing);
    await tapText(tester, 'Bien');
    await tapText(tester, 'Guardar archivo');
    expect(w.file.days, hasLength(1));
    expect(find.text('Guardado: 1 día apuntado.'), findsOneWidget);
    expectNoCuts(tester);
    // El día que ya está no cambia; el que falta se añade.
    w.file.days = [
      DiaryDay(date: w.file.days!.single.date, minute: 1, mood: Mood.bad),
      DiaryDay(date: DateTime.utc(2026, 12, 20), minute: 600, mood: Mood.great),
    ];
    await tapText(tester, 'Traer archivo');
    expect(find.text('Se ha añadido 1 día.'), findsOneWidget);
    expect(w.diary.days, hasLength(2));
    expect(w.diary.days.values.map((d) => d.mood), isNot(contains(Mood.bad)));
    w.file.problem = BackupProblem.unreadable;
    await tapText(tester, 'Traer archivo');
    expect(find.text('Ese archivo no es un diario de Cala.'), findsOneWidget);
    expect(w.diary.days, hasLength(2));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('la bienvenida cuenta qué hace y recupera el diario', (
    tester,
  ) async {
    final old = DiaryDay(
      date: DateTime.utc(2026, 12, 20),
      minute: 600,
      mood: Mood.great,
    );
    final w = World()..drive = (FakeDrive()..days = [old]);
    await open(tester, w, size: const Size(360, 740));
    expect(find.text('Qué hace Cala'), findsOneWidget);
    expect(find.text('Avisos del tiempo'), findsOneWidget);
    expectNoCuts(tester);
    // Se ofrece sin pedir la cuenta, y se conecta aquí mismo.
    expect(w.backups.note, isNull);
    await tapText(tester, 'Conectar con Google Drive');
    expect(w.backups.note?.auto, isTrue);
    expect(find.text('Ver la copia'), findsNothing);
    expectNoCuts(tester);
    await tapText(tester, 'Restaurar');
    expect(find.text('Ha vuelto 1 día.'), findsOneWidget);
    expect(w.diary.days.values.single.mood, Mood.great);
    expect(find.text('Y hay más'), findsNothing);
    await tapText(tester, 'Usar mi ubicación');
    expect(find.text('Y hay más'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Tu diario');
    expect(find.text('Copia del diario'), findsOneWidget);
    await goBack(tester);
    expect(find.text('Y hay más'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('con ciudad guardada no sale la tarjeta', (tester) async {
    await open(tester, World(place: madrid));
    expect(find.text('Y hay más'), findsNothing);
    expect(find.text('Qué hace Cala'), findsNothing);
  });

  testWidgets('la copia está junto al calendario y en los ajustes', (
    tester,
  ) async {
    final drive = FakeDrive();
    final w = World(place: madrid)..drive = drive;
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    // Sin nada apuntado no hay nada que perder.
    expect(find.text('Copia del diario'), findsOneWidget);
    await tapText(tester, 'Bien');
    expect(find.text('Tu diario solo está en este móvil'), findsOneWidget);
    expectNoCuts(tester);
    // Si falla se dice ahí mismo, y se puede repetir.
    drive.problem = BackupProblem.offline;
    await tapText(tester, 'Conectar con Google Drive');
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    drive.problem = null;
    await tapText(tester, 'Conectar con Google Drive');
    expect(drive.days, hasLength(1));
    expect(find.text('Tu diario solo está en este móvil'), findsNothing);
    expect(find.textContaining('1 día apuntado'), findsOneWidget);
    await goBack(tester);
    await tapText(tester, 'Ajustes');
    await tapText(tester, 'Ver la copia');
    expect(find.text('Guardar ahora'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });
  testWidgets('el fondo de pantalla: el que cambia y el fijo', (tester) async {
    final w = World(place: madrid);
    w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Fondo de pantalla');
    expectNoCuts(tester);
    // El que cambia enseña un día de muestra: pasan las horas y los tiempos.
    final seen = <String>{};
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(seconds: 1));
      seen.addAll([
        for (final e in find.textContaining(':00  ').evaluate())
          (e.widget as Text).data!.split('  ').last,
      ]);
    }
    expect(seen, containsAll(['Lluvia', 'Tormenta', 'Despejado']));
    expectNoCuts(tester);
    final before = w.publisher.published.length;
    // Mientras se preparan, Cala juega y no se puede tocar nada más.
    w.publisher.wait = Completer();
    await tapText(tester, 'Ver y poner');
    expect(find.textContaining('Preparando...'), findsOneWidget);
    expect(w.wallpaper.previews, 0);
    await tester.tap(find.text('Uno a tu gusto'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Como ahora'), findsNothing);
    expect(find.textContaining('Preparando...'), findsOneWidget);
    expectNoCuts(tester);
    w.publisher.wait!.complete();
    w.publisher.wait = null;
    await settle(tester);
    expect(find.textContaining('Preparando...'), findsNothing);
    // Las imágenes, antes que la vista previa.
    expect(w.wallpaper.prepared, isTrue);
    expect(w.publisher.published.length, before + 1);
    expect(w.wallpaper.previews, 1);
    w.wallpaper.works = false;
    await tapText(tester, 'Ver y poner');
    expect(find.textContaining('No he podido abrirlo'), findsOneWidget);
    w.wallpaper.works = true;
    // A pantalla completa solo queda el dibujo, con un reloj de muestra; atrás vuelve.
    await tapText(tester, 'Pantalla completa');
    expect(find.text('Ver y poner'), findsNothing);
    expect(find.text('Toca para volver a los controles'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.tapAt(const Offset(180, 300));
    await settle(tester);
    expect(find.text('Ver y poner'), findsOneWidget);
    // A gusto: hora, tiempo y paisaje, cada uno en su pestaña, y se puede volver.
    await tapText(tester, 'Uno a tu gusto');
    expect(find.text('Como ahora'), findsNothing);
    await tapText(tester, 'Tiempo');
    expectNoCuts(tester);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Lluvia'),
      60,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Lluvia'));
    await settle(tester);
    await tapText(tester, 'Paisaje');
    expectNoCuts(tester);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Ciudad'),
      60,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Ciudad'));
    await settle(tester);
    expect(find.text('Como ahora'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Como ahora');
    expect(find.text('Como ahora'), findsNothing);
    await tapText(tester, 'Poner de fondo');
    expect(find.text('Los dos'), findsOneWidget);
    expectNoCuts(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text('Bloqueo'));
      for (var i = 0; i < 100 && w.wallpaper.png == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    await settle(tester);
    expect(find.text('Listo: ya está puesto.'), findsOneWidget);
    expect(w.wallpaper.spot, WallpaperSpot.lock);
    // Ancho y alto exactos, en la cabecera del PNG.
    final head = ByteData.sublistView(w.wallpaper.png!);
    expect((head.getUint32(16), head.getUint32(20)), (1080, 2400));
  });

  testWidgets('el fondo de pantalla, animado o quieto', (tester) async {
    final w = World(place: madrid);
    w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Fondo de pantalla');
    // De serie, quieto: gasta menos.
    expect(find.textContaining('Gasta algo más'), findsNothing);
    await tapText(tester, 'Ver y poner');
    expect(w.look.look, (moving: false, own: null, linked: null));
    await tapText(tester, 'Animado');
    expect(find.textContaining('Gasta algo más'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Ver y poner');
    expect(w.look.look, (moving: true, own: null, linked: null));
    // El propio animado lo dibuja Cala: no pregunta en qué pantalla, lo hace Android.
    await tapText(tester, 'Uno a tu gusto');
    expectNoCuts(tester);
    final before = w.wallpaper.previews;
    await tester.runAsync(() async {
      await tester.tap(find.text('Poner de fondo'));
      for (var i = 0; i < 100 && w.look.look.own == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });
    await settle(tester);
    expect(find.text('Los dos'), findsNothing);
    expect(w.look.look.moving, isTrue);
    expect(w.look.look.own, isNotNull);
    expect(w.look.png, isNotNull);
    expect(w.wallpaper.previews, before + 1);
    expect(w.wallpaper.png, isNull);
    await tapText(tester, 'Quieto');
    await tapText(tester, 'Poner de fondo');
    expect(find.text('Los dos'), findsOneWidget);
  });

  testWidgets('animado con el ahorro de batería: lo dice y lleva a apagarlo', (
    tester,
  ) async {
    final w = World(place: madrid)..battery.on = true;
    w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Fondo de pantalla');
    expect(find.textContaining('El ahorro de batería'), findsNothing);
    await tapText(tester, 'Animado');
    expect(find.textContaining('El ahorro de batería'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Apagar el ahorro');
    expect(w.battery.opened, 1);
  });

  testWidgets(
    'el fondo de pantalla cabe en los dos idiomas y con letra grande',
    (tester) async {
      addTearDown(() => tr = const Strings('es'));
      for (final (language, scale) in const [
        ('es', 1.0),
        ('es', 2.0),
        ('en', 1.0),
        ('en', 2.0),
      ]) {
        await tester.pumpWidget(const SizedBox());
        final w = World(place: madrid);
        w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
        await open(
          tester,
          w,
          size: const Size(360, 740),
          textScale: scale,
          locales: [Locale(language)],
        );
        await tapText(tester, tr.wallpaper);
        expectNoCuts(tester);
        await tapText(tester, tr.wallpaperStill);
        expectNoCuts(tester);
        for (final s in [
          tr.wallpaperSky,
          tr.landscape,
          tr.wallpaperPeople,
          tr.moon,
          tr.wallpaperDecor,
        ]) {
          await tapText(tester, s);
          expectNoCuts(tester);
          // Todas las casillas, iguales.
          final tiles = find.descendant(
            of: find.byType(ListView).last,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  w.properties.inMutuallyExclusiveGroup == true,
            ),
          );
          expect({
            for (final e in tiles.evaluate())
              (e.renderObject! as RenderBox).size,
          }, hasLength(1));
        }
        await tapText(tester, tr.wallpaperSet);
        expectNoCuts(tester);
        await tapText(tester, tr.cancel);
        await tapText(tester, tr.wallpaperLinked);
        expectNoCuts(tester);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('el fondo a tu gusto: gente, estación, luna y adornos', (
    tester,
  ) async {
    final w = World(place: madrid)
      ..landscapeStore.choice = LandscapeChoice.country;
    w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Fondo de pantalla');
    await tapText(tester, 'Uno a tu gusto');
    Future<void> pick(String tab, String label) async {
      await tapText(tester, tab);
      await tester.scrollUntilVisible(
        find.bySemanticsLabel(label),
        60,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(label));
      await settle(tester);
      expect(find.text('Como ahora'), findsOneWidget, reason: label);
      expectNoCuts(tester);
    }

    await pick('Gente', 'Aldea');
    await pick('Estación', 'Otoño');
    await pick('Adornos', 'Halloween');
    // La luna se ve de noche: elegirla cambia la hora.
    await pick('Luna', 'Luna llena');
    await tapText(tester, 'Hora');
    expect(tester.widget<Slider>(find.byType(Slider)).value, greaterThan(18));
    await tapText(tester, 'Como ahora');
    expect(find.text('Como ahora'), findsNothing);
  });

  testWidgets('el fondo a tu gusto, con la hora y el tiempo reales', (
    tester,
  ) async {
    final w = World(place: madrid);
    w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Fondo de pantalla');
    await tapText(tester, 'Uno a tu gusto');
    for (final s in ['Hora', 'Tiempo', 'Luna']) {
      expect(find.text(s), findsOneWidget);
    }
    await tapText(tester, tr.wallpaperLinked);
    // Lo que es de verdad no se elige.
    for (final s in ['Hora', 'Tiempo', 'Luna']) {
      expect(find.text(s), findsNothing);
    }
    expect(find.text('Como ahora'), findsNothing);
    final vines = find.bySemanticsLabel(
      tr.landscapeName(LandscapeChoice.vineyard),
    );
    await tester.scrollUntilVisible(
      vines,
      60,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();
    await tester.tap(vines);
    await settle(tester);
    expect(find.text('Como ahora'), findsOneWidget);
    expectNoCuts(tester);
    final before = w.publisher.published.length;
    await tapText(tester, 'Poner de fondo');
    // Lo dibuja Cala también quieto: es Android quien pregunta dónde.
    expect(find.text('Los dos'), findsNothing);
    expect(w.look.look, (
      moving: false,
      own: null,
      linked: (
        land: LandscapeChoice.vineyard,
        people: null,
        season: null,
        decor: null,
      ),
    ));
    expect(w.publisher.published.length, before + 1);
    expect(w.wallpaper.prepared, isTrue);
    expect(w.wallpaper.previews, 1);
    expect(w.wallpaper.png, isNull);
    // Al volver está como se dejó.
    await goBack(tester);
    await tapText(tester, 'Fondo de pantalla');
    expect(find.text(tr.wallpaperLinked), findsOneWidget);
    expect(find.text('Hora'), findsNothing);
    expect(find.text('Como ahora'), findsOneWidget);
    // El que cambia solo vuelve al paisaje de la aplicación.
    await tapText(tester, 'Que cambie solo');
    await tapText(tester, 'Ver y poner');
    expect(w.look.look.linked, isNull);
    // Sin enlazar, todo se elige otra vez.
    await tapText(tester, 'Uno a tu gusto');
    await tapText(tester, tr.wallpaperLinked);
    expect(find.text('Hora'), findsOneWidget);
  });

  testWidgets('el fondo a tu gusto cambia de paisaje al deslizar', (
    tester,
  ) async {
    final w = World(place: madrid);
    w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Fondo de pantalla');
    // El que cambia solo no se desliza.
    expect(find.byType(PageView), findsNothing);
    await tapText(tester, 'Uno a tu gusto');
    await tapText(tester, 'Paisaje');
    String chosen() => tester
        .widgetList<Semantics>(find.byType(Semantics))
        .lastWhere(
          (s) =>
              s.properties.selected == true &&
              s.properties.inMutuallyExclusiveGroup == true,
        )
        .properties
        .label!;
    final names = [
      for (final l in LandscapeChoice.values)
        if (l.kind != null) tr.landscapeName(l),
    ];
    final home = names.indexOf(chosen());
    Future<void> swipe(double dx) async {
      await tester.fling(find.byType(PageView), Offset(dx, 0), 1000);
      await settle(tester);
    }

    await swipe(-250);
    expect(chosen(), names[(home + 1) % names.length]);
    expect(find.text('Como ahora'), findsOneWidget);
    // Hacia el otro lado, el del lugar otra vez, y sigue dando la vuelta.
    await swipe(250);
    expect(chosen(), names[home]);
    expect(find.text('Como ahora'), findsNothing);
    await swipe(250);
    expect(chosen(), names[(home - 1) % names.length]);
    expectNoCuts(tester);
    // «Como ahora» lleva el dibujo a su sitio, y desde ahí se sigue.
    await tapText(tester, 'Como ahora');
    expect(chosen(), names[home]);
    await swipe(-250);
    expect(chosen(), names[(home + 1) % names.length]);
    // También a pantalla completa, donde sale el nombre.
    await tapText(tester, 'Pantalla completa');
    expect(find.text('Desliza para ver otros paisajes'), findsOneWidget);
    await swipe(-250);
    expect(find.text(names[(home + 2) % names.length]), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('sin permiso para cambiar el fondo, no se ofrece', (
    tester,
  ) async {
    await open(tester, World(place: madrid));
    expect(find.text('Fondo de pantalla'), findsNothing);
  });

  testWidgets('sin Google no se habla de copias', (tester) async {
    await open(tester, World());
    expect(find.text('Qué hace Cala'), findsOneWidget);
    expect(find.text('Recuperar mi diario'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await open(tester, World(place: madrid));
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    expect(find.text('Copia del diario'), findsNothing);
    expect(find.textContaining('Se queda solo en este móvil'), findsOneWidget);
  });

  testWidgets('el diario empieza vacío, se marca a mano y se borra', (
    tester,
  ) async {
    final w = World(place: madrid);
    await open(tester, w);
    // Abrir la app no apunta nada.
    expect(w.diary.days, isEmpty);
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    expect(find.byType(TextField), findsNothing);
    await tapText(tester, 'Bien');
    final day = w.diary.days.values.single;
    expect(day.mood, Mood.good);
    expect(day.weather, isNotNull);
    await tester.enterText(find.byType(TextField), 'Paseo por el puerto');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(w.diary.days.values.single.note, 'Paseo por el puerto');
    expect(find.textContaining('. Bien. '), findsOneWidget);
    // Cambiar de idea no borra lo escrito.
    await tapText(tester, 'Mal');
    expect(w.diary.days.values.single.mood, Mood.bad);
    expect(w.diary.days.values.single.note, 'Paseo por el puerto');
    expectNoCuts(tester);
    await tapText(tester, 'Año');
    expect(find.text('Dic'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Borrar el diario');
    // Un toque sin querer no borra nada.
    expect(w.diary.days, isNotEmpty);
    await tapText(tester, '¿Borrarlo todo?');
    expect(w.diary.days, isEmpty);
  });

  testWidgets('el diario se ve en el paisaje elegido, también otro día', (
    tester,
  ) async {
    final w = World(place: madrid);
    w.landscapeStore.choice = LandscapeChoice.mountain;
    const rain = DiaryWeather(
      hour: 13,
      sky: SkyKind.rain,
      cloud: 90,
      windKmh: 12,
      temp: 9,
      moon: .5,
    );
    final today = dayOf(w.now),
        before = today.subtract(const Duration(days: 1));
    for (final date in [before, today]) {
      w.diary.days[date] = DiaryDay(
        date: date,
        minute: 700,
        mood: Mood.good,
        weather: rain,
      );
    }
    await open(tester, w);
    SceneParams drawn() =>
        tester.widgetList<PixelScene>(find.byType(PixelScene)).last.params;
    final home = drawn();
    expect(home.land.kind, LandKind.mountain);
    expect(home.sky, isNot(SkyKind.rain));
    await tapText(tester, 'Diario: hoy, bien');
    // Hoy, la misma escena que en la portada.
    expect(drawn(), home.bare);
    // Otro día, su tiempo en el mismo paisaje.
    await tapText(tester, '${before.day}');
    // El dibujo está arriba del todo.
    await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
    await settle(tester);
    expect(drawn().sky, SkyKind.rain);
    expect(drawn().land.kind, LandKind.mountain);
  });

  test('en el diario, solo es olvido un día de en medio', () {
    final since = DateTime.utc(2026, 12, 10),
        today = DateTime.utc(2026, 12, 24);
    bool skipped(int d) => isSkipped(DateTime.utc(2026, 12, d), since, today);
    expect([9, 10, 11, 23, 24, 25].map(skipped), [
      false,
      false,
      true,
      true,
      false,
      false,
    ]);
    expect(isSkipped(since, null, today), isFalse);
  });

  testWidgets('si no se puede guardar el día, lo dice', (tester) async {
    final w = World(place: madrid)..diary.full = true;
    await open(tester, w);
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    await tapText(tester, 'Genial');
    expect(find.textContaining('No se ha podido guardar'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('el paisaje del widget del diario lo abre sin marcar nada', (
    tester,
  ) async {
    final w = World(place: madrid)..link.touched = AppScreen.diary;
    await open(tester, w);
    await settle(tester);
    expect(w.diary.days, isEmpty);
    expect(find.text('¿Cómo estás hoy?'), findsOneWidget);
  });

  testWidgets('al volver a la app se ve lo marcado en el widget', (
    tester,
  ) async {
    final w = World(place: madrid);
    await open(tester, w);
    await tapText(tester, 'Diario: ¿cómo estás hoy?');
    await tapText(tester, 'Genial');
    await tapText(tester, 'Volver');
    await settle(tester);
    expect(find.text('Diario: hoy, genial'), findsOneWidget);
    final old = w.diary.days.values.single;
    w.diary.days[old.date] = DiaryDay(
      date: old.date,
      minute: old.minute,
      mood: Mood.bad,
    );
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
    expect(find.text('Diario: hoy, mal'), findsOneWidget);
  });

  testWidgets('los avisos del tiempo se encienden, o dicen por qué no', (
    tester,
  ) async {
    final w = World(place: madrid)..alerts.allowed = false;
    await open(tester, w);
    await tapText(tester, 'Ajustes');
    await tapText(tester, 'Avisos del tiempo');
    expect(w.alerts.on, isFalse);
    expect(find.textContaining('Android no deja'), findsOneWidget);
    await tapText(tester, 'Abrir ajustes de la app');
    expect(w.location.openedApp, isTrue);
    w.alerts.allowed = true;
    await tapText(tester, 'Avisos del tiempo');
    expect(w.alerts.on, isTrue);
    expect(find.textContaining('Android no deja'), findsNothing);
  });

  testWidgets('el resumen y el horario se eligen con los avisos encendidos', (
    tester,
  ) async {
    addTearDown(() => tr = const Strings('es'));
    for (final (code, scale) in const [('es', 1.0), ('es', 2.0), ('en', 2.0)]) {
      await tester.pumpWidget(const SizedBox());
      final w = World(place: madrid);
      await open(
        tester,
        w,
        size: Size(scale == 1 ? 320 : 411, 914),
        textScale: scale,
        locales: [Locale(code)],
      );
      await tapText(tester, tr.settings);
      expect(find.text(tr.alertsDaily), findsNothing);
      await tapText(tester, tr.weatherAlerts);
      await tapText(tester, tr.alertsDaily);
      await tapText(tester, tr.alertsAir);
      await tapText(tester, tr.clock(6));
      await tapText(tester, tr.clock(23));
      expect(w.alerts.plan_, (from: 6, to: 23, daily: true, air: false));
      expectNoCuts(tester);
    }
  });

  testWidgets('el aviso de batería, solo con el ahorro encendido', (
    tester,
  ) async {
    addTearDown(() => tr = const Strings('es'));
    for (final (code, scale) in const [('es', 1.0), ('es', 2.0), ('en', 2.0)]) {
      await tester.pumpWidget(const SizedBox());
      final w = World(place: madrid)..alerts.on = true;
      await open(
        tester,
        w,
        size: Size(scale == 1 ? 360 : 411, 914),
        textScale: scale,
        locales: [Locale(code)],
      );
      await tapText(tester, tr.settings);
      expect(find.text(tr.battery), findsNothing);
      // Se enciende fuera: se mira al volver. No hace falta tener avisos.
      w.alerts.on = false;
      w.battery.on = true;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.text(tr.battery), findsOneWidget);
      expectNoCuts(tester);
      await tapText(tester, tr.openSaver);
      expect(w.battery.opened, 1);
    }
  });

  testWidgets('la notificación del tiempo se enciende sola, sin los avisos', (
    tester,
  ) async {
    final w = World(place: madrid)..notice.allowed = false;
    await open(tester, w, size: const Size(360, 740));
    await tapText(tester, 'Ajustes');
    await tapText(tester, 'El tiempo en una notificación');
    expect(w.notice.on, isFalse);
    expect(find.textContaining('Android no deja'), findsOneWidget);
    expectNoCuts(tester);
    w.notice.allowed = true;
    await tapText(tester, 'El tiempo en una notificación');
    expect(w.notice.on, isTrue);
    expect(w.alerts.on, isFalse);
    expect(find.textContaining('Android no deja'), findsNothing);
  });

  testWidgets(
    'seguir la ubicación: primero se explica y luego pregunta Android',
    (tester) async {
      final here = Place(
        name: Place.hereName,
        lat: 41,
        lon: 2,
        timezone: 'Europe/Madrid',
        isHere: true,
        spot: 'Sitges',
      );
      addTearDown(() => tr = const Strings('es'));
      for (final (code, scale) in const [
        ('es', 1.0),
        ('es', 2.0),
        ('en', 2.0),
      ]) {
        await tester.pumpWidget(const SizedBox());
        final w = World(place: here)..location.allowed = false;
        await open(
          tester,
          w,
          size: Size(scale == 1 ? 320 : 411, 914),
          textScale: scale,
          locales: [Locale(code)],
        );
        await tapText(tester, tr.settings);
        await tapText(tester, tr.followHere);
        expect(find.text(tr.followHereTitle), findsOneWidget);
        expect(w.location.followAsked, 0);
        expectNoCuts(tester);
        // Decir que no, o tocar fuera, no pregunta nada.
        await tapText(tester, tr.notNow);
        expect(w.location.followAsked, 0);
        await tapText(tester, tr.followHere);
        await tapText(tester, tr.goOn);
        expect(w.location.followAsked, 1);
        expect(find.text(tr.followHereDenied), findsOneWidget);
        expectNoCuts(tester);
        w.location.allowed = true;
        await tapText(tester, tr.followHere);
        await tapText(tester, tr.goOn);
        expect(w.location.following, isTrue);
        expect(find.text(tr.followHereDenied), findsNothing);
        // Apagarlo no necesita explicación.
        await tapText(tester, tr.followHere);
        expect(find.text(tr.followHereTitle), findsNothing);
        expect(w.location.following, isFalse);
      }
    },
  );

  testWidgets('sin «Mi ubicación» no hay a quién seguir', (tester) async {
    await open(tester, World(place: madrid));
    await tapText(tester, 'Ajustes');
    expect(find.text(tr.followHere), findsNothing);
  });

  testWidgets('aire y polen, solo si hay datos', (tester) async {
    await open(tester, World(place: madrid));
    expect(find.text('Aire'), findsNothing);
    expect(find.text('Polen'), findsNothing);
    expect(find.textContaining('CAMS'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    final f = OpenMeteoApi.parse(
      World._read('open_meteo_madrid'),
      madrid,
      start,
    );
    const air = AirPoint(aqi: 72, pollen: 3, pollenKind: Pollen.olive);
    final w = World(
      place: madrid,
      saved: f.withAir({for (final h in f.hours) h.timeUtc: air}),
    );
    await open(tester, w);
    expect(find.text('Aire'), findsOneWidget);
    expect(find.textContaining('malo', findRichText: true), findsOneWidget);
    expect(find.text('Polen de olivo alto'), findsOneWidget);
    expect(find.textContaining('CAMS'), findsOneWidget);
    final scene = tester.widget<PixelScene>(find.byType(PixelScene)).params;
    expect((scene.aqi, scene.pollen), (72, 3));
  });

  testWidgets('la hora movida con el dedo vuelve sola a «Ahora»', (
    tester,
  ) async {
    await open(tester, World(place: madrid));
    final bars = tester.getRect(find.byType(HourBars));
    Future<void> wait(int seconds) async {
      for (var i = 0; i < seconds * 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    await tester.tapAt(bars.centerLeft + const Offset(10, 0));
    await wait(2);
    expect(find.text('Ahora'), findsOneWidget);
    // Tocar en otro sitio cuenta como actividad.
    await tester.tapAt(const Offset(200, 300));
    await wait(2);
    expect(find.text('Ahora'), findsOneWidget);
    await wait(2);
    expect(find.text('Ahora'), findsNothing);
    expect(find.text('18:30 hoy'), findsOneWidget);
    // Con el dedo puesto no se mueve.
    final finger = await tester.startGesture(bars.center);
    await finger.moveBy(const Offset(-60, 0));
    await wait(10);
    expect(find.text('Ahora'), findsOneWidget);
    await finger.up();
    await wait(4);
    expect(find.text('Ahora'), findsNothing);
    // Otro día se elige a propósito: ahí se queda.
    await tapText(tester, 'Vie 25');
    await tester.ensureVisible(find.byType(HourBars));
    await tester.pump();
    await tester.tapAt(
      tester.getRect(find.byType(HourBars)).centerLeft + const Offset(10, 0),
    );
    await wait(10);
    expect(find.text('Ahora'), findsOneWidget);
  });

  testWidgets('cada día lleva su fecha', (tester) async {
    await open(tester, World(place: madrid));
    for (final day in ['Hoy 23', 'Jue 24', 'Vie 25', 'Mar 29']) {
      expect(find.text(day), findsOneWidget, reason: day);
    }
  });

  testWidgets('la fila de días lleva puntos donde queda algo por ver', (
    tester,
  ) async {
    await open(tester, World(place: madrid));
    final at = Scrollable.of(tester.element(find.textContaining('Hoy ')))
        .position;
    final shade = find.byWidgetPredicate(
      (w) => w is CustomPaint && '${w.painter}'.contains('_EdgeShade'),
    );
    // Sin días pasados, al abrir solo queda por la derecha.
    expect(tester.getTopLeft(shade).dx, greaterThan(300));
    at.jumpTo(at.maxScrollExtent / 2);
    await settle(tester);
    expect(shade, findsNWidgets(2));
    at.jumpTo(at.maxScrollExtent);
    await settle(tester);
    expect(tester.getTopLeft(shade).dx, lessThan(100));
  });

  testWidgets('los días pasados se ven, dicen cuál son y no predicen', (
    tester,
  ) async {
    final lab = TestLab()..setSky(SkyKind.clear);
    final w = World(
      place: madrid,
      saved: lab
          .forecast(madrid, start)
          .renewed(
            fetchedAt: start,
            expiresAt: start.add(const Duration(hours: 1)),
          ),
    );
    await open(tester, w);
    // Se abre con ayer y hoy enteros, y anteayer asomando.
    final today = tester.getRect(find.text('Hoy 23'));
    expect(tester.getRect(find.text('Mar 22')).left, inInclusiveRange(16, 60));
    expect(tester.getRect(find.text('Lun 21')).right, greaterThan(0));
    expect(find.text('Sin lluvia prevista'), findsOneWidget);
    // Lo que solo asoma, al tocarlo entra entero.
    await tester.tapAt(Offset(20, today.center.dy));
    await settle(tester);
    expect(tester.getRect(find.text('Lun 21')).left, greaterThan(16));
    await tapText(tester, 'Mar 22');
    expect(find.textContaining('ayer'), findsOneWidget);
    expect(find.text('Sin lluvia'), findsOneWidget);
    expect(find.text('Lluvia'), findsNothing);
    await tapText(tester, 'Mié 16');
    expect(find.textContaining('miércoles 16'), findsOneWidget);
    expectNoCuts(tester);
    // Pasa el tiempo y sigue ahí: se ha elegido a propósito.
    await tester.pump(const Duration(minutes: 2));
    await tester.pump();
    expect(find.textContaining('miércoles 16'), findsOneWidget);
    await tapText(tester, 'Ahora');
    expect(find.text('18:30 hoy'), findsOneWidget);
    expect(tester.getRect(find.text('Hoy 23')).left, closeTo(today.left, 1));
  });

  testWidgets('la luna se ve siempre y abre su calendario', (tester) async {
    await open(tester, World(place: madrid));
    await tapText(tester, 'Luna');
    expect(find.text('Próximos cambios'), findsOneWidget);
    for (final name in [
      'Luna nueva',
      'Cuarto creciente',
      'Luna llena',
      'Cuarto menguante',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expectNoCuts(tester);
    // Tocar un cambio lo enseña arriba, con su hora.
    await tapText(tester, 'Luna llena');
    expect(
      find.textContaining(RegExp(r'^Luna llena, \d\d:\d\d$')),
      findsOneWidget,
    );
    final month = find.textContaining(RegExp(r'^\S+ de 20\d\d$'));
    final before = tester.widget<Text>(month).data;
    await tester.tap(find.bySemanticsLabel('Mes siguiente'));
    await tester.pump();
    expect(tester.widget<Text>(month).data, isNot(before));
  });

  testWidgets('los datos van por grupos y solo los que importan', (
    tester,
  ) async {
    await open(tester, World(place: madrid));
    expect(find.text('Tiempo'), findsOneWidget);
    expect(find.text('Sol y luna'), findsOneWidget);
    expect(find.text('Luna'), findsOneWidget);
    expect(find.text('Nubes'), findsOneWidget);
    // La respuesta de muestra no trae la temperatura del suelo: solo cómo está.
    expect(find.text('Suelo'), findsOneWidget);
    for (final name in ['Olas', 'Nieve', 'Visibilidad', 'Presión']) {
      expect(find.text(name), findsNothing, reason: name);
    }
    await tester.pumpWidget(const SizedBox());
    final body =
        jsonDecode(World._read('open_meteo_madrid')) as Map<String, dynamic>;
    final hourly = body['hourly'] as Map<String, dynamic>,
        n = (hourly['time'] as List).length;
    hourly.addAll({
      'wind_direction_10m': List.filled(n, 315),
      'visibility': List.filled(n, 400),
      'pressure_msl': List.filled(n, 1021.4),
      'snow_depth': List.filled(n, .12),
      'soil_temperature_0cm': List.filled(n, -1.2),
    });
    final daily = body['daily'] as Map<String, dynamic>;
    daily['sunshine_duration'] = List.filled(
      (daily['time'] as List).length,
      27000,
    );
    final f = OpenMeteoApi.parse(jsonEncode(body), madrid, start);
    const sea = SeaPoint(wave: 1.24, temp: 15.2);
    final handle = tester.ensureSemantics();
    await open(
      tester,
      World(
        place: madrid,
        saved: f.withSea({for (final h in f.hours) h.timeUtc: sea}),
      )..units.saved = const Units(),
    );
    for (final value in [
      '1,2 m',
      'nieve 12 cm',
      '0,4 km',
      '1021 hPa',
      '7,5 h',
    ]) {
      expect(
        find.text(value, findRichText: true),
        findsOneWidget,
        reason: value,
      );
    }
    // Nueve en tres filas alineadas.
    double left(String s) => tester.getTopLeft(find.text(s)).dx;
    for (final column in const [
      ['Sensación', 'Viento', 'Nubes'],
      ['Lluvia', 'Rachas', 'Visibilidad'],
      ['Cantidad', 'Humedad', 'Suelo'],
    ]) {
      expect({for (final name in column) left(name)}, hasLength(1));
    }
    expect(find.bySemanticsLabel(RegExp('del noroeste')), findsOneWidget);
    expect(find.textContaining('Copernicus Marine'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('el suelo dice sus grados y cómo está', (tester) async {
    final body =
        jsonDecode(World._read('open_meteo_madrid')) as Map<String, dynamic>;
    final hourly = body['hourly'] as Map<String, dynamic>,
        n = (hourly['time'] as List).length;
    hourly.addAll({
      'temperature_2m': List.filled(n, 1.0),
      'relative_humidity_2m': List.filled(n, 90),
      'precipitation': List.filled(n, 0),
      'soil_temperature_0cm': List.filled(n, -3.0),
    });
    final f = OpenMeteoApi.parse(jsonEncode(body), madrid, start);
    await open(tester, World(place: madrid, saved: f));
    expect(find.text('escarcha'), findsOneWidget);
    expectNoCuts(tester);
  });

  testWidgets('los widgets se añaden desde la app', (tester) async {
    final w = World(place: madrid);
    await open(tester, w);
    await tapText(tester, 'Widgets');
    await tester.ensureVisible(find.text('Añadir').first);
    await tester.tap(find.text('Añadir').first);
    await settle(tester);
    expect(w.pinner.added, [HomeWidget.weather]);
    expect(find.textContaining('No he podido'), findsNothing);
    w.pinner.works = false;
    await tester.ensureVisible(find.text('Añadir').first);
    await tester.tap(find.text('Añadir').first);
    await settle(tester);
    expect(find.textContaining('No he podido'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la ciudad de un widget puesto se cambia desde la app', (
    tester,
  ) async {
    final w = World(place: madrid)
      // Aunque la pantalla de inicio no deje añadirlos.
      ..pinner.can = false
      ..pinner.there = const [
        (id: 7, widget: HomeWidget.clock, city: 'Altea'),
        (id: 9, widget: HomeWidget.cat, city: null),
      ];
    await open(tester, w, textScale: 2);
    await tapText(tester, 'Widgets');
    expect(find.text('Cala, el gato: la de la app'), findsOneWidget);
    expectNoCuts(tester);
    await tapText(tester, 'Con reloj: Altea');
    expect(w.pinner.choosing, [7]);
    final before = w.publisher.published.length;
    w.pinner.there = const [(id: 7, widget: HomeWidget.clock, city: 'Lugo')];
    for (final s in const [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
    expect(find.text('Con reloj: Lugo'), findsOneWidget);
    expect(w.publisher.published.length, greaterThan(before));
    expect(w.widgetCities.previews, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  for (final (screen, text) in const [
    (AppScreen.search, 'Cerrar'),
    (AppScreen.widgets, 'Cada uno, su ciudad'),
    (AppScreen.wallpaper, 'Que cambie solo'),
  ]) {
    testWidgets('el acceso rápido «${screen.name}» abre lo suyo', (
      tester,
    ) async {
      final w = World(place: madrid)..link.touched = screen;
      w.wallpaper.can = (width: 1080, height: 2400, cell: 5, live: true);
      await open(tester, w);
      await settle(tester);
      expect(find.text(text), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sin ciudad, el acceso al fondo se queda en la portada', (
    tester,
  ) async {
    final w = World()..link.touched = AppScreen.wallpaper;
    await open(tester, w);
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    expect(find.text('El tiempo de tu ciudad'), findsOneWidget);
    expect(find.text('Que cambie solo'), findsNothing);
  });

  testWidgets('sin permiso de la pantalla de inicio no hay botón', (
    tester,
  ) async {
    final w = World(place: madrid)..pinner.can = false;
    await open(tester, w);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Widgets'), findsNothing);
  });

  testWidgets('avisa de una versión nueva, la baja y la instala', (
    tester,
  ) async {
    final up = FakeUpdater();
    final w = World(place: madrid)..updater = up;
    await open(tester, w);
    expect(find.text('Hay una versión nueva: 2.0.0'), findsOneWidget);
    // Nada se descarga sin pedirlo.
    expect(up.done, ['latest']);
    await tapText(tester, 'Actualizar');
    expect(find.text('Descargando la 2.0.0: 42 %'), findsOneWidget);
    up.going = (version: '2.0.0', state: 'ready', progress: null);
    await settle(tester);
    await settle(tester);
    expect(up.done, isNot(contains('install')));
    await tapText(tester, 'Instalar');
    expect(up.done.last, 'install');
    // Al abrir otra vez no se baja de nuevo.
    await tester.pumpWidget(const SizedBox());
    await open(tester, w);
    expect(find.text('Instalar'), findsOneWidget);
    // «Ahora no» la aparta hasta que se busque a mano.
    await tester.tap(find.byTooltip('Ahora no'));
    await settle(tester);
    expect(find.text('Instalar'), findsNothing);
    await tapText(tester, 'Fuentes y privacidad');
    await tester.ensureVisible(find.text('Buscar actualizaciones'));
    await settle(tester);
    await tapText(tester, 'Buscar actualizaciones');
    expect(find.text('Instalar'), findsOneWidget);
  });

  testWidgets('tirar abre la fila de actualizar, y dice cómo ha ido', (
    tester,
  ) async {
    await open(tester, World(place: madrid, saved: saved()));
    final finger = await tester.startGesture(const Offset(200, 300));
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(find.text('Tira para actualizar'), findsOneWidget);
    await finger.moveBy(const Offset(0, 200));
    await tester.pump();
    expect(find.text('Suelta para actualizar'), findsOneWidget);
    await finger.up();
    await settle(tester);
    expect(find.textContaining('Suelta para'), findsNothing);
    expect(find.textContaining('Actualizado a las'), findsWidgets);
    expect(find.byType(SnackBar), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.byType(RefreshStrip), findsOneWidget);
    expect(tester.getSize(find.byType(RefreshStrip)).height, 0);
  });

  testWidgets('tirar otra vez mientras actualiza no deja la fila abierta', (
    tester,
  ) async {
    final w = World(place: madrid, saved: saved());
    await open(tester, w);
    w.delay = const Duration(milliseconds: 600);
    // Con los datos recientes no se pide nada y acabaría al momento.
    w.now = w.now.add(const Duration(hours: 2));
    final first = await tester.startGesture(const Offset(200, 300));
    await first.moveBy(const Offset(0, 30));
    await first.moveBy(const Offset(0, 60));
    await tester.pump();
    await first.moveBy(const Offset(0, 240));
    await tester.pump();
    await first.up();
    bool busy() => tester.widget<RefreshStrip>(find.byType(RefreshStrip)).busy;
    for (var i = 0; i < 20 && !busy(); i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(busy(), isTrue);
    // La actualización acaba con el dedo otra vez tirando.
    final second = await tester.startGesture(const Offset(200, 300));
    await second.moveBy(const Offset(0, 30));
    for (var i = 0; i < 20; i++) {
      await second.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(busy(), isFalse);
    await second.up();
    await settle(tester);
    expect(find.textContaining('Suelta para'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('la descarga espera sin conexión y se puede cancelar', (
    tester,
  ) async {
    final up = FakeUpdater();
    final w = World(place: madrid)..updater = up;
    await open(tester, w);
    await tapText(tester, 'Actualizar');
    up.going = (version: '2.0.0', state: 'waiting', progress: .42);
    await settle(tester);
    await settle(tester);
    expect(find.textContaining('espera a que vuelva'), findsOneWidget);
    CatPace pace() => tester.widget<CatProgress>(find.byType(CatProgress)).pace;
    expect(pace(), CatPace.sitting);
    // Al cancelar se borra enseguida, y el gato se cae antes de irse.
    await tester.ensureVisible(find.text('Cancelar'));
    await tester.tap(find.text('Cancelar'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(up.going, isNull);
    expect(pace(), CatPace.falling);
    expect(find.text('Descarga cancelada'), findsOneWidget);
    await settle(tester);
    expect(find.byType(CatProgress), findsNothing);
    expect(find.text('Actualizar'), findsOneWidget);
    // Y no vuelve a mirar una descarga que ya no existe.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Actualizar'), findsOneWidget);
    // Lo mismo si la descarga venía de otra vez.
    await tapText(tester, 'Actualizar');
    await tester.pumpWidget(const SizedBox());
    await open(tester, w);
    await tapText(tester, 'Cancelar');
    expect(up.going, isNull);
    expect(find.text('Actualizar'), findsOneWidget);
  });

  testWidgets('el aviso cabe con letra grande y sin animaciones', (
    tester,
  ) async {
    final up = FakeUpdater();
    await open(
      tester,
      World(place: madrid)..updater = up,
      textScale: 2,
      still: true,
      size: const Size(360, 740),
    );
    expectNoCuts(tester);
    await tapText(tester, 'Actualizar');
    expectNoCuts(tester);
    await tapText(tester, 'Cancelar');
    // Sin caída: vuelve al momento.
    expect(find.byType(CatProgress), findsNothing);
    expect(find.text('Actualizar'), findsOneWidget);
  });

  testWidgets('sin versión nueva o sin red, no molesta', (tester) async {
    final up = FakeUpdater()..broken = true;
    await open(tester, World(place: madrid)..updater = up);
    expect(find.text('Actualizar'), findsNothing);
    await tapText(tester, 'Fuentes y privacidad');
    expect(find.textContaining('No he podido mirar'), findsOneWidget);
    up
      ..broken = false
      ..release = (version: '1.4.0', url: 'u', sha256: 's');
    await tester.ensureVisible(find.text('Buscar actualizaciones'));
    await settle(tester);
    await tapText(tester, 'Buscar actualizaciones');
    expect(find.text('Es la más nueva.'), findsOneWidget);
  });

  testWidgets('en la versión de Play no hay actualizador', (tester) async {
    await open(tester, World(place: madrid));
    await tapText(tester, 'Fuentes y privacidad');
    expect(find.text('Buscar actualizaciones'), findsNothing);
    expect(find.textContaining('GitHub recibe'), findsNothing);
    // El código sí se enlaza, en su propio apartado.
    expect(find.text('Código fuente'), findsOneWidget);
    expect(find.text('Ver el código'), findsOneWidget);
  });

  testWidgets('el sonido empieza apagado, se enciende y se recuerda', (
    tester,
  ) async {
    final w = World(place: madrid, saved: saved());
    await open(tester, w);
    expect(w.sounds.mix, isEmpty);
    await tester.tap(find.byType(SoundButton));
    await settle(tester);
    expect(w.sounds.mix, contains(SoundLayer.waves));
    expect(w.sounds.volume, 1);
    expect(w.soundStore.on, isTrue);
    await tester.tap(find.byType(SoundButton));
    await settle(tester);
    expect(w.sounds.mix, isEmpty);
    expect(w.soundStore.on, isFalse);
  });

  testWidgets('sin ciudad no hay sonido ni botón', (tester) async {
    final w = World()..soundStore.on = true;
    await open(tester, w);
    expect(find.byType(SoundButton), findsNothing);
    expect(w.sounds.mix, isEmpty);
  });

  testWidgets('el panel de @TEST usa las unidades elegidas', (tester) async {
    final w = World(place: madrid, saved: saved());
    w.units.saved = const Units(
      temperature: TemperatureUnit.fahrenheit,
      wind: WindUnit.mph,
      rain: RainUnit.inch,
    );
    await open(tester, w);
    await tapText(tester, 'Buscar');
    await tester.enterText(find.byType(TextField), '@test');
    await settle(tester);
    void expectUnits() {
      expect(find.textContaining(RegExp(r'Temperatura media: .*°F')), findsOne);
      expect(find.textContaining(RegExp(r'Viento: .* mph')), findsOne);
      expect(
        find.textContaining(RegExp(r'Lluvia, si llueve: .* in')),
        findsOne,
      );
    }

    expectUnits();
    // Las mismas al empezar de nuevo.
    await tapText(tester, 'Primera vez');
    await tapText(tester, 'Con ciudad');
    expectUnits();
  });

  testWidgets('@TEST abre el modo tester sin tocar lo guardado', (
    tester,
  ) async {
    final w = World(place: madrid, saved: saved());
    await open(tester, w);
    final before = (w.requests, w.store.names.toString());
    await tapText(tester, 'Buscar');
    await tester.enterText(find.byType(TextField), '@TES');
    await settle(tester);
    await tester.enterText(find.byType(TextField), '@test');
    await settle(tester);
    expect(find.byType(TesterScreen), findsOneWidget);
    expect(find.text('TEST'), findsOneWidget);
    // Un cielo, un fallo, la primera vez y el recorrido.
    await tapText(tester, 'Nieve');
    // El botón y el cielo; en el suelo, cuánta hay.
    expect(find.text('Nieve'), findsNWidgets(2));
    expect(
      find.textContaining(RegExp(r'^nieve \d'), findRichText: true),
      findsOne,
    );
    await tapText(tester, 'Sin conexión');
    expect(find.textContaining('Sin conexión. Datos de'), findsOneWidget);
    await tapText(tester, 'No hay nada guardado');
    await tapText(tester, 'Con ciudad');
    expect(find.text('Sin datos'), findsOneWidget);
    await tapText(tester, 'Bien');
    await tapText(tester, 'Primera vez');
    expect(find.text('Buscar ciudad'), findsOneWidget);
    await tapText(tester, 'Con ciudad');
    await tester.tap(find.text('Recorrido'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    }
    await tapText(tester, 'Enviar al widget y al icono');
    expect(w.publisher.published.last.place.name, 'TEST');
    await tapText(tester, 'Salir');
    expect(find.byType(TesterScreen), findsNothing);
    expect(find.text('Madrid'), findsOneWidget);
    // Las letras sueltas tampoco se han buscado en internet.
    expect((w.requests, w.store.names.toString()), before);
  });

  testWidgets('en inglés cabe todo y no queda nada en español', (tester) async {
    addTearDown(() => tr = const Strings('es'));
    for (final (size, scale) in const [
      (Size(411, 914), 1.0),
      (Size(360, 640), 1.0),
      (Size(360, 640), 2.0),
    ]) {
      await tester.pumpWidget(const SizedBox());
      // Sin inglés ni español en el móvil: inglés.
      await open(
        tester,
        World(place: madrid, saved: saved()),
        size: size,
        textScale: scale,
        locales: const [Locale('fr', 'FR')],
      );
      expect(find.text('Today 23'), findsOneWidget);
      expect(find.text('Feels like'), findsOneWidget);
      expect(find.text('Made by $authorName'), findsOneWidget);
      expectNoCuts(tester);
      expectAllEnglish(tester);
      await tapText(tester, 'Sources and privacy');
      expect(find.text('Made by $authorName'), findsOneWidget);
      expectAllEnglish(tester);
    }
  });

  testWidgets('los botones del pie son iguales y van bajo «Más»', (
    tester,
  ) async {
    await open(tester, World(place: madrid, saved: saved()));
    final tiles = [
      for (final e in find.byType(PixelTile).evaluate())
        tester.getRect(find.byWidget(e.widget)),
    ];
    expect(tiles.length, greaterThan(1));
    expect(tiles, hasLength(3));
    for (final r in tiles) {
      expect(r.size, tiles.first.size);
      expect(r.top, tiles.first.top);
    }
    expect(tester.getRect(find.text('Más')).bottom, lessThan(tiles.first.top));
    expect(
      tester.getRect(find.textContaining('Hecho por')).top,
      greaterThan(tiles.last.bottom),
    );
  });

  testWidgets('cambiar el idioma del móvil cambia los textos', (tester) async {
    await open(tester, World(place: madrid, saved: saved()));
    expect(find.text('Hecho por $authorName'), findsOneWidget);
    // La versión y, debajo, la firma; enfrente y a la misma altura, el café.
    final version = tester.getRect(find.text('Versión 1.2.3'));
    final author = tester.getRect(find.text('Hecho por $authorName'));
    final coffee = tester.getRect(find.text('Un café\npara Cala'));
    expect(version.left, author.left);
    expect(version.bottom, author.top);
    expect(coffee.left, greaterThan(author.right));
    expect(coffee.top, moreOrLessEquals(version.top, epsilon: 1));
    expect(coffee.bottom, moreOrLessEquals(author.bottom, epsilon: 1));
    await tapText(tester, 'Buscar');
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    await settle(tester);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Madrid'), findsOneWidget);
    expectAllEnglish(tester);
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'MX')];
    await settle(tester);
    expect(find.text('Buscar'), findsOneWidget);
  });
}

/// Busca letras y palabras que solo pueden ser españolas.
void expectAllEnglish(WidgetTester tester) {
  final spanish = RegExp(
    r'[áéíóúñ¿¡«]|\b(de|la|el|tu|y|con|hoy)\b',
    caseSensitive: false,
  );
  for (final p in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText),
  )) {
    expect(p.text.toPlainText(), isNot(matches(spanish)));
  }
}
