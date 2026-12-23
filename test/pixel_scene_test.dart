import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/pixel_scene.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('al cambiar el viento las nubes no saltan', () {
    SceneParams at(double wind) => SceneParams(
      hour: 13,
      sky: SkyKind.partly,
      cloud: 45,
      windKmh: wind,
      sunrise: 7.6,
      sunset: 18.4,
    );
    final state = SceneState()
      ..windRun = 900
      ..advance(at(3), snap: true);
    for (var i = 0; i < 30; i++) {
      final before = state.run(300), wind = state.wind;
      state
        ..advance(at(60))
        ..windRun = state.windRun! + .062 * state.wind;
      // La nube más rápida avanza recorrido / 14 × 1,5.
      expect((state.run(300) - before) / 14 * 1.5, lessThan(2));
      expect(state.wind, greaterThan(wind));
    }
  });

  testWidgets('no pide fotogramas entre imagen e imagen', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(),
        child: PixelScene(
          params: SceneParams(
            hour: 13,
            sky: SkyKind.clear,
            cloud: 5,
            windKmh: 10,
            sunrise: 7.6,
            sunset: 18.4,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 10));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('sin animaciones solo se redibuja al cambiar los datos', (
    tester,
  ) async {
    var frames = 0;
    var hour = 10.0;
    late StateSetter update;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return PixelScene(
              params: SceneParams(
                hour: hour,
                sky: SkyKind.clear,
                cloud: 5,
                windKmh: 10,
                sunrise: 7.6,
                sunset: 18.4,
              ),
              // Como la pantalla real: la paleta reconstruye al padre.
              onPalette: (_) => setState(() => frames++),
            );
          },
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    final initial = frames;
    expect(initial, inInclusiveRange(1, 2));
    await settle();
    expect(frames, initial);
    update(() => hour = 20);
    await settle();
    expect(frames, initial + 1);
    expect(tester.takeException(), isNull);
  });
}
