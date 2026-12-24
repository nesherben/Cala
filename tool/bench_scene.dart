// Mide el motor compilado: dart compile exe tool/bench_scene.dart
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';

const label = (
  value: -12,
  top: 59,
  left: 12,
  size: 42,
  from: null,
  progress: 1.0,
  unit: 'C',
);

void main() {
  final engine = SceneEngine(216, 278);
  for (final sky in SkyKind.values) {
    final state = SceneState()
      ..advance(
        SceneParams(
          hour: 2,
          sky: sky,
          cloud: 95,
          windKmh: 40,
          sunrise: 7.6,
          sunset: 18.4,
        ),
        snap: true,
      );
    final times = <int>[];
    for (var i = 0; i < 300; i++) {
      final w = Stopwatch()..start();
      engine.render(state, i / 16, temperature: label);
      times.add(w.elapsedMicroseconds);
    }
    times.sort();
    // ignore: avoid_print
    print('${sky.name}: mediana ${times[150]} µs, p95 ${times[285]} µs');
  }
}
