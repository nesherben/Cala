import 'dart:math' as math;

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
}
