import 'dart:math' as math;

// Calendarios que dependen de la luna y del sol, calculados: valen para cualquier
// año sin tablas ni conexión. Fórmulas de Meeus, «Astronomical Algorithms».

const _day = Duration.millisecondsPerDay;
const _toRad = math.pi / 180;

double _julian(DateTime utc) => utc.millisecondsSinceEpoch / _day + 2440587.5;

DateTime _fromJulian(double jd) => DateTime.fromMillisecondsSinceEpoch(
  ((jd - 2440587.5) * _day).round(),
  isUtc: true,
);

/// El día del calendario de un instante, [hours] por delante de Greenwich.
DateTime _dayAt(DateTime utc, double hours) {
  final t = utc.add(Duration(minutes: (hours * 60).round()));
  return DateTime.utc(t.year, t.month, t.day);
}

DateTime _plus(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// Longitud aparente del sol, en grados.
double sunLongitude(DateTime utc) {
  final t = (_julian(utc) - 2451545) / 36525;
  final m = (357.52911 + 35999.05029 * t) * _toRad;
  final center =
      (1.914602 - .004817 * t) * math.sin(m) +
      .019993 * math.sin(2 * m) +
      .000289 * math.sin(3 * m);
  final node = (125.04 - 1934.136 * t) * _toRad;
  return (280.46646 +
          36000.76983 * t +
          center -
          .00569 -
          .00478 * math.sin(node)) %
      360;
}

/// Cuándo llega el sol a [longitude], buscando cerca de [guess].
DateTime sunAt(double longitude, DateTime guess) {
  var t = guess;
  for (var i = 0; i < 6; i++) {
    final off = (longitude - sunLongitude(t) + 540) % 360 - 180;
    t = t.add(Duration(milliseconds: (off * 365.2422 / 360 * _day).round()));
  }
  return t;
}

/// El equinoccio de marzo, el solsticio de junio, el equinoccio de septiembre y el
/// solsticio de diciembre, con [i] de 0 a 3. Unos minutos de error.
DateTime seasonStart(int year, int i) =>
    sunAt(i * 90, DateTime.utc(year, 3 + i * 3, 21));

/// Un cambio de fase: 0 nueva, 1 cuarto creciente, 2 llena y 3 cuarto menguante.
class MoonChange {
  const MoonChange(this.quarter, this.utc);

  final int quarter;
  final DateTime utc;

  /// La misma, de 0 a 1.
  double get phase => quarter / 4;
}

/// Los cambios de fase desde [from], por orden y sin fin.
Iterable<MoonChange> moonChanges(DateTime from) sync* {
  // Dos lunas antes, por lo que se adelanta o se atrasa cada una.
  var n = ((_julian(from) - 2451550.09766) / 29.530588861 * 4).floor() - 2;
  while (true) {
    final at = moonAt(n / 4);
    if (!at.isBefore(from)) yield MoonChange(n % 4, at);
    n++;
  }
}

/// Luna nueva número [k] desde la del 6-1-2000; con un cuarto más, su cuarto creciente;
/// con medio, la llena siguiente, y con tres, el menguante.
DateTime moonAt(double k) {
  final t = k / 1236.85, e = 1 - .002516 * t - .0000074 * t * t;
  double rad(double v) => v % 360 * _toRad;
  final m = rad(2.5534 + 29.1053567 * k - .0000014 * t * t);
  final l = rad(201.5643 + 385.81693528 * k + .0107582 * t * t);
  final f = rad(160.7108 + 390.67050284 * k - .0016118 * t * t);
  final o = rad(124.7746 - 1.56375588 * k + .0020672 * t * t);
  final full = k % 1 == .5, half = k * 2 % 1 != 0;
  double sin(double v) => math.sin(v);
  // Los cuartos llevan otros términos y un ajuste, que suma en uno y resta en el otro.
  final tilt =
      .00306 -
      .00038 * e * math.cos(m) +
      .00026 * math.cos(l) -
      .00002 * math.cos(l - m) +
      .00002 * math.cos(l + m) +
      .00002 * math.cos(2 * f);
  final quarters =
      -.62801 * sin(l) +
      .17172 * e * sin(m) -
      .01183 * e * sin(l + m) +
      .00862 * sin(2 * l) +
      .00804 * sin(2 * f) +
      .00454 * e * sin(l - m) +
      .00204 * e * e * sin(2 * m) -
      .0018 * sin(l - 2 * f) -
      .0007 * sin(l + 2 * f) -
      .0004 * sin(3 * l) -
      .00034 * e * sin(2 * l - m) +
      .00032 * e * sin(m + 2 * f) +
      .00032 * e * sin(m - 2 * f) -
      .00028 * e * e * sin(l + 2 * m) +
      .00027 * e * sin(2 * l + m) -
      .00017 * sin(o) +
      (k % 1 == .25 ? tilt : -tilt);
  final wave = half
      ? quarters
      : (full ? -.40614 : -.4072) * sin(l) +
            (full ? .17302 : .17241) * e * sin(m) +
            (full ? .01614 : .01608) * sin(2 * l) +
            (full ? .01043 : .01039) * sin(2 * f) +
            (full ? .00734 : .00739) * e * sin(l - m) -
            (full ? .00515 : .00514) * e * sin(l + m) +
            .00208 * e * e * sin(2 * m) -
            .00111 * sin(l - 2 * f) -
            .00057 * sin(l + 2 * f) +
            .00056 * e * sin(2 * l + m) -
            .00042 * sin(3 * l) +
            .00042 * e * sin(m + 2 * f) +
            .00038 * e * sin(m - 2 * f) -
            .00024 * e * sin(2 * l - m) -
            .00017 * sin(o);
  final jde = 2451550.09766 + 29.530588861 * k + .00015437 * t * t + wave;
  // De la hora de las efemérides a la civil: algo más de un minuto en este siglo.
  return _fromJulian(jde - 70 / 86400);
}

/// Número de la última luna nueva cuyo día, con ese horario, no pasa de [date].
int _moonBefore(DateTime date, double hours) {
  var k = ((_julian(date) - 2451550.09766) / 29.530588861).floor() + 1;
  while (_dayAt(moonAt(k.toDouble()), hours).isAfter(date)) {
    k--;
  }
  return k;
}

/// El día [day] del mes [month] del calendario chino, en el año que empieza dentro de
/// [year]. [hours] es el horario del país: Corea a veces va un día por detrás.
DateTime chineseDate(int year, int month, int day, {double hours = 8}) {
  DateTime start(int k) => _dayAt(moonAt(k.toDouble()), hours);
  // El mes 11 es siempre el que tiene el solsticio de diciembre.
  int eleventh(int y) => _moonBefore(_dayAt(seasonStart(y, 3), hours), hours);
  // En qué tramo de 30 grados empieza un día: si un mes no cambia de tramo, es el
  // repetido.
  int sign(DateTime date) =>
      sunLongitude(date.subtract(Duration(minutes: (hours * 60).round()))) ~/
      30;
  final from = eleventh(month >= 11 ? year : year - 1);
  final to = eleventh(month >= 11 ? year + 1 : year);
  var leap = to - from == 13, number = month >= 11 ? month - 11 : month + 1;
  for (var k = from, n = 0; ; k++) {
    final repeated = leap && k > from && sign(start(k)) == sign(start(k + 1));
    if (repeated) {
      leap = false;
      continue;
    }
    if (n == number) return _plus(start(k), day - 1);
    n++;
  }
}

/// La víspera de la primavera en Japón.
DateTime setsubun(int year) =>
    _plus(_dayAt(sunAt(315, DateTime.utc(year, 2, 4)), 9), -1);

/// Un día del calendario judío. Los meses, desde Nisán: Tishréi es el 7.
DateTime hebrewDate(int year, int month, int day) {
  bool leap(int y) => (7 * y + 1) % 19 < 7;
  int elapsed(int y) {
    final months = (235 * y - 234) ~/ 19;
    final parts = 12084 + 13753 * months;
    final days = 29 * months + parts ~/ 25920;
    return (3 * (days + 1)) % 7 < 3 ? days + 1 : days;
  }

  int newYear(int y) {
    final a = elapsed(y - 1), b = elapsed(y), c = elapsed(y + 1);
    return b +
        (c - b == 356
            ? 2
            : b - a == 382
            ? 1
            : 0);
  }

  final size = newYear(year + 1) - newYear(year);
  int length(int m) => switch (m) {
    2 || 4 || 6 || 10 || 13 => 29,
    8 => size % 10 == 5 ? 30 : 29,
    9 => size % 10 == 3 ? 29 : 30,
    12 => leap(year) ? 30 : 29,
    _ => 30,
  };
  var days = newYear(year) + day - 1;
  final last = leap(year) ? 13 : 12;
  for (var m = 7; m != month; m = m == last ? 1 : m + 1) {
    days += length(m);
  }
  // El 1 de Tishréi del año 1, en el calendario de hoy.
  return _plus(DateTime.utc(-3760, 9, 7), days);
}

/// El día 1 de un mes del calendario musulmán, el siguiente a la primera luna nueva
/// que se pueda ver en La Meca. Cada país lo confirma mirando la luna: puede variar un
/// día.
DateTime islamicMonth(int index) {
  // El mes 0 es el Muharram de 1421, del 6-4-2000.
  final moon = moonAt(index + 3.0);
  return _plus(_dayAt(moon, 3 + 7.5), 1);
}

/// La luna nueva con la que empieza un mes hindú: la última con el sol en el signo
/// [sign] del zodiaco indio, que va unos 24 grados por detrás del nuestro. Si hay dos,
/// la primera es la del mes repetido.
int _hinduMonth(int year, int sign) {
  final shift = 23.85 + (year - 2000) * .01397;
  // El sol entra en Aries hacia el 14 de abril; en el siguiente, a los 30 grados.
  final leaves = sunAt(
    (sign * 30 + 30 + shift) % 360,
    DateTime.utc(year, 1, 15).add(Duration(days: (sign + 4) % 12 * 30)),
  );
  var k = ((_julian(leaves) - 2451550.09766) / 29.530588861).floor() + 1;
  while (!moonAt(k.toDouble()).isBefore(leaves)) {
    k--;
  }
  return k;
}

/// El último atardecer de la India antes de [moon].
DateTime _eveBefore(DateTime moon) =>
    _dayAt(moon.subtract(const Duration(hours: 12, minutes: 30)), 0);

/// La noche de Diwali: la de la luna nueva con el sol en Libra.
DateTime diwali(int year) =>
    _eveBefore(moonAt(_hinduMonth(year, 6).toDouble()));

/// El día de los colores, tras la noche de luna llena de Phalguna.
DateTime holi(int year) =>
    _plus(_eveBefore(moonAt(_hinduMonth(year, 10) + .5)), 1);

/// Ganesh Chaturthi: el cuarto día de luna de Bhadrapada.
DateTime ganesh(int year) => _dayAt(
  moonAt(_hinduMonth(year, 4).toDouble()).add(const Duration(hours: 79)),
  5.5,
);

/// Loy Krathong: la primera luna llena desde el 31 de octubre, en Tailandia.
DateTime loyKrathong(int year) {
  final from = DateTime.utc(year, 10, 31);
  var k = ((_julian(from) - 2451550.09766) / 29.530588861).floor() - .5;
  while (_dayAt(moonAt(k), 7).isBefore(from)) {
    k++;
  }
  return _dayAt(moonAt(k), 7);
}
