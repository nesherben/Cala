import 'package:cala/domain/diary.dart';
import 'package:cala/domain/forecast.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/sky_sign.dart';
import 'package:cala/scene/bitmaps.dart';
import 'package:flutter_test/flutter_test.dart';

HourPoint _hour(int hour, SkyKind sky, [double? mm = 0]) => HourPoint(
  timeUtc: DateTime.utc(2026, 12, 27, hour),
  temp: 10,
  feelsLike: null,
  humidity: null,
  cloud: 50,
  windKmh: null,
  sky: sky,
  rainMm: mm,
);

/// Un día de [base] con lo que cambia en algunas horas. Sol de 8 a 18.
SkySign _day(SkyKind base, [Map<int, (SkyKind, double?)> others = const {}]) =>
    SkySign.ofDay(
      [
        for (var h = 0; h < 24; h++)
          switch (others[h]) {
            (final sky, final mm) => _hour(h, sky, mm),
            null => _hour(h, base),
          },
      ],
      sunrise: DateTime.utc(2026, 12, 27, 8),
      sunset: DateTime.utc(2026, 12, 27, 18),
    );

Map<int, (SkyKind, double?)> _rain(int from, int to, double? mm) => {
  for (var h = from; h < to; h++) h: (SkyKind.rain, mm),
};

void main() {
  test('la lluvia del día, según cuánta y cuántas horas', () {
    expect(_day(SkyKind.clear, _rain(5, 6, .2)), SkySign.clear);
    expect(_day(SkyKind.cloudy, _rain(12, 14, .4)), SkySign.cloudy);
    expect(_day(SkyKind.clear, _rain(5, 6, 1)), SkySign.showers);
    expect(_day(SkyKind.clear, _rain(9, 12, .1)), SkySign.showers);
    expect(_day(SkyKind.clear, _rain(9, 15, 1)), SkySign.showers);
    expect(_day(SkyKind.clear, _rain(9, 16, 1)), SkySign.lightRain);
    // Un chaparrón de una hora, y muchas horas que suman.
    expect(_day(SkyKind.clear, _rain(17, 18, 4)), SkySign.heavyRain);
    expect(_day(SkyKind.cloudy, _rain(0, 15, 1)), SkySign.heavyRain);
    // Sin la cantidad no se da por poca.
    expect(_day(SkyKind.clear, _rain(5, 6, null)), SkySign.showers);
    expect(_day(SkyKind.clear, _rain(5, 15, null)), SkySign.rain);
  });

  test('tormenta y nieve salen aunque duren una hora', () {
    expect(_day(SkyKind.clear, {3: (SkyKind.storm, .1)}), SkySign.storm);
    expect(_day(SkyKind.clear, {3: (SkyKind.snow, .1)}), SkySign.snow);
  });

  test('sin lluvia manda el cielo de las horas de sol', () {
    expect(_day(SkyKind.clear, {12: (SkyKind.cloudy, 0)}), SkySign.clear);
    // La niebla de madrugada no marca un día de sol.
    expect(
      _day(SkyKind.clear, {for (var h = 0; h < 10; h++) h: (SkyKind.fog, 0)}),
      SkySign.clear,
    );
    expect(_day(SkyKind.fog), SkySign.fog);
  });

  test('una hora de lluvia es suave o fuerte', () {
    expect(SkySign.ofHour(_hour(1, SkyKind.rain, 3.9)), SkySign.lightRain);
    expect(SkySign.ofHour(_hour(1, SkyKind.rain, 4)), SkySign.heavyRain);
    expect(SkySign.ofHour(_hour(1, SkyKind.rain, null)), SkySign.rain);
    expect(SkySign.ofHour(_hour(1, SkyKind.clear), dark: true), SkySign.moon);
  });

  test('cada tiempo tiene su dibujo de 9×9', () {
    expect(signBitmaps.keys.toSet(), SkySign.values.toSet());
    for (final map in signBitmaps.values) {
      expect(map.map((row) => row.length), List.filled(9, 9));
    }
  });

  test('el diario guarda el icono del día y, lo antiguo, el del momento', () {
    const now = DiaryWeather(
      hour: 22,
      sky: SkyKind.clear,
      cloud: 0,
      windKmh: 5,
      temp: 9,
      moon: .5,
      day: SkySign.heavyRain,
    );
    final json = now.toJson();
    expect(json['icon'], 'heavyRain');
    expect(DiaryWeather.fromJson(json).icon, SkySign.heavyRain);
    // El momento sigue siendo el de la escena.
    expect(DiaryWeather.fromJson(json).sky, SkyKind.clear);
    expect(DiaryWeather.fromJson(json..remove('day')).icon, SkySign.moon);
  });
}
