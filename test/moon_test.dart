import 'package:cala/domain/almanac.dart';
import 'package:cala/domain/city_time.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/moon_phase.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/scene_mapping.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sky_sign.dart';
import 'package:cala/scene/painters/orb_painter.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/tone_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

/// Efemérides del Observatorio Naval de EE. UU. (aa.usno.navy.mil).
const _known = {
  '2000-01-06T18:14Z': 0.0,
  '2000-01-14T13:34Z': .25,
  '2000-01-21T04:40Z': .5,
  '2000-01-28T07:57Z': .75,
  '2024-04-08T18:21Z': 0.0,
  '2024-04-15T19:13Z': .25,
  '2024-04-23T23:49Z': .5,
  '2024-05-01T11:27Z': .75,
  '2026-08-12T17:37Z': 0.0,
  '2026-08-20T02:46Z': .25,
  '2026-08-28T04:18Z': .5,
  '2026-12-01T06:08Z': .75,
  '2026-12-17T05:42Z': .25,
  '2026-12-24T01:28Z': .5,
  '2027-01-07T20:24Z': 0.0,
};

({int lit, int left}) moon(double phase, {double cloud = 0}) {
  final b = ToneBuffer(165, 220);
  final s = SceneState()
    ..advance(
      SceneParams(
        hour: 1,
        sky: SkyKind.clear,
        cloud: cloud,
        windKmh: 5,
        sunrise: 7.5,
        sunset: 18.5,
        moonPhase: phase,
      ),
      snap: true,
    );
  paintOrb(b, s, orbGlow(b, s)!);
  var lit = 0, left = 0;
  // Centro de la luna a esa hora, por simetría de la llena.
  for (var i = 0; i < b.tones.length; i++) {
    if (b.tones[i] < .6) continue;
    lit++;
    if (i % 165 < _center) left++;
  }
  return (lit: lit, left: left);
}

final _center = () {
  const q = (1 + 24 - 18.5) / (24 - 18.5 + 7.5);
  return 165 * (.58 + .16 * q);
}();

void main() {
  test('coincide con las efemérides con menos de una hora de error', () {
    _known.forEach((time, phase) {
      final d = (moonPhase(DateTime.parse(time)) - phase + .5) % 1 - .5;
      expect(d.abs(), lessThan(1 / 29.53 / 24), reason: time);
    });
  });

  test('los cambios de fase, con menos de tres minutos de error', () {
    _known.forEach((time, phase) {
      final at = DateTime.parse(time);
      final change = moonChanges(at.subtract(const Duration(days: 2))).first;
      expect(change.phase, phase, reason: time);
      expect(
        change.utc.difference(at).inSeconds.abs(),
        lessThan(180),
        reason: time,
      );
    });
    // Seguidos y sin saltarse ninguno en diez años.
    var last = moonChanges(DateTime.utc(2026)).first;
    for (final next in moonChanges(DateTime.utc(2026)).skip(1).take(495)) {
      expect(next.quarter, (last.quarter + 1) % 4);
      final days = next.utc.difference(last.utc).inHours / 24;
      expect(days, inInclusiveRange(6.3, 8.6));
      final off = (moonPhase(next.utc) - next.phase + .5) % 1 - .5;
      expect(off.abs(), lessThan(1 / 29.53 / 24));
      last = next;
    }
  });

  test('se ilumina lo que toca y por su lado', () {
    final full = moon(.5);
    expect(moon(0).lit, 0);
    expect(full.lit, greaterThan(190));
    for (final phase in [.25, .75]) {
      expect(moon(phase).lit / full.lit, closeTo(.5, .08));
    }
    // En el norte crece por la derecha y mengua por la izquierda.
    expect(moon(.25).left / moon(.25).lit, lessThan(.3));
    expect(moon(.75).left / moon(.75).lit, greaterThan(.7));
    expect(moon(.12).lit, inExclusiveRange(0, full.lit * .3));
    expect(moon(.5, cloud: 100).lit, 0);
  });

  test('una sola fase por noche, y al revés en el sur', () {
    final city = CityTime('Europe/Madrid');
    double phase(int day, int hour, double lat) {
      final date = DateTime.utc(2026, 12, day);
      final slot = city.slots(date, const [])[hour];
      return sceneFor(
        city,
        Place(name: 'X', lat: lat, lon: 0, timezone: 'Europe/Madrid'),
        DaySummary(
          date: date,
          sign: SkySign.clear,
          max: 1,
          min: 0,
          sunrise: null,
          sunset: null,
          alwaysUp: false,
        ),
        slot,
      ).moonPhase!;
    }

    expect(phase(18, 21, 40), phase(19, 5, 40));
    expect(phase(18, 21, 40), isNot(phase(18, 5, 40)));
    expect(phase(18, 21, -40), closeTo(1 - phase(18, 21, 40), 1e-9));
  });
}
