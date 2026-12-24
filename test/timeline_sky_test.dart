import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/ui/home/timeline_sky.dart';
import 'package:flutter_test/flutter_test.dart';

SceneParams day(double sunrise, double sunset) => SceneParams(
  hour: 0,
  sky: SkyKind.clear,
  cloud: 0,
  windKmh: 0,
  sunrise: sunrise,
  sunset: sunset,
);

void main() {
  test('clarea al amanecer y oscurece al anochecer', () {
    final s = day(8, 18);
    expect(daylight(3, s), 0);
    expect(daylight(8, s), closeTo(.5, .01));
    expect(daylight(13, s), 1);
    expect(daylight(18, s), closeTo(.5, .01));
    expect(daylight(22, s), 0);
  });

  test('el sol sale y se pone, y la luna cruza la medianoche', () {
    final s = day(8, 18);
    expect(orbAt(8, s), (moon: false, way: 0.0));
    expect(orbAt(13, s), (moon: false, way: .5));
    expect(orbAt(18, s), (moon: false, way: 1.0));
    expect(orbAt(1, s), (moon: true, way: .5));
    expect(orbAt(19, s).way, closeTo(1 / 14, .001));
  });

  test('sin amanecer: siempre sol o siempre luna', () {
    for (var h = 0.0; h < 24; h++) {
      expect(daylight(h, day(-2, 26)), 1);
      expect(orbAt(h, day(-2, 26)).moon, isFalse);
      expect(daylight(h, day(36, -12)), 0);
      expect(orbAt(h, day(36, -12)).moon, isTrue);
      expect(orbAt(h, day(36, -12)).way, inInclusiveRange(0, 1));
    }
  });

  test('la luna crece por la derecha y mengua por la izquierda', () {
    int lit(double phase, {required bool right}) => [
      for (var y = 0; y < 9; y++)
        for (var x = 0; x < 9; x++)
          if ((right ? x > 4 : x < 4) && moonLit(x, y, 9, phase)) x,
    ].length;
    expect(lit(0, right: true), 0);
    expect(lit(.25, right: true), greaterThan(20));
    expect(lit(.25, right: false), 0);
    expect(lit(.5, right: true), lit(.5, right: false));
    expect(lit(.75, right: true), 0);
    expect(lit(.75, right: false), greaterThan(20));
  });
}
