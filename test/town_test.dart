import 'package:cala/domain/landscape.dart';
import 'package:cala/scene/painters/land_painter.dart';
import 'package:cala/scene/painters/land_plan.dart';
import 'package:cala/scene/scenery.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:cala/domain/feast.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('todas las ciudades admiten los adornos de cualquier fiesta', () {
    final engine = SceneEngine(108, 100);
    for (final t in Town.values) {
      for (final f in Feast.values) {
        paintSnapshot(
          engine,
          SceneParams(
            hour: 21,
            sky: SkyKind.clear,
            cloud: 0,
            windKmh: 5,
            sunrise: 7,
            sunset: 19,
            moonPhase: .5,
            celsius: 15,
            feelsLike: 15,
            feast: f,
            land: Landscape(LandKind.city, size: 4, coast: true, town: t),
          ),
        );
      }
    }
  });

  test('ninguna casa de la ladera queda en el aire', () {
    final noise = Scenery().noise;
    for (final (w, h) in const [
      (150, 64),
      (110, 130),
      (216, 278),
      (411, 300),
    ]) {
      for (final kind in LandKind.values) {
        // El muelle de la ciudad es llano, y las de detrás van más arriba a propósito.
        if (kind == LandKind.city) continue;
        final b = ToneBuffer(w, h, land: Landscape(kind, size: 2));
        for (final ((at, drop, wide, _, _), _) in housesOf(b.land)) {
          final x = at * b.span, size = wide * b.unit;
          final base = houseBase(b, noise, x, size, drop);
          for (var i = 0.0; i <= size; i++) {
            expect(
              ground(b, noise, x + i),
              lessThanOrEqualTo(base),
              reason: '${kind.name}, $w×$h, casa en $at',
            );
          }
        }
      }
    }
  });

  test('la muralla no tapa ninguna casa', () {
    final noise = Scenery().noise;
    for (final kind in LandKind.values) {
      if (!isCitadel(Landscape(kind, size: 2))) continue;
      final town = Landscape(kind, coast: kind == LandKind.cove);
      final walled = town.dressed(size: 2);
      final a = landRelief(ToneBuffer(216, 278, land: town), noise);
      final c = landRelief(ToneBuffer(216, 278, land: walled), noise);
      var wall = 0;
      for (var i = 0; i < a.tones.length; i++) {
        if (a.tones[i] != c.tones[i]) wall++;
      }
      expect(wall, greaterThan(200), reason: '${kind.name} sin muralla');
      for (final ((at, drop, w, h, _), _) in housesOf(walled)) {
        final x = (at * a.span).round(),
            base = houseBase(a, noise, at * a.span, w * a.unit, drop).round();
        for (var y = base - (h * a.unit).round(); y < base - 1; y++) {
          for (var i = x; i < x + w * a.unit; i++) {
            final p = y * a.width + i;
            expect(c.tones[p], a.tones[p], reason: '${kind.name}, casa en $at');
          }
        }
      }
    }
  });

  test('cada ciudad con fondo propio se reconoce en su centro y no fuera', () {
    for (final t in Town.values) {
      expect(Town.at(t.lat, t.lon), t);
      expect(Town.at(t.lat + t.reach / 111.2 + .02, t.lon), isNull);
      expect(
        housesOf(Landscape(LandKind.city, town: t)).any((h) => h.$2),
        isTrue,
        reason: '${t.name} sin casas en los widgets',
      );
    }
    // Vecinas con nombre propio, que no son la de al lado.
    for (final (name, lat, lon) in const [
      ('Almada', 38.679, -9.157),
      ('Belén', 31.705, 35.202),
      ('Sharjah', 25.346, 55.421),
      ('Osaka', 34.694, 135.502),
      ('Badalona', 41.450, 2.247),
      ('Shenzhen', 22.543, 114.058),
      ('Potsdam', 52.391, 13.064),
      ('Oakland', 37.804, -122.271),
      ('Dos Hermanas', 37.283, -5.922),
      ('Malmö', 55.605, 13.0),
      ('Alexandria', 38.805, -77.047),
      ('Mödling', 48.085, 16.283),
      ('Incheon', 37.456, 126.705),
      ('Bhaktapur', 27.672, 85.428),
    ]) {
      expect(Town.at(lat, lon), isNull, reason: name);
    }
  });
}
