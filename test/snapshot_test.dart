import 'package:cala/domain/feast.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 216, _h = 234;

SceneParams _scene(
  SkyKind sky, {
  double hour = 13,
  double celsius = 16,
  double cloud = 95,
  double? aqi,
  int? pollen,
  Feast? feast,
}) => SceneParams(
  hour: hour,
  sky: sky,
  cloud: cloud,
  windKmh: 8,
  sunrise: 7.5,
  sunset: 18.5,
  moonPhase: .4,
  celsius: celsius,
  feelsLike: celsius,
  gustKmh: 10,
  windFrom: 270,
  aqi: aqi,
  pollen: pollen,
  feast: feast,
);

/// Puntos distintos entre la imagen de compartir y la misma escena con otro dibujo.
int _different(
  List<int> a,
  List<int> b, {
  required bool Function(int, int) at,
}) {
  var n = 0;
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      if (at(x, y) && a[y * _w + x] != b[y * _w + x]) n++;
    }
  }
  return n;
}

void main() {
  test('al compartir sale Cala con lo que lleva según el tiempo', () {
    for (final (name, scene) in [
      ('paraguas', _scene(SkyKind.rain)),
      ('susto', _scene(SkyKind.storm)),
      ('muñeco y bufanda', _scene(SkyKind.snow, celsius: -3)),
      ('calor', _scene(SkyKind.clear, celsius: 39, cloud: 0)),
      ('mascarilla', _scene(SkyKind.partly, cloud: 40, aqi: 130)),
      ('mariposa', _scene(SkyKind.clear, celsius: 21, cloud: 5)),
      ('estornudo', _scene(SkyKind.partly, cloud: 60, pollen: 3)),
    ]) {
      final shared = SceneEngine(_w, _h), plain = SceneEngine(_w, _h);
      paintSnapshot(shared, scene);
      final state = SceneState()..advance(scene, snap: true);
      // Sin nada propio del gato, en el mismo instante.
      plain.render(state, snapshotMoment(state), motes: true);
      final n = _different(
        shared.pixels,
        plain.pixels,
        at: (x, y) => x > 110 && y > 165,
      );
      expect(n + shared.details.length, greaterThan(20), reason: name);
    }
  });

  test('el rayo, los fuegos y la estrella fugaz salen sin que los tapen', () {
    // Donde no hay letras ni grados.
    bool sky(int x, int y) => y < 140 && (x > 100 || y > 98) && x < 200;
    for (final (name, scene, other) in [
      (
        'fuegos',
        _scene(SkyKind.clear, hour: 23.5, cloud: 5, feast: Feast.newYearEve),
        _scene(SkyKind.clear, hour: 23.5, cloud: 5),
      ),
      (
        'fugaz',
        _scene(SkyKind.clear, hour: 23, cloud: 5, feast: Feast.perseids),
        _scene(SkyKind.clear, hour: 23, cloud: 5),
      ),
    ]) {
      final a = SceneEngine(_w, _h), b = SceneEngine(_w, _h);
      final state = SceneState()..advance(scene, snap: true);
      final when = snapshotMoment(state);
      paintSnapshot(a, scene);
      b.render(SceneState()..advance(other, snap: true), when, motes: true);
      expect(
        _different(a.pixels, b.pixels, at: sky),
        greaterThan(12),
        reason: name,
      );
    }
    // El rayo dura un instante cada siete segundos.
    final storm = SceneState()..advance(_scene(SkyKind.storm), snap: true);
    expect(snapshotMoment(storm) % 7, lessThan(.22));
  });
}
