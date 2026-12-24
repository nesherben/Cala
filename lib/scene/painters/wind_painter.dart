import 'dart:math' as math;
import 'dart:typed_data';

import '../noise.dart';
import '../relief_map.dart';
import '../scene_params.dart';
import '../tone_buffer.dart';
import 'front_painter.dart';

/// Lo que el viento mueve en tierra: rachas que recorren la hierba, brillos en los
/// arrozales y plantas que se mecen. Las formas no cambian, solo se corren.
class WindPainter {
  WindPainter(this.map, Noise noise) {
    final w = map.width, k = map.unit, end = map.horizon * w;
    final soil = <int>[], phases = <double>[], stems = <int>[];
    final green = map.green;
    for (var p = 0; p < end; p++) {
      if (map.coverOf(p) != Cover.still) {
        final u = p % w / k, v = p ~/ w / k;
        soil.add(p);
        // Las rachas llegan torcidas, no en filas.
        phases.add(
          map.coverOf(p) == Cover.grass
              ? u * .15 + v * .12 + noise.soft(u * 2, v * 5) * 4
              : u * .6 + noise.soft(u * 5, v * 9) * 14,
        );
      }
      if (green != null && green.tones[p] >= 0) stems.add(p);
    }
    // Por plantas, para que cada una tape a las de detrás.
    stems.sort((a, c) {
      final d = map.ownerOf(a) - map.ownerOf(c);
      return d != 0 ? d : a - c;
    });
    _soil = Int32List.fromList(soil);
    _phases = Float32List.fromList(phases);
    _stems = Int32List.fromList(stems);
  }

  final ReliefMap map;
  late final Int32List _soil, _stems;
  late final Float32List _phases;

  /// Aclara la hierba por donde pasa la racha. [land] y [plants] son los tonos ya
  /// iluminados.
  void paint(
    ToneBuffer b,
    SceneState s,
    Float32List land,
    Float32List plants,
    double seconds,
  ) {
    final force = windForce(s.wind), run = s.run(seconds);
    // Aunque venga de frente, las rachas no se paran.
    final gone = run * .04 - s.drift(seconds) * .15;
    final w = b.width, tones = b.tones, light = lerp(1, .55, s.night);
    // Con nieve encima no hay hierba que mover.
    final bare = (1 - s.snow) * light;
    final gust = gone, high = (.03 + .17 * force) * bare;
    final ripple = seconds * 1.5 + run * .03, spark = (.06 + .1 * force) * bare;
    if (bare > .02) {
      for (var i = 0; i < _soil.length; i++) {
        final p = _soil[i];
        final grass = map.coverOf(p) == Cover.grass;
        // El agua solo brilla en la lámina, no en los ribazos.
        if (!grass && land[p] < .3) continue;
        final wave = math.sin(_phases[i] + (grass ? gust : ripple));
        if (wave < .2) continue;
        final crest = smoothstep(.2, 1, wave) * (grass ? high : spark);
        final tone = tones[p] + crest;
        tones[p] = tone > 1 ? 1 : tone;
      }
    }
    final beat = seconds * 1.1 + run * .07, k = b.unit;
    var row = -1, owner = -1, shift = 0;
    for (final p in _stems) {
      final y = p ~/ w, o = map.ownerOf(p);
      if (y != row || o != owner) {
        (row, owner) = (y, o);
        final plant = map.plants[o];
        final t = ((plant.base - y) / plant.size).clamp(0.0, 1.2);
        final phase = beat + plant.x / k * .05 - t * .7;
        final sway =
            math.sin(phase) * .7 + math.sin(phase * 2.3 + plant.size) * .3;
        // Se vencen hacia donde caen la lluvia y los juncos.
        shift =
            ((sway * 1.1 + .7 * s.blow) *
                    force *
                    plant.give *
                    plant.size *
                    t *
                    t)
                .round();
      }
      final x = p % w + shift;
      if (x >= 0 && x < w) tones[row * w + x] = plants[p];
    }
  }
}
