import 'dart:io';

import 'package:cala/data/sound_player.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sound_mix.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

SceneParams at(SkyKind sky, {double hour = 13, double wind = 10}) =>
    SceneParams(
      hour: hour,
      sky: sky,
      cloud: 50,
      windKmh: wind,
      sunrise: 7.5,
      sunset: 18.5,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cada cielo tiene sus capas', () {
    for (final sky in SkyKind.values) {
      final mix = soundMix(at(sky));
      expect(mix[SoundLayer.waves], greaterThan(0), reason: '$sky');
      expect(mix.values.every((v) => v > 0 && v <= 1), isTrue);
      expect(
        mix.containsKey(SoundLayer.rain),
        sky == SkyKind.rain || sky == SkyKind.storm,
      );
      expect(mix.containsKey(SoundLayer.thunder), sky == SkyKind.storm);
      expect(mix.containsKey(SoundLayer.horn), sky == SkyKind.fog);
    }
    final calm = soundMix(at(SkyKind.clear, wind: 5));
    final gale = soundMix(at(SkyKind.clear, wind: 60));
    expect(calm, isNot(contains(SoundLayer.wind)));
    expect(gale[SoundLayer.wind], greaterThan(.8));
  });

  test('los grillos, solo en noches templadas y en calma', () {
    bool sing(SkyKind sky, double hour, double celsius, [double wind = 5]) =>
        soundMix(
          at(sky, hour: hour, wind: wind),
          celsius: celsius,
        ).containsKey(SoundLayer.crickets);
    expect(sing(SkyKind.clear, 23, 20), isTrue);
    expect(sing(SkyKind.partly, 3, 15), isTrue);
    expect(sing(SkyKind.clear, 13, 25), isFalse);
    expect(sing(SkyKind.clear, 23, 4), isFalse);
    expect(sing(SkyKind.rain, 23, 20), isFalse);
    expect(sing(SkyKind.clear, 23, 20, 55), isFalse);
  });

  test(
    'solo avisa si cambia algo, y el modo de pruebas no se mezcla',
    () async {
      final sent = <Object?>[];
      const channel = MethodChannel('cala/sound');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        sent.add(call.arguments);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final player = SoundPlayer();
      player.play(const {SoundLayer.rain: .5});
      player.play(const {SoundLayer.rain: .5});
      player.lend(true);
      player.play(const {SoundLayer.waves: .3});
      player.lend(false);
      await pumpEventQueue();
      expect(sent, [
        {'rain': .5},
        <String, double>{},
        {'waves': .3},
      ]);
    },
  );

  test('las capas y sus archivos existen en el lado nativo', () {
    const main = 'android/app/src/main';
    final native = File('$main/kotlin/io/github/nesherben/cala/Ambience.kt')
        .readAsStringSync();
    for (final layer in SoundLayer.values) {
      expect(native, contains('"${layer.name}" to'));
    }
    for (final m in RegExp(r'R\.raw\.(\w+)').allMatches(native)) {
      expect(File('$main/res/raw/${m[1]}.ogg').existsSync(), isTrue);
    }
  });
}
