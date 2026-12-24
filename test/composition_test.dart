import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/painters/digit_painter.dart';
import 'package:cala/scene/painters/land_painter.dart';
import 'package:cala/scene/painters/orb_painter.dart';
import 'package:cala/scene/noise.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scenery.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

/// Del widget más pequeño al más alto, la pantalla y la imagen para compartir.
const _sizes = [
  (72, 26), (100, 46), (150, 64), (250, 46), (316, 89), (110, 130), //
  (150, 196), (250, 260), (270, 348), (270, 292), (411, 300),
];

void main() {
  test('en cada formato, el faro y el astro salen enteros', () {
    final noise = Noise(SceneRandom());
    for (final (w, h) in _sizes) {
      final b = ToneBuffer(w, h);
      expect(lampY(b, noise), greaterThan(3 * b.unit), reason: '$w×$h');
      expect(lighthouseX(b) + 8 * b.unit, lessThan(w), reason: '$w×$h');
      for (final hour in [0.0, 13.0]) {
        final s = SceneState()
          ..advance(
            SceneParams(
              hour: hour,
              sky: SkyKind.clear,
              cloud: 0,
              windKmh: 5,
              sunrise: 7.5,
              sunset: 18.5,
            ),
            snap: true,
          );
        final g = orbGlow(b, s)!, r = 17 * math.max(.42, b.unit);
        expect(g.x + r, lessThan(w), reason: '$w×$h');
        expect(g.x - r, greaterThan(0), reason: '$w×$h');
        expect(g.y - r, greaterThan(-2), reason: '$w×$h');
      }
    }
  });

  test('solo se mueven el velero y la luz del faro', () {
    SceneState at(double hour) => SceneState()
      ..advance(
        SceneParams(
          hour: hour,
          sky: SkyKind.partly,
          cloud: 45,
          windKmh: 30,
          sunrise: 7.5,
          sunset: 18.5,
        ),
        snap: true,
      );
    final e = SceneEngine(216, 278);
    final day = at(13), night = at(1);
    e.render(day, 0);
    final before = [...e.pixels];
    for (var t = 1.0; t < 60; t += 3.7) {
      e.render(day, t);
      for (var i = 0; i < before.length; i++) {
        if (e.pixels[i] == before[i]) continue;
        // El velero y su reflejo.
        expect(i % 216, inInclusiveRange(12, 82));
        expect(i ~/ 216, inInclusiveRange(150, 235));
      }
    }
    // De noche, además, algo cambia arriba: el haz.
    e.render(night, 0);
    final dark = [...e.pixels.take(216 * 100)];
    e.render(night, 2);
    expect(e.pixels.take(216 * 100), isNot(dark));
  });

  test('la luz sigue al sol y las formas no se mueven', () {
    final noise = Scenery().noise,
        map = landRelief(ToneBuffer(216, 272), Scenery().noise);
    List<double> land(double hour) {
      final b = ToneBuffer(216, 272);
      final s = SceneState()
        ..advance(
          SceneParams(
            hour: hour,
            sky: SkyKind.clear,
            cloud: 0,
            windKmh: 5,
            sunrise: 6,
            sunset: 20,
          ),
          snap: true,
        );
      paintLand(b, map, landLook(b, s, orbGlow(b, s)), noise);
      return [...b.tones];
    }

    final morning = land(8), evening = land(18);
    // El tono exacto del cristal de las ventanas, tal como cabe en 32 bits.
    final glass = Float32List.fromList([.12]).first;
    expect(morning.where((t) => t == glass).length, greaterThan(60));
    for (final other in [land(13), evening]) {
      for (var i = 0; i < other.length; i++) {
        // El mismo contorno, y puertas y ventanas en su sitio.
        expect(other[i] < 0, morning[i] < 0);
        if (morning[i] == glass) expect(other[i], glass);
      }
    }
    // El islote: por la mañana brilla su cara izquierda; por la tarde, la otra.
    double face(List<double> tones, int from, int to) {
      var sum = 0.0, count = 0;
      for (var y = 0; y < 272; y++) {
        for (var x = from; x < to; x++) {
          final t = tones[y * 216 + x];
          if (t >= 0 && y < 150) {
            sum += t;
            count++;
          }
        }
      }
      return sum / count;
    }

    expect(face(morning, 30, 52), greaterThan(face(evening, 30, 52)));
    expect(face(morning, 66, 88), lessThan(face(evening, 66, 88)));
  });

  test('se dibuja en cualquier formato y cielo', () {
    for (final (w, h) in _sizes) {
      final e = SceneEngine(w, h);
      for (final sky in SkyKind.values) {
        for (final hour in [2.0, 7.0, 13.0, 18.6]) {
          final s = SceneState()
            ..advance(
              SceneParams(
                hour: hour,
                sky: sky,
                cloud: 95,
                windKmh: 60,
                sunrise: 7.6,
                sunset: 18.4,
              ),
              snap: true,
            );
          e.render(s, 7.1);
          expect(e.pixels.toSet().length, inInclusiveRange(3, 5));
        }
      }
    }
  });

  test('la temperatura cabe en el ancho que se le da', () {
    for (final value in [-23, -8, 0, 7, 11, 48]) {
      for (final columns in [60, 90, 200]) {
        final size = temperatureSize(
          value,
          rows: 200,
          columns: columns,
          unit: 'C',
        );
        final b = ToneBuffer(300, 100)..tones.fillRange(0, 30000, .5);
        paintTemperature(b, value, top: 10, left: 10, size: size, unit: 'C');
        final xs = [
          for (var i = 0; i < b.tones.length; i++)
            if (b.tones[i] == 1) i % 300,
        ];
        expect(xs.reduce(math.min), greaterThanOrEqualTo(10));
        expect(xs.reduce(math.max), lessThanOrEqualTo(10 + columns));
      }
    }
  });

  test('al rodar, los números empiezan y acaban en su sitio', () {
    List<double> at(int value, {int? from, double progress = 1}) {
      final b = ToneBuffer(120, 80)..tones.fillRange(0, 9600, .5);
      paintTemperature(
        b,
        value,
        top: 10,
        left: 5,
        size: 40,
        from: from,
        progress: progress,
      );
      return b.tones;
    }

    expect(at(17, from: 16, progress: 0), at(16));
    expect(at(17, from: 16), at(17));
    expect(at(17, from: 16, progress: .5), isNot(at(17)));
    // Con otro número de cifras cambia directamente.
    expect(at(10, from: 9, progress: .5), at(10));
  });
}
