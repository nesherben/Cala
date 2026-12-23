import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/pixel_scene.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
