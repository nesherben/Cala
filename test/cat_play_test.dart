import 'dart:typed_data';

import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/cat_play.dart';
import 'package:cala/scene/pixel_scene.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// El gato, donde sale en un móvil.
CatPlay _cat() => CatPlay()
  ..left = 138
  ..top = 230;

void _wait(CatPlay p, double seconds) {
  for (var t = 0.0; t < seconds; t += .062) {
    p.tick(.062);
  }
}

void main() {
  test('caricia, seguir la luz y zarpazo', () {
    final p = _cat()..tap(145, 238);
    expect((p.petted, p.visible), (true, false));
    _wait(p, 2);
    expect(p.petted, isFalse);
    p.tap(60, 200);
    expect((p.petted, p.look), (false, -1));
    _wait(p, 4.2);
    expect(p.look, isNull);
    p
      ..start(110, 225)
      ..move(130, 225);
    var reach = 0.0;
    for (var i = 0; i < 30; i++) {
      p.tick(.062);
      if (p.reach > reach) reach = p.reach;
    }
    expect(reach, greaterThan(.9));
    expect(p.x, lessThan(125), reason: 'la lucecita se escapa');
  });

  test('se duerme sin compañía, no con lluvia, y despierta al tocar', () {
    final p = _cat();
    _wait(p, 30);
    expect(p.asleep(night: true, wet: false), isTrue);
    expect(p.asleep(night: false, wet: false), isFalse);
    expect(p.asleep(night: true, wet: true), isFalse);
    p.tap(60, 200);
    expect(p.asleep(night: true, wet: false), isFalse);
  });

  test('mojado se sacude solo o al tocarlo, y seco no', () {
    final engine = SceneEngine(216, 278);
    Uint32List at(SkyKind sky, double seconds, {bool pet = false}) {
      final s = SceneState()
        ..advance(
          SceneParams(
            hour: 13,
            sky: sky,
            cloud: 90,
            windKmh: 5,
            sunrise: 7.6,
            sunset: 18.4,
          ),
          snap: true,
        );
      final play = CatPlay();
      engine.render(s, seconds, play: play);
      if (pet) {
        play.tap(play.left + 8, play.top + 10);
        play.tick(.5);
        engine.render(s, seconds, play: play);
      }
      return Uint32List.fromList(engine.pixels);
    }

    // Lo que cambia alrededor del gato respecto a la escena sin jugar.
    int drops(SkyKind sky, double seconds) {
      final s = SceneState()
        ..advance(
          SceneParams(
            hour: 13,
            sky: sky,
            cloud: 90,
            windKmh: 5,
            sunrise: 7.6,
            sunset: 18.4,
          ),
          snap: true,
        );
      final withCat = at(sky, seconds);
      engine.render(s, seconds, play: CatPlay()..still = true);
      var n = 0;
      for (var i = 0; i < withCat.length; i++) {
        if (withCat[i] != engine.pixels[i]) n++;
      }
      return n;
    }

    expect(drops(SkyKind.rain, 9.5), greaterThan(40));
    expect(drops(SkyKind.rain, 13), 0);
    expect(drops(SkyKind.cloudy, 9.5), 0);
    // Al tocarlo, también fuera de su turno.
    final calm = at(SkyKind.rain, 13), pet = at(SkyKind.rain, 13, pet: true);
    var n = 0;
    for (var i = 0; i < calm.length; i++) {
      if (calm[i] != pet[i]) n++;
    }
    expect(n, greaterThan(60));
  });

  testWidgets('el dedo en vertical sigue moviendo la pantalla', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          controller: scroll,
          children: const [
            SizedBox(
              height: 460,
              child: PixelScene(
                playful: true,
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
            SizedBox(height: 900),
          ],
        ),
      ),
    );
    final at = tester.getCenter(find.byType(PixelScene));
    await tester.dragFrom(at, const Offset(90, 0));
    expect(scroll.offset, 0);
    await tester.dragFrom(at, const Offset(0, -150));
    await tester.pump();
    expect(scroll.offset, greaterThan(80));
  });
}
