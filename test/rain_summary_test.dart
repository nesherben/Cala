import 'package:cala/core/strings.dart';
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
      'Lluvia de 9 a 11 y de 17 a 19',
    );
    expect(
      s(day({...rain(0, 2), ...rain(9, 11), ...rain(22, 24)})),
      'Lluvia intermitente todo el día',
    );
    expect(
      s(day({for (var h = 8; h < 18; h += 2) h: SkyKind.rain})),
      'Lluvia intermitente de 8 a 17',
    );
    expect(s(day(rain(17, 19), chance: 40)), 'Posible lluvia de 17 a 19');
    expect(s(day(rain(17, 19), chance: null)), 'Lluvia de 17 a 19');
    expect(
      s(day({17: SkyKind.rain, 18: SkyKind.storm})),
      'Lluvia de 17 a 19, con tormenta de 18 a 19',
    );
    expect(
      s(day({...rain(14, 20)}, missing: {20, 21, 22, 23})),
      'Lluvia desde las 14',
    );
    expect(s(day({6: SkyKind.snow})), 'Nieve de 6 a 7');
  });

  test('si cae más de una cosa, dice cuándo cada una', () {
    String? s(Map<int, SkyKind> wet) => rainSummary(day(wet));
    const storm = SkyKind.storm, snow = SkyKind.snow;
    expect(
      s({...rain(9, 18), 12: storm, 13: storm}),
      'Lluvia de 9 a 18, con tormenta de 12 a 14',
    );
    expect(
      s({...rain(9, 11), 17: snow}),
      'Lluvia de 9 a 11 y nieve de 17 a 18',
    );
    expect(
      s({...rain(2, 5), ...rain(9, 12), 15: storm, ...rain(20, 22)}),
      'Lluvia intermitente de 2 a 22, con tormenta de 15 a 16',
    );
    expect(s({9: storm, 10: storm, 11: SkyKind.rain}), 'Tormenta de 9 a 12');
    expect(
      s({...rain(0, 24), 1: snow, 5: snow, 9: snow}),
      'Lluvia todo el día, con nieve a ratos',
    );
  });

  test('una llovizna dudosa no tapa la tormenta', () {
    final d = day({9: SkyKind.rain, 17: SkyKind.storm});
    final doubtful = day({9: SkyKind.rain}, chance: 30);
    d[9] = doubtful[9];
    expect(rainSummary(d), 'Posible lluvia de 9 a 10 y tormenta de 17 a 18');
  });

  test('lo dudoso de después no se da por seguro', () {
    final d = day({9: SkyKind.rain, 17: SkyKind.rain});
    d[17] = day({17: SkyKind.rain}, chance: 30)[17];
    expect(rainSummary(d), 'Lluvia de 9 a 10 y posible lluvia de 17 a 18');
  });

  test('la hora repetida al atrasar el reloj', () {
    final d = day({2: SkyKind.rain});
    d[3] = (timeUtc: d[3].timeUtc, hour: 2, point: d[3].point);
    expect(rainSummary(d), 'Lluvia hacia las 2');
  });

  test('si faltan horas no afirma que no lloverá', () {
    expect(rainSummary(day({}, missing: {3})), isNull);
    expect(rainSummary(day({}, missing: {3}), from: 10), isNotNull);
  });

  test('en inglés', () {
    tr = const Strings('en');
    addTearDown(() => tr = const Strings('es'));
    expect(rainSummary(day({})), 'No rain expected');
    expect(rainSummary(day({}, dry: 45)), 'It might rain (up to 45%)');
    expect(rainSummary(day(rain(9, 11))), 'Rain from 09:00 to 11:00');
    expect(rainSummary(day(rain(0, 24))), 'Rain all day');
    expect(
      rainSummary(day({...rain(9, 11), ...rain(17, 19)})),
      'Rain from 09:00 to 11:00 and from 17:00 to 19:00',
    );
    expect(
      rainSummary(day(rain(0, 8), chance: 40)),
      'Possible rain until 08:00',
    );
  });

  test('un día pasado cuenta lo que hubo, sin probabilidades', () {
    expect(rainSummary(day({}, chance: 60), past: true), 'Sin lluvia');
    expect(
      rainSummary(day({...rain(9, 11)}, chance: 30), past: true),
      startsWith('Lluvia de'),
    );
    expect(rainSummary(day({}, missing: {4}), past: true), isNull);
  });
}
