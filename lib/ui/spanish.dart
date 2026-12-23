const _days = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String weekday(DateTime date) => _days[date.weekday - 1];

/// «Vie», para los botones de los días.
String shortWeekday(DateTime date) {
  final d = weekday(date);
  return d[0].toUpperCase() + d.substring(1, 3);
}

String two(int n) => '$n'.padLeft(2, '0');
String clock(DateTime t) => '${two(t.hour)}:${two(t.minute)}';

/// «las 11:40» o «el lunes 21 a las 11:40», en la hora del móvil.
String whenFetched(DateTime utc, DateTime nowUtc) {
  final t = utc.toLocal(), now = nowUtc.toLocal();
  final sameDay =
      t.year == now.year && t.month == now.month && t.day == now.day;
  final hour = '${t.hour == 1 ? 'la' : 'las'} ${clock(t)}';
  return sameDay ? hour : 'el ${weekday(t)} ${t.day} a $hour';
}
