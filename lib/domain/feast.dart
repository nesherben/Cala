import 'almanac.dart';
import 'city_time.dart';

/// Cada adorno que sabe dibujar la escena.
enum Decor {
  bulbs,
  tree,
  santaHat,
  partyHat,
  crown,
  fireworks,
  lanterns,
  fanous,
  lotus,
  silkLanterns,
  bunting,
  afloat,
  bonfire,
  confetti,
  petals,
  leaves,
  candles,
  menorah,
  wreath,
  cup,
  book,
  whale,
  kites,
  masu,
  rabbit,
  pumpkin,
  gourd,
  eggs,
  bamboo,
  carp,
  dragonBoat,
  kings,
  shootingStars,
  splash,
  heart,
  sunflowers,
  blossom,
  doorLamps,
}

/// Fiestas y estaciones, con lo poco que añade cada una a la cala. Las religiosas
/// solo llevan luces, velas, farolillos o algo de su mesa: el gato no se disfraza.
enum Feast {
  christmas({Decor.bulbs, Decor.tree, Decor.santaHat}),
  newYearEve({Decor.partyHat, Decor.fireworks}),
  newYear({Decor.partyHat, Decor.fireworks}),
  kings({Decor.kings}),
  timkat({Decor.candles, Decor.bunting}),
  lunarNewYear({Decor.lanterns, Decor.fireworks}),
  setsubun({Decor.lanterns, Decor.masu}),
  valentine({Decor.heart}),
  carnival({Decor.bunting, Decor.confetti}),
  ramadan({Decor.fanous}),
  eidFitr({Decor.fanous, Decor.bulbs}),
  eidAdha({Decor.fanous, Decor.bulbs}),
  hinamatsuri({Decor.lanterns, Decor.petals}),
  stPatrick({Decor.bunting}),
  nowruz({Decor.candles, Decor.petals}),
  holi({Decor.bunting, Decor.confetti}),
  easter({Decor.eggs}),
  songkran({Decor.bunting, Decor.splash}),
  passover({Decor.candles, Decor.cup}),
  childrensDay({Decor.carp}),
  buddha({Decor.lotus}),
  vesak({Decor.lotus, Decor.afloat}),
  dragonBoat({Decor.dragonBoat}),
  sanJuan({Decor.bonfire}),
  midsummer({Decor.bunting, Decor.petals}),
  intiRaymi({Decor.bunting, Decor.bonfire}),
  independence({Decor.bunting, Decor.fireworks}),
  tanabata({Decor.bamboo}),
  carmen({Decor.bunting, Decor.afloat}),
  pachamama({Decor.bonfire}),
  catDay({Decor.crown}),
  perseids({Decor.shootingStars}),
  obon({Decor.lanterns, Decor.afloat}),
  ganesh({Decor.candles, Decor.petals}),
  ethiopianNewYear({Decor.petals}),
  meskel({Decor.bonfire}),
  midAutumn({Decor.lanterns, Decor.rabbit}),
  chuseok({Decor.silkLanterns}),
  roshHashana({Decor.candles}),
  diwali({Decor.candles, Decor.bulbs, Decor.fireworks}),
  halloween({Decor.pumpkin}),
  dayOfTheDead({Decor.candles, Decor.petals}),
  loyKrathong({Decor.afloat}),
  thanksgiving({Decor.gourd}),
  saintLucy({Decor.wreath}),
  hanukkah({Decor.menorah}),
  sankranti({Decor.kites}),
  lanternFestival({Decor.lanterns, Decor.bulbs}),
  bookDay({Decor.book}),
  walpurgis({Decor.bonfire}),
  oceansDay({Decor.whale}),
  canadaDay({Decor.bunting, Decor.fireworks}),
  bastille({Decor.bunting, Decor.fireworks}),
  mexico({Decor.bunting, Decor.fireworks}),
  bonfireNight({Decor.bonfire, Decor.fireworks}),
  saintMartin({Decor.lanterns}),
  littleCandles({Decor.candles, Decor.lanterns}),
  geminids({Decor.shootingStars}),
  spring({Decor.blossom, Decor.petals}),
  summer({Decor.sunflowers}),
  autumn({Decor.leaves}),
  winter({Decor.doorLamps});

  const Feast(this.decor);

  final Set<Decor> decor;

  bool get isSeason => index >= spring.index;

  /// Si se ve algo suyo de día: las estrellas fugaces solo salen de noche.
  bool get dressesUp => !isSeason && decor.any((d) => d != Decor.shootingStars);
}

/// La fiesta de un día y por cuál de sus días va, desde el 1.
typedef FeastDay = ({Feast feast, int day});

/// Lo que se celebra el día [date] en ese país o, si nada, la estación. Primero lo
/// propio del país, después lo de medio mundo. `null` en los trópicos un día
/// cualquiera: allí no hay cuatro estaciones.
FeastDay? feastOn(
  CityTime city,
  DateTime date, {
  required double lat,
  String? country,
}) {
  for (final (feast, countries, falls) in _rules) {
    if (countries != null && !countries.contains(country)) continue;
    // Desde el sur apenas se ven.
    if (feast == Feast.perseids && lat < -20) continue;
    if (_civilYear.contains(feast) && _otherYear.contains(country)) continue;
    if (falls(date) case final day?) return (feast: feast, day: day);
  }
  return _season(city, date, lat);
}

/// La estación en curso y cuántos días lleva.
FeastDay? _season(CityTime city, DateTime date, double lat) {
  if (lat.abs() < 23.5) return null;
  for (var i = 3; i >= -1; i--) {
    final start = city.dateOf(
      seasonStart(i < 0 ? date.year - 1 : date.year, i % 4),
    );
    if (date.isBefore(start)) continue;
    const seasons = [Feast.spring, Feast.summer, Feast.autumn, Feast.winter];
    return (
      feast: seasons[(lat < 0 ? i + 2 : i) % 4],
      day: date.difference(start).inDays + 1,
    );
  }
  return null;
}

/// Domingo de Pascua de las iglesias occidentales.
DateTime easterSunday(int year) {
  final a = year % 19, b = year ~/ 100, c = year % 100;
  final h = (19 * a + b - b ~/ 4 - (b - (b + 8) ~/ 25 + 1) ~/ 3 + 15) % 30;
  final l = (32 + 2 * (b % 4) + 2 * (c ~/ 4) - h - c % 4) % 7;
  final n = h + l - 7 * ((a + 11 * h + 22 * l) ~/ 451) + 114;
  return DateTime.utc(year, n ~/ 31, n % 31 + 1);
}

/// La de las ortodoxas, que sigue el calendario juliano.
DateTime orthodoxEaster(int year) {
  final d = (19 * (year % 19) + 15) % 30;
  final e = (2 * (year % 4) + 4 * (year % 7) - d + 34) % 7;
  final n = d + e + 114;
  final late = year ~/ 100 - year ~/ 400 - 2;
  return DateTime.utc(year, n ~/ 31, n % 31 + 1 + late);
}

/// Por qué día de la fiesta va una fecha, o `null` si no cae en ella.
typedef _When = int? Function(DateTime date);

int? _from(DateTime date, DateTime start, int length) {
  final d = date.difference(start).inDays;
  return d >= 0 && d < length ? d + 1 : null;
}

/// Todos los años, desde ese día y mes.
_When _yearly(int month, int day, [int length = 1]) =>
    (date) => _from(date, DateTime.utc(date.year, month, day), length);

/// Una fecha que se calcula cada año, desde [offset] días antes o después. Mira
/// también el año anterior y el siguiente, por si la fiesta cambia de año.
_When _moving(
  DateTime Function(int year) start, {
  int offset = 0,
  int length = 1,
}) {
  // Los calendarios de luna cuestan lo suyo y se preguntan a cada hora.
  final known = <int, DateTime>{};
  return (date) {
    for (var y = date.year - 1; y <= date.year + 1; y++) {
      final d = known[y] ??= start(y);
      final from = DateTime.utc(d.year, d.month, d.day + offset);
      if (_from(date, from, length) case final day?) return day;
    }
    return null;
  };
}

/// Un mes musulmán: el año tiene once días menos, así que alguno trae dos.
_When _islamic(int month, int day, int length) {
  final known = <int, DateTime>{};
  return (date) {
    final near = ((date.year - 2000) * 1.0307).floor() * 12 + month - 1;
    for (var i = near - 12; i <= near + 12; i += 12) {
      final d = known[i] ??= islamicMonth(i);
      final from = DateTime.utc(d.year, d.month, d.day + day - 1);
      if (_from(date, from, length) case final n?) return n;
    }
    return null;
  };
}

/// El primer [weekday] del mes a partir de [day].
_When _weekday(int month, int day, int weekday, {int offset = 0}) => (date) {
  final first = DateTime.utc(date.year, month, day);
  final ahead = (weekday - first.weekday) % 7;
  return _from(date, first.add(Duration(days: ahead + offset)), 1);
};

/// `null` es todo el mundo.
typedef _Where = Set<String>?;

Set<String> _set(String codes) => codes.split(' ').toSet();

final _western = _set(
  // Europa occidental y central.
  'ES PT AD FR MC BE NL LU DE AT CH LI IT SM VA MT GB IE IM JE GG GI DK FO GL '
  'NO SJ SE FI AX IS EE LV LT PL CZ SK HU SI HR '
  // América.
  'US CA PM BM MX GT BZ HN SV NI CR PA CU DO HT PR JM BS TC KY BB LC VC GD DM '
  'AG KN AI VG VI MS GP MQ BL MF SX CW AW BQ TT GY SR GF CO VE EC PE BO CL AR '
  'UY PY BR FK '
  // Oceanía.
  'AU NZ NF CX CC PG SB VU NC FJ PF WS AS TO CK NU TK TV KI NR MH FM PW GU MP '
  'WF PN UM '
  // África y Asia de mayoría cristiana.
  'ZA NA LS SZ ZW ZM MW MZ AO CV ST GQ GA CG CD CF CM GH TG BJ CI LR KE UG RW '
  'BI TZ MG SC MU RE YT BW NG SS SL PH TL',
);
final _orthodox = _set('GR CY RO BG UA BY RU MD RS ME MK GE ET ER EG');

/// Navidad el 7 de enero.
final _january = _set('RU BY RS ME MK GE KZ ET ER EG');
final _december = {
  ..._western,
  ..._set('GR CY RO BG UA MD AL BA XK AM LB KR JP HK MO SG IN LK'),
};
final _muslim = _set(
  'DZ AF AZ BH BD BN KM DJ EG EH GM GN ID IQ IR JO KW KG LB LY MY ML MR MV MA '
  'NE OM PK PS QA SA SN SO SD SY TJ TN TR TM AE UZ YE',
);
final _lunar = _set('CN TW HK MO SG MY KR VN');
final _carnival = _set(
  'ES PT FR IT MT DE AT CH BE NL HR SI BR AR UY PY BO PE EC CO VE PA DO HT TT '
  'CW AW MQ GP CV',
);
final _halloween = _set(
  'US CA IE GB ES PT FR DE AT CH IT BE NL AU NZ MX PR CR CO CL AR PE JP KR PH '
  'SG HK ZA',
);
final _valentine = {
  ..._western,
  ..._set('GR CY RO BG UA MD KR JP HK MO TW SG TH IN VN'),
};

/// Donde el año empieza otro día.
final _otherYear = _set('IR AF ET SA');
const _civilYear = {Feast.newYear, Feast.newYearEve};

/// En orden: la primera que toque manda.
final _rules = <(Feast, _Where, _When)>[
  // Propias de un país o de unos pocos.
  (Feast.kings, _set('ES AD MX AR UY PY DO PR CU'), _yearly(1, 5, 2)),
  (
    Feast.timkat,
    _set('ET ER'),
    _moving((y) => DateTime.utc(y, 1, y % 4 == 0 ? 20 : 19)),
  ),
  (
    Feast.hanukkah,
    _set('IL'),
    _moving((y) => hebrewDate(y + 3761, 9, 25), offset: -1, length: 9),
  ),
  (
    Feast.roshHashana,
    _set('IL'),
    _moving((y) => hebrewDate(y + 3761, 7, 1), offset: -1, length: 3),
  ),
  (
    Feast.passover,
    _set('IL'),
    _moving((y) => hebrewDate(y + 3760, 1, 15), offset: -1, length: 8),
  ),
  (
    Feast.lunarNewYear,
    _lunar,
    _moving((y) => chineseDate(y, 1, 1), offset: -1, length: 4),
  ),
  (Feast.setsubun, _set('JP'), _moving(setsubun)),
  (Feast.catDay, _set('JP'), _yearly(2, 22)),
  (Feast.hinamatsuri, _set('JP'), _yearly(3, 3)),
  (Feast.childrensDay, _set('JP'), _yearly(5, 5)),
  (Feast.tanabata, _set('JP'), _yearly(7, 7)),
  (Feast.obon, _set('JP'), _yearly(8, 13, 4)),
  (Feast.stPatrick, _set('IE US'), _yearly(3, 17)),
  (Feast.holi, _set('IN NP MU FJ GY SR TT'), _moving(holi, length: 2)),
  (Feast.songkran, _set('TH'), _yearly(4, 13, 3)),
  (Feast.buddha, _set('KR HK MO'), _moving((y) => chineseDate(y, 4, 8))),
  (Feast.vesak, _set('SG MY ID TH LK'), _moving((y) => chineseDate(y, 4, 15))),
  (
    Feast.dragonBoat,
    _set('CN TW HK MO SG MY'),
    _moving((y) => chineseDate(y, 5, 5)),
  ),
  (Feast.sanJuan, _set('ES PT BR PY DK NO EE LV LT'), _yearly(6, 23, 2)),
  (Feast.midsummer, _set('SE FI AX'), _weekday(6, 19, DateTime.friday)),
  (
    Feast.midsummer,
    _set('SE FI AX'),
    _weekday(6, 19, DateTime.friday, offset: 1),
  ),
  (Feast.intiRaymi, _set('PE'), _yearly(6, 24)),
  (Feast.independence, _set('US PR'), _yearly(7, 4)),
  (Feast.carmen, _set('ES CL'), _yearly(7, 16)),
  (Feast.pachamama, _set('BO PE AR'), _yearly(8, 1)),
  (Feast.ganesh, _set('IN'), _moving(ganesh, length: 3)),
  (
    Feast.ethiopianNewYear,
    _set('ET ER'),
    _moving((y) => DateTime.utc(y, 9, y % 4 == 3 ? 12 : 11)),
  ),
  (
    Feast.meskel,
    _set('ET ER'),
    _moving((y) => DateTime.utc(y, 9, y % 4 == 3 ? 28 : 27)),
  ),
  (
    Feast.chuseok,
    _set('KR'),
    _moving((y) => chineseDate(y, 8, 15, hours: 9), offset: -1, length: 3),
  ),
  (
    Feast.midAutumn,
    _set('CN TW HK MO SG MY VN'),
    _moving((y) => chineseDate(y, 8, 15)),
  ),
  (
    Feast.diwali,
    _set('IN NP LK SG MY MU FJ GY SR TT'),
    _moving(diwali, offset: -1, length: 3),
  ),
  (Feast.dayOfTheDead, _set('MX'), _yearly(11, 1, 2)),
  (Feast.loyKrathong, _set('TH'), _moving(loyKrathong, offset: -1, length: 3)),
  (Feast.thanksgiving, _set('US'), _weekday(11, 22, DateTime.thursday)),
  (Feast.thanksgiving, _set('CA'), _weekday(10, 8, DateTime.monday)),
  (Feast.saintLucy, _set('SE NO DK FI AX'), _yearly(12, 13)),
  (Feast.sankranti, _set('IN'), _yearly(1, 14)),
  (
    Feast.lanternFestival,
    _set('CN TW HK MO'),
    _moving((y) => chineseDate(y, 1, 15)),
  ),
  (Feast.bookDay, _set('ES'), _yearly(4, 23)),
  (Feast.walpurgis, _set('DE SE FI AX CZ EE'), _yearly(4, 30)),
  (Feast.canadaDay, _set('CA'), _yearly(7, 1)),
  (Feast.bastille, _set('FR'), _yearly(7, 14)),
  (Feast.mexico, _set('MX'), _yearly(9, 15, 2)),
  (Feast.bonfireNight, _set('GB'), _yearly(11, 5)),
  (Feast.saintMartin, _set('DE AT CH'), _yearly(11, 11)),
  (Feast.littleCandles, _set('CO'), _yearly(12, 7, 2)),
  // De muchos países.
  (Feast.eidFitr, _muslim, _islamic(10, 1, 3)),
  (Feast.eidAdha, _muslim, _islamic(12, 10, 4)),
  (Feast.nowruz, _set('IR AF TJ TM UZ KZ KG AZ'), _yearly(3, 20, 3)),
  (Feast.ramadan, _muslim, _islamic(9, 1, 30)),
  (Feast.carnival, _carnival, _moving(easterSunday, offset: -51, length: 5)),
  (Feast.easter, _western, _moving(easterSunday, offset: -2, length: 4)),
  (Feast.easter, _orthodox, _moving(orthodoxEaster, offset: -2, length: 4)),
  (Feast.christmas, _january, _yearly(1, 6, 2)),
  (Feast.christmas, _december, _yearly(12, 24, 2)),
  (Feast.valentine, _valentine, _yearly(2, 14)),
  (Feast.halloween, _halloween, _yearly(10, 31)),
  (Feast.newYear, null, _yearly(1, 1)),
  (Feast.newYearEve, null, _yearly(12, 31)),
  // De todo el mundo.
  (Feast.catDay, null, _yearly(8, 8)),
  (Feast.perseids, null, _yearly(8, 12, 2)),
  (Feast.oceansDay, null, _yearly(6, 8)),
  (Feast.geminids, null, _yearly(12, 13, 2)),
];
