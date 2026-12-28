import 'dart:math' as math;

import 'package:cala/domain/feast.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter_test/flutter_test.dart';

SceneParams _at(SkyKind sky, double hour) => SceneParams(
  hour: hour,
  sky: sky,
  cloud: switch (sky) {
    SkyKind.clear => 0,
    SkyKind.partly => 45,
    SkyKind.fog => 60,
    _ => 100,
  },
  windKmh: 12,
  sunrise: 7.6,
  sunset: 18.4,
  moonPhase: .5,
);

const _w = 96, _h = 124, _block = 12;

/// Color medio de cada cuadrado de la imagen: así no cuenta la trama.
List<double> _blocks(SceneEngine e) {
  const across = _w ~/ _block, down = _h ~/ _block;
  final out = List.filled(across * down * 3, 0.0);
  for (var y = 0; y < down * _block; y++) {
    for (var x = 0; x < across * _block; x++) {
      final p = e.pixels[y * _w + x];
      final i = (y ~/ _block * across + x ~/ _block) * 3;
      out[i] += (p & 255) / (_block * _block);
      out[i + 1] += (p >> 8 & 255) / (_block * _block);
      out[i + 2] += (p >> 16 & 255) / (_block * _block);
    }
  }
  return out;
}

void main() {
  test('ningún cambio de cielo ni de hora da un salto', () {
    final engine = SceneEngine(_w, _h);
    var worst = 0.0, where = '';
    // El tiempo parado: solo se mueve lo que cambia de estado.
    void check(SceneParams from, SceneParams to, String name) {
      final state = SceneState()..advance(from, snap: true);
      engine.render(state, 4);
      var before = _blocks(engine);
      for (var i = 0; i < 40; i++) {
        state.advance(to);
        engine.render(state, 4);
        final now = _blocks(engine);
        for (var b = 0; b < now.length; b++) {
          final d = (now[b] - before[b]).abs();
          if (d <= worst) continue;
          (worst, where) = (d, '$name, imagen $i, zona ${b ~/ 3}');
        }
        before = now;
      }
    }

    for (final a in SkyKind.values) {
      for (final b in SkyKind.values) {
        for (final hour in [1.0, 8.0, 13.0, 18.0]) {
          check(_at(a, hour), _at(b, hour), '${a.name} → ${b.name}, $hour');
        }
      }
      for (var hour = 0.0; hour < 24; hour++) {
        check(
          _at(a, hour),
          _at(a, (hour + 1) % 24),
          '${a.name}, de $hour a la siguiente',
        );
      }
    }
    // De 0 a 255 y por imagen, 16 por segundo.
    printOnFailure('$worst: $where');
    expect(worst, lessThan(40));
  });

  test('de las 23 a las 0 no vuelve a pasar el día', () {
    final s = SceneState()..advance(_at(SkyKind.clear, 23), snap: true);
    for (var i = 0; i < 60; i++) {
      s.advance(_at(SkyKind.clear, 0));
      expect(s.night, 1);
    }
    expect(math.min(s.hour, 24 - s.hour), lessThan(.05));
  });

  test('cada cambio acaba llegando a su estado', () {
    final s = SceneState()..advance(_at(SkyKind.storm, 2), snap: true);
    for (var i = 0; i < 100; i++) {
      s.advance(_at(SkyKind.snow, 14));
    }
    expect(s.hour, closeTo(14.01, .01));
    for (final gone in [s.storm, s.rain, s.fog]) {
      expect(gone, closeTo(0, .01));
    }
    expect(s.snow, closeTo(1, .01));
  });

  test('cada dato trae su detalle, poco a poco', () {
    SceneParams at(
      double hour, {
      SkyKind sky = SkyKind.clear,
      double wind = 8,
      double? felt = 16,
      double? mm,
      double? gust,
      double? uv,
      double? humidity,
      double? celsius,
      double moon = .5,
      double? aqi,
      int? pollen,
    }) => SceneParams(
      hour: hour,
      sky: sky,
      cloud: 0,
      windKmh: wind,
      sunrise: 7.6,
      sunset: 18.4,
      moonPhase: moon,
      feelsLike: felt,
      rainMm: mm,
      gustKmh: gust,
      uv: uv,
      humidity: humidity,
      celsius: celsius,
      aqi: aqi,
      pollen: pollen,
    );
    final engine = SceneEngine(216, 278);
    for (final (name, from, to) in [
      ('humo', at(13), at(13, felt: 0)),
      ('manga', at(13), at(13, gust: 70)),
      ('sombrilla', at(13), at(13, uv: 8)),
      (
        'torrentera',
        at(13, sky: SkyKind.rain),
        at(13, sky: SkyKind.rain, mm: 8),
      ),
      ('cielo sucio', at(13), at(13, aqi: 120)),
      ('motas de polen', at(13), at(13, pollen: 3)),
      ('barcas', at(1), at(1, moon: 0)),
      ('luciérnagas', at(1), at(1, celsius: 24, humidity: 85)),
    ]) {
      final state = SceneState()..advance(from, snap: true);
      engine.render(state, 4, motes: true);
      final before = [...engine.pixels];
      int changed() => [
        for (var i = 0; i < before.length; i++)
          if (engine.pixels[i] != before[i]) i,
      ].length;
      // La luna cambia de golpe: ahí solo se mira que salgan las barcas.
      state.advance(to);
      engine.render(state, 4, motes: true);
      final first = changed();
      for (var i = 0; i < 120; i++) {
        state.advance(to);
      }
      engine.render(state, 4, motes: true);
      expect(changed(), greaterThan(15), reason: name);
      if (name != 'barcas') expect(first, lessThan(changed()), reason: name);
    }
  });

  test('con adornos de fiesta no hay sombrilla en el muelle', () {
    final engine = SceneEngine(216, 278);
    List<int> noon(Feast? feast, double uv) {
      final state = SceneState()
        ..advance(
          SceneParams(
            hour: 13,
            sky: SkyKind.clear,
            cloud: 0,
            windKmh: 8,
            sunrise: 7.6,
            sunset: 18.4,
            feast: feast,
            uv: uv,
          ),
          snap: true,
        );
      engine.render(state, 4);
      return [...engine.pixels];
    }

    for (final feast in Feast.values) {
      final alone =
          feast.isSeason ||
          const {Feast.perseids, Feast.geminids}.contains(feast);
      expect(
        noon(feast, 8),
        alone ? isNot(noon(feast, 0)) : noon(feast, 0),
        reason: feast.name,
      );
    }
    expect(noon(null, 8), isNot(noon(null, 0)));
  });

  test('el verde del polen no entra en las imágenes de cinco colores', () {
    final engine = SceneEngine(216, 278);
    final state = SceneState()
      ..advance(
        const SceneParams(
          hour: 13,
          sky: SkyKind.clear,
          cloud: 0,
          windKmh: 8,
          sunrise: 7.6,
          sunset: 18.4,
          pollen: 3,
        ),
        snap: true,
      );
    engine.render(state, 4);
    expect(engine.pixels.toSet().length, lessThanOrEqualTo(5));
    engine.render(state, 4, motes: true);
    expect(engine.pixels.toSet().length, 7);
  });
}
