import 'dart:io';
import 'dart:typed_data';

import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/data/wallpaper_look.dart';
import 'package:cala/domain/feast.dart';
import 'package:cala/domain/landscape.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/scene_mapping.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_colors.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/snapshot.dart';
import 'package:cala/scene/wallpaper_motion.dart';
import 'package:cala/ui/wallpaper/paint_worker.dart';
import 'package:cala/wallpaper.dart';
import 'package:flutter_test/flutter_test.dart';

const _scene = SceneParams(
  hour: 21,
  sky: SkyKind.rain,
  cloud: 88.5,
  windKmh: 31,
  windFrom: 210,
  gustKmh: 50,
  sunrise: 7.2,
  sunset: 19.4,
  moonPhase: .25,
  celsius: 9,
  feelsLike: 6,
  humidity: 80,
  rainProbability: 90,
  rainMm: 1.4,
  uv: 0,
  aqi: 40,
  pollen: 2,
  wave: 1.5,
  feast: Feast.sanJuan,
  feastDay: 2,
  land: Landscape(
    LandKind.rice,
    size: 2,
    height: 0,
    style: LandStyle.east,
    season: Season.autumn,
    shore: -1,
    green: 1,
  ),
);

void main() {
  test('la escena propia se guarda entera y vuelve igual', () async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    final store = WallpaperLookStore(() async => folder);
    expect(await store.read(), WallpaperLookStore.none);
    await store.write((moving: true, own: _scene, linked: null), Uint8List(3));
    expect(await store.read(), (moving: true, own: _scene, linked: null));
    expect(File('${folder.path}/wallpaper_own.png').lengthSync(), 3);
    // El que cambia solo no arrastra la escena de antes.
    await store.write((moving: true, own: null, linked: null));
    expect(await store.read(), (moving: true, own: null, linked: null));
    for (final decor in <(Feast?,)?>[null, (null,), (Feast.halloween,)]) {
      final look = (
        moving: false,
        own: null,
        linked: (
          land: LandscapeChoice.rice,
          people: 2,
          season: Season.autumn,
          decor: decor,
        ),
      );
      await store.write(look);
      expect(await store.read(), look);
    }
    File('${folder.path}/wallpaper.json').writeAsStringSync('{"moving":');
    expect(await store.read(), WallpaperLookStore.none);
  });

  test('se mueve, y cambia de hora poco a poco', () {
    final motion = WallpaperMotion(108, 240);
    // Reutiliza los puntos: hay que quedarse con una copia.
    Uint32List next() => Uint32List.fromList(motion.step(_scene, .125).pixels);
    final a = next(), b = next();
    int apart(Uint32List x, Uint32List y) {
      var n = 0;
      for (var i = 0; i < x.length; i++) {
        if (x[i] != y[i]) n++;
      }
      return n;
    }

    expect(a.length, 108 * 240);
    expect(apart(a, b), greaterThan(0));
    expect(apart(a, b), lessThan(108 * 240 ~/ 3));
  });

  test('la imagen viaja con sus colores y detalles', () {
    final frame = WallpaperMotion(108, 240).step(_scene, .125);
    // Una más larga antes: no puede quedar nada de ella.
    packFrame(WallpaperMotion(120, 260).step(_scene, .125));
    final data = Int32List.sublistView(packFrame(frame));
    final n = frame.details.length;
    expect(data[0], n);
    expect(data[1] & 0xffffffff, frame.colors.argb.first & 0xffffffff);
    expect(data.length, 6 + n * 5 + 108 * 240);
    expect(data.last & 0xffffffff, frame.pixels.last);
  });

  test('las vistas previas salen de otro isolate, iguales que aquí', () async {
    final worker = PaintWorker();
    addTearDown(worker.close);
    const info = (width: 1080, height: 2400, cell: 10, live: true);
    Uint32List here(SceneParams scene) {
      final engine = SceneEngine(108, wallpaperRows(240));
      final colors = SceneColors(paintSnapshot(engine, scene));
      return wallpaperPixels(engine, 240, colors);
    }

    final other = dreamScene(_scene, hour: 12, sky: SkyKind.clear);
    // Con lo ya dibujado de la anterior, también al volver a ella.
    for (final scene in [_scene, other, _scene]) {
      final p = await worker.still(scene, info);
      expect((p.width, p.height), (108, 240));
      expect(p.pixels, orderedEquals(here(scene)));
    }
    final small = SceneEngine(86, 72);
    paintSnapshot(small, other);
    final thumb = await worker.small(other, 86, 72);
    expect(thumb.pixels, orderedEquals(small.pixels));
    // En movimiento: la segunda ya es otra, y con 0 se empieza de nuevo.
    final a = await worker.next(_scene, info, 0);
    final b = await worker.next(_scene, info, .062);
    final c = await worker.next(_scene, info, 0);
    expect(b.pixels, isNot(orderedEquals(a.pixels)));
    expect(c.pixels, orderedEquals(a.pixels));
  });

  test('elige la hora de ahora y, pasada la previsión, una igual', () {
    final f = OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      DateTime.utc(2026, 12, 23, 17, 30),
    );
    (SceneParams?, DateTime) at(DateTime t) =>
        sceneAt(f, t, festive: true, landscape: LandscapeChoice.auto);
    final (now, until) = at(DateTime.utc(2026, 12, 23, 17, 40));
    expect(now!.hour, 18);
    expect(now.temperature, isNull);
    expect(until, DateTime.utc(2026, 12, 23, 18));
    // Con otro paisaje, la hora y el tiempo siguen siendo los de verdad.
    final (other, end) = sceneAt(
      f,
      DateTime.utc(2026, 12, 23, 17, 40),
      festive: true,
      landscape: LandscapeChoice.auto,
      design: (
        land: LandscapeChoice.vineyard,
        people: 2,
        season: Season.autumn,
        decor: (null,),
      ),
    );
    expect(end, until);
    expect(other!.land.kind, LandKind.vineyard);
    expect((other.land.size, other.land.season), (2, Season.autumn));
    expect(now.feast, isNotNull);
    expect(other.feast, isNull);
    expect(
      (other.hour, other.sky, other.celsius, other.moonPhase, other.sunset),
      (now.hour, now.sky, now.celsius, now.moonPhase, now.sunset),
    );
    final (later, _) = at(DateTime.utc(2027, 2, 1, 17, 40));
    expect(later!.hour, 18);
  });
}
