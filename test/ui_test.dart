import 'dart:io';

import 'package:cala/app.dart';
import 'package:cala/core/weather_failure.dart';
import 'package:cala/data/geocoding_api.dart';
import 'package:cala/data/location_service.dart';
import 'package:cala/data/met_norway_api.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/place_store.dart';
import 'package:cala/data/weather_cache.dart';
import 'package:cala/data/weather_repository.dart';
import 'package:cala/data/widget_publisher.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/scene/pixel_scene.dart';
import 'package:cala/ui/home/hour_bars.dart';
import 'package:cala/ui/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

final madrid = Place(
  name: 'Madrid',
  lat: 40.42,
  lon: -3.7,
  timezone: 'Europe/Madrid',
);
final start = DateTime.utc(2026, 12, 23, 17, 30);

class FakeStore implements PlaceStore {
  FakeStore(this.place);
  Place? place;
  @override
  Future<Place?> read() async => place;
  @override
  Future<void> write(Place p) async => place = p;
}

class FakeCache implements WeatherCache {
  FakeCache(this.forecast);
  Forecast? forecast;
  @override
  Future<Forecast?> read() async => forecast;
  @override
  Future<void> write(Forecast f) async => forecast = f;
}

class FakeLocation implements LocationService {
  LocationFailure? failure;
  int asked = 0;
  bool openedApp = false, openedLocation = false;
  @override
  Future<Place> locate() async {
    asked++;
    if (failure case final f?) throw f;
    return madrid;
  }

  @override
  Future<void> openAppSettings() async => openedApp = true;
  @override
  Future<void> openLocationSettings() async => openedLocation = true;
}

class FakePublisher implements WidgetPublisher {
  final published = <Forecast>[];
  @override
  Future<void> publish(Forecast f) async => published.add(f);
}

class World {
  World({Place? place, Forecast? saved})
    : store = FakeStore(place),
      cache = FakeCache(saved);

  final FakeStore store;
  final FakeCache cache;
  final location = FakeLocation();
  final publisher = FakePublisher();
  DateTime now = start;
  WeatherFailure? down;
  int requests = 0;

  static String _read(String name) =>
      File('test/data/$name.json').readAsStringSync();

  late final _client = MockClient((r) async {
    requests++;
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
      widgetPublisherProvider.overrideWithValue(publisher),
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
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> open(
  WidgetTester tester,
  World w, {
  double textScale = 1,
  bool still = false,
  Size size = const Size(411, 914),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  if (still) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(w.app());
  await settle(tester);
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
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await settle(tester);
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
    expect(find.text('18:00 hoy'), findsOneWidget);
    expect(find.text('Ahora'), findsNothing);
    expect(find.text('08:35'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Mar'), findsOneWidget);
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
    await tapText(tester, 'Vie');
    expect(find.text('03:00 viernes'), findsOneWidget);
    final moved = tester.getRect(find.byType(HourBars));
    await tester.dragFrom(
      Offset(moved.left + 60, moved.top + 40),
      Offset(bars.width - 65, 0),
    );
    await settle(tester);
    expect(find.text('23:00 viernes'), findsOneWidget);
    await tapText(tester, 'Ahora');
    expect(find.text('18:00 hoy'), findsOneWidget);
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
    expect(find.text('18:00 hoy'), findsOneWidget);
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
    await tapText(tester, 'Jue');
    expect(find.text('Ver el día'), findsOneWidget);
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
    expect(find.text('19:00 hoy'), findsOneWidget);
  });

  testWidgets('sin conexión con datos guardados', (tester) async {
    final w = World(place: madrid, saved: saved())
      ..down = WeatherFailure.offline;
    await open(tester, w);
    expect(find.textContaining('Sin conexión. Datos de las'), findsOneWidget);
    expect(find.text('18:00 hoy'), findsOneWidget);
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
    expect(find.text('18:00 hoy'), findsOneWidget);
    expect(w.store.place?.name, 'Madrid');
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

  testWidgets('sin animaciones no hay Ver el día', (tester) async {
    await open(tester, World(place: madrid), still: true);
    expect(find.text('Ver el día'), findsNothing);
    expect(find.text('18:00 hoy'), findsOneWidget);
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
}
