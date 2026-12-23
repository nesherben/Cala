import 'package:cala/domain/city_time.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/rain_summary.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un día entero; [wet] dice el cielo de las horas que no están despejadas.
List<HourSlot> day(
  Map<int, SkyKind> wet, {
  double? chance = 80,
  double? dry = 0,
  Set<int> missing = const {},
}) => [
  for (var h = 0; h < 24; h++)
    (
      timeUtc: DateTime.utc(2026, 1, 1, h),
      hour: h,
      point: missing.contains(h)
          ? null
          : HourPoint(
              timeUtc: DateTime.utc(2026, 1, 1, h),
              temp: 10,
              feelsLike: 9,
              humidity: 50,
              cloud: 50,
              windKmh: 5,
              sky: wet[h] ?? SkyKind.clear,
              rainProbability: wet.containsKey(h) ? chance : dry,
            ),
    ),
];

Map<int, SkyKind> rain(int from, int to) => {
  for (var h = from; h < to; h++) h: SkyKind.rain,
};

void main() {
  test('todos los textos', () {
    String? s(List<HourSlot> d, {int from = 0, bool today = false}) =>
        rainSummary(d, from: from, today: today);
    expect(s(day({})), 'Sin lluvia prevista');
    expect(s(day({}, dry: 45)), 'Podría llover (hasta 45 %)');
    expect(s(day({}, dry: null)), 'Sin lluvia prevista');
    expect(s(day(rain(17, 19))), 'Lluvia de 17 a 19');
    expect(s(day(rain(0, 8))), 'Lluvia hasta las 8');
    expect(s(day(rain(0, 1))), 'Lluvia hasta la 1');
    expect(s(day(rain(17, 24))), 'Lluvia desde las 17');
    expect(s(day(rain(0, 24))), 'Lluvia todo el día');
    expect(
      s(day(rain(0, 24)), from: 15, today: true),
      'Lluvia el resto del día',
    );
    expect(s(day(rain(12, 19)), from: 15, today: true), 'Lluvia hasta las 19');
    expect(s(day(rain(5, 9)), from: 15, today: true), 'Sin lluvia prevista');
    expect(
      s(day({...rain(9, 11), ...rain(17, 19)})),
      'Lluvia de 9 a 11 y más tarde',
    );
    expect(s(day(rain(17, 19), chance: 40)), 'Posible lluvia de 17 a 19');
    expect(s(day(rain(17, 19), chance: null)), 'Lluvia de 17 a 19');
    expect(
      s(day({17: SkyKind.rain, 18: SkyKind.storm})),
      'Tormenta de 17 a 19',
    );
    expect(s(day({6: SkyKind.snow})), 'Nieve de 6 a 7');
  });

  test('si faltan horas no afirma que no lloverá', () {
    expect(rainSummary(day({}, missing: {3})), isNull);
    expect(rainSummary(day({}, missing: {3}), from: 10), isNotNull);
  });
}
