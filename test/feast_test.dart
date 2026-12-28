import 'package:cala/core/strings.dart';
import 'package:cala/domain/almanac.dart';
import 'package:cala/domain/city_time.dart';
import 'package:cala/domain/country.dart';
import 'package:cala/domain/feast.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:flutter_test/flutter_test.dart';

int _number(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

/// Fechas publicadas de 2026 a 2035, de las librerías `holidays`, `hijridate` y
/// `convertdate` de Python. La aplicación no las lleva: las calcula.
final _published = <String, (List<int>, DateTime Function(int), int)>{
  'Año Nuevo lunar': (
    [
      20260217,
      20270206,
      20280126,
      20290213,
      20300203,
      20310123,
      20320211,
      20330131,
      20340219,
      20350208,
    ],
    (y) => chineseDate(y, 1, 1),
    0,
  ),
  'barcos dragón': (
    [
      20260619,
      20270609,
      20280528,
      20290616,
      20300605,
      20310624,
      20320612,
      20330601,
      20340620,
      20350610,
    ],
    (y) => chineseDate(y, 5, 5),
    0,
  ),
  'Fiesta de la Luna': (
    [
      20260925,
      20270915,
      20281003,
      20290922,
      20300912,
      20311001,
      20320919,
      20330908,
      20340927,
      20350916,
    ],
    (y) => chineseDate(y, 8, 15),
    0,
  ),
  'Buda': (
    [
      20260524,
      20270513,
      20280502,
      20290520,
      20300509,
      20310528,
      20320516,
      20330506,
      20340525,
      20350515,
    ],
    (y) => chineseDate(y, 4, 8),
    0,
  ),
  'Vesak': (
    [
      20260531,
      20270520,
      20280509,
      20290527,
      20300516,
      20310604,
      20320523,
      20330513,
      20340601,
      20350522,
    ],
    (y) => chineseDate(y, 4, 15),
    0,
  ),
  'Loy Krathong': (
    [
      20261124,
      20271113,
      20281101,
      20291120,
      20301109,
      20311128,
      20321117,
      20331106,
      20341125,
      20351115,
    ],
    loyKrathong,
    1,
  ),
  'Holi': (
    [
      20260304,
      20270323,
      20280311,
      20290301,
      20300320,
      20310309,
      20320327,
      20330316,
      20340305,
      20350324,
    ],
    holi,
    1,
  ),
  'Diwali': (
    [
      20261108,
      20271029,
      20281017,
      20291105,
      20301026,
      20311114,
      20321102,
      20331022,
      20341110,
      20351030,
    ],
    diwali,
    0,
  ),
  'Ganesh': (
    [
      20260914,
      20270904,
      20280823,
      20290911,
      20300901,
      20310920,
      20320908,
      20330828,
      20340916,
      20350905,
    ],
    ganesh,
    0,
  ),
  'Pésaj': (
    [
      20260402,
      20270422,
      20280411,
      20290331,
      20300418,
      20310408,
      20320327,
      20330414,
      20340404,
      20350424,
    ],
    (y) => hebrewDate(y + 3760, 1, 15),
    0,
  ),
  'Rosh Hashaná': (
    [
      20260912,
      20271002,
      20280921,
      20290910,
      20300928,
      20310918,
      20320906,
      20330924,
      20340914,
      20351004,
    ],
    (y) => hebrewDate(y + 3761, 7, 1),
    0,
  ),
  'Janucá': (
    [
      20261205,
      20271225,
      20281213,
      20291202,
      20301221,
      20311210,
      20321128,
      20331217,
      20341207,
      20351226,
    ],
    (y) => hebrewDate(y + 3761, 9, 25),
    0,
  ),
};

const _ramadan = [
  20260218,
  20270208,
  20280128,
  20290116,
  20300105,
  20301226,
  20311215,
  20321204,
  20331123,
  20341112,
  20351101,
  20361020,
];
const _eidFitr = [
  20260320,
  20270309,
  20280226,
  20290214,
  20300204,
  20310124,
  20320114,
  20330102,
  20331223,
  20341212,
  20351201,
  20361119,
];
const _eidAdha = [
  20260527,
  20270516,
  20280505,
  20290424,
  20300413,
  20310402,
  20320322,
  20330311,
  20340301,
  20350218,
  20360207,
  20370126,
];

FeastDay? _on(String zone, double lat, int y, int m, int d) => feastOn(
  CityTime(zone),
  DateTime.utc(y, m, d),
  lat: lat,
  country: countryOf(zone),
);

const _madrid = ('Europe/Madrid', 40.4), _delhi = ('Asia/Kolkata', 28.6);

SceneParams _scene(Feast? feast, double hour) => SceneParams(
  hour: hour,
  sky: SkyKind.clear,
  cloud: 10,
  windKmh: 12,
  sunrise: 7.5,
  sunset: 19,
  feast: feast,
);

void main() {
  test('el gorro de Navidad usa solo píxeles de la escena', () {
    final engine = SceneEngine(216, 278);
    final state = SceneState()
      ..advance(_scene(Feast.christmas, 13), snap: true);

    engine.render(state, 4);

    expect(engine.details, isEmpty);
  });

  test('la Navidad sale solo en sus dos días', () {
    List<String> days(String zone, String country, double lat) {
      final city = CityTime(zone);
      return [
        for (var i = 0; i < 70; i++)
          if (DateTime.utc(2026, 12, 1 + i) case final d)
            if (feastOn(city, d, lat: lat, country: country)?.feast ==
                Feast.christmas)
              '${d.month}-${d.day}',
      ];
    }

    expect(days('Europe/Madrid', 'ES', 39.5), ['12-24', '12-25']);
    expect(days('America/New_York', 'US', 40.7), ['12-24', '12-25']);
    expect(days('Europe/Belgrade', 'RS', 44.8), ['1-6', '1-7']);
    expect(days('Asia/Riyadh', 'SA', 24.7), isEmpty);
    final city = CityTime('Europe/Madrid');
    for (final d in [DateTime.utc(2026, 12, 23), DateTime.utc(2026, 12, 26)]) {
      final feast = feastOn(city, d, lat: 39.5, country: 'ES')!.feast;
      expect(feast.isSeason, isTrue);
    }
  });

  test('las fechas calculadas son las publicadas', () {
    _published.forEach((name, entry) {
      final (dates, compute, margin) = entry;
      for (final (i, n) in dates.indexed) {
        final real = DateTime.utc(n ~/ 10000, n ~/ 100 % 100, n % 100);
        final off = compute(2026 + i).difference(real).inDays.abs();
        expect(off, lessThanOrEqualTo(margin), reason: '$name, $n');
      }
    });
  });

  test('los meses musulmanes', () {
    for (var i = 0; i < 12; i++) {
      final year = (26 + i) * 12;
      expect(_number(islamicMonth(year + 8)), _ramadan[i]);
      expect(_number(islamicMonth(year + 9)), _eidFitr[i]);
      final eid = islamicMonth(year + 11).add(const Duration(days: 9));
      expect(_number(eid), _eidAdha[i]);
    }
  });

  test('solsticios y equinoccios, con minutos de error', () {
    for (final (i, real) in [
      DateTime.utc(2027, 3, 20, 20, 24),
      DateTime.utc(2027, 6, 21, 14, 10),
      DateTime.utc(2027, 9, 23, 6, 1),
      DateTime.utc(2027, 12, 22, 2, 42),
    ].indexed) {
      final off = seasonStart(2027, i).difference(real).inMinutes.abs();
      expect(off, lessThan(15));
    }
  });

  test('vale para cualquier año, sin tablas', () {
    for (final y in [1990, 2024, 2060, 2100, 2200]) {
      for (final zone in [
        'Europe/Madrid',
        'Asia/Kolkata',
        'Asia/Shanghai',
        'Asia/Jerusalem',
        'Asia/Riyadh',
        'Asia/Bangkok',
      ]) {
        final seen = <Feast>{};
        final city = CityTime(zone), country = countryOf(zone);
        for (
          var d = DateTime.utc(y);
          d.year == y;
          d = DateTime.utc(d.year, d.month, d.day + 1)
        ) {
          final f = feastOn(city, d, lat: 30, country: country);
          if (f != null) seen.add(f.feast);
        }
        expect(
          seen,
          containsAll(switch (country) {
            'ES' => [Feast.carnival, Feast.easter, Feast.kings],
            'IN' => [Feast.holi, Feast.diwali, Feast.ganesh],
            'CN' => [Feast.lunarNewYear, Feast.midAutumn, Feast.dragonBoat],
            'IL' => [Feast.passover, Feast.roshHashana, Feast.hanukkah],
            'SA' => [Feast.ramadan, Feast.eidFitr, Feast.eidAdha],
            _ => [Feast.songkran, Feast.loyKrathong, Feast.vesak],
          }),
          reason: '$zone, $y',
        );
        // Diwali cae siempre en otoño y Pascua, en primavera.
        if (country == 'IN') {
          expect(diwali(y).month, inInclusiveRange(10, 11));
          expect(holi(y).month, inInclusiveRange(2, 4));
        }
      }
    }
  });

  test('las fechas añadidas en la 1.22, en su día y en su país', () {
    FeastDay? on(String zone, int m, int d) => _on(zone, 40, 2027, m, d);
    for (final (feast, zone, other, m, d) in [
      (Feast.sankranti, 'Asia/Kolkata', 'Europe/Madrid', 1, 14),
      (Feast.lanternFestival, 'Asia/Shanghai', 'Asia/Seoul', 2, 20),
      (Feast.bookDay, 'Europe/Madrid', 'Europe/Paris', 4, 23),
      (Feast.walpurgis, 'Europe/Berlin', 'Europe/Madrid', 4, 30),
      (Feast.canadaDay, 'America/Toronto', 'America/New_York', 7, 1),
      (Feast.bastille, 'Europe/Paris', 'Europe/Madrid', 7, 14),
      (Feast.mexico, 'America/Mexico_City', 'America/New_York', 9, 15),
      (Feast.bonfireNight, 'Europe/London', 'Europe/Dublin', 11, 5),
      (Feast.saintMartin, 'Europe/Berlin', 'Europe/Madrid', 11, 11),
      (Feast.littleCandles, 'America/Bogota', 'America/Lima', 12, 7),
    ]) {
      expect(on(zone, m, d)?.feast, feast, reason: zone);
      expect(on(other, m, d)?.feast, isNot(feast), reason: other);
    }
    for (final zone in ['Europe/Madrid', 'America/New_York', 'Asia/Tokyo']) {
      expect(on(zone, 6, 8)?.feast, Feast.oceansDay);
      expect(on(zone, 12, 14)?.feast, Feast.geminids);
    }
    // En el norte de Europa, el 13 manda Santa Lucía.
    expect(on('Europe/Stockholm', 12, 13)?.feast, Feast.saintLucy);
    // La de los Faroles, el día 15 del año lunar.
    expect(_number(chineseDate(2026, 1, 15)), 20260303);
  });

  test('cada fiesta, solo en su país', () {
    // Holi y Diwali, en la India y no en España.
    expect(_on(_delhi.$1, _delhi.$2, 2027, 3, 22)?.feast, Feast.holi);
    expect(_on(_madrid.$1, _madrid.$2, 2027, 3, 22)?.feast, Feast.spring);
    expect(_on(_delhi.$1, _delhi.$2, 2027, 10, 29)?.feast, Feast.diwali);
    expect(_on(_madrid.$1, _madrid.$2, 2027, 10, 29)?.feast, Feast.autumn);
    // Y Reyes, al revés.
    expect(_on(_madrid.$1, _madrid.$2, 2027, 1, 5)?.feast, Feast.kings);
    expect(_on(_delhi.$1, _delhi.$2, 2027, 1, 5)?.feast, isNot(Feast.kings));
    const foreign = {
      Feast.holi,
      Feast.diwali,
      Feast.ganesh,
      Feast.ramadan,
      Feast.eidFitr,
      Feast.eidAdha,
      Feast.obon,
      Feast.tanabata,
      Feast.setsubun,
      Feast.hinamatsuri,
      Feast.childrensDay,
      Feast.lunarNewYear,
      Feast.vesak,
      Feast.midAutumn,
      Feast.chuseok,
      Feast.dragonBoat,
      Feast.buddha,
      Feast.songkran,
      Feast.loyKrathong,
      Feast.hanukkah,
      Feast.passover,
      Feast.roshHashana,
      Feast.nowruz,
      Feast.timkat,
      Feast.meskel,
      Feast.ethiopianNewYear,
      Feast.intiRaymi,
      Feast.pachamama,
      Feast.dayOfTheDead,
      Feast.thanksgiving,
      Feast.independence,
      Feast.midsummer,
      Feast.saintLucy,
      Feast.stPatrick,
    };
    for (
      var d = DateTime.utc(2026);
      d.year < 2032;
      d = DateTime.utc(d.year, d.month, d.day + 1)
    ) {
      final f = _on(_madrid.$1, _madrid.$2, d.year, d.month, d.day);
      expect(foreign, isNot(contains(f?.feast)), reason: '$d');
    }
  });

  test('las estaciones van al revés en el sur y no existen en el trópico', () {
    expect(_on('Europe/Madrid', 40, 2027, 7, 1)?.feast, Feast.summer);
    expect(
      _on('America/Argentina/Buenos_Aires', -34.6, 2027, 7, 1)?.feast,
      Feast.winter,
    );
    expect(_on('Asia/Bangkok', 13.7, 2027, 7, 1), isNull);
    // El primer día es el del solsticio en la hora de la ciudad.
    expect(_on('Europe/Madrid', 40, 2027, 6, 21)?.day, 1);
  });

  test('con una zona desconocida, solo lo de todo el mundo', () {
    expect(countryOf('Atlantic/Canary'), 'ES');
    expect(countryOf('Asia/Calcutta'), 'IN');
    expect(countryOf('UTC'), isNull);
    expect(_on('UTC', 40, 2027, 1, 1)?.feast, Feast.newYear);
    expect(_on('UTC', 40, 2027, 1, 5)?.feast, Feast.winter);
  });

  test('todas se dibujan, caben en los widgets y tienen nombre', () {
    final engine = SceneEngine(180, 222), small = SceneEngine(92, 52);
    List<int> shot(SceneEngine e, Feast? feast, double hour, double at) {
      e.render(SceneState()..advance(_scene(feast, hour), snap: true), at);
      return [...e.pixels];
    }

    int apart(List<int> a, List<int> b) => [
      for (var i = 0; i < a.length; i++)
        if (a[i] != b[i]) i,
    ].length;

    final plain = {
      for (final at in [5.5, 12.0])
        for (final hour in [0.5, 13.0, 22.0])
          (hour, at): shot(engine, null, hour, at),
    };
    for (final feast in Feast.values) {
      final changes = [
        for (final MapEntry(key: (hour, at), :value) in plain.entries)
          apart(value, shot(engine, feast, hour, at)),
      ];
      final most = changes.reduce((a, b) => a > b ? a : b);
      // Se nota, pero son adornos: nunca más de una veinteava parte.
      expect(most, inInclusiveRange(12, 180 * 222 ~/ 20), reason: feast.name);
      shot(small, feast, 22, 5.2);
      for (final code in Strings.codes) {
        expect(Strings(code).feastName(feast), isNotEmpty);
      }
    }
  });

  test('de una fiesta a otra se quitan unos adornos y luego salen otros', () {
    final s = SceneState()..advance(_scene(Feast.carnival, 13), snap: true);
    expect(s.dress, 1);
    var before = s.dress;
    for (var i = 0; i < 120; i++) {
      s.advance(_scene(Feast.halloween, 13));
      expect((s.dress - before).abs(), lessThan(.16));
      if (s.feast == Feast.carnival) expect(s.dress, lessThan(before));
      before = s.dress;
    }
    expect(s.feast, Feast.halloween);
    expect(s.dress, greaterThan(.95));
  });
}
