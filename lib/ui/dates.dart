import '../core/strings.dart';

String two(int n) => '$n'.padLeft(2, '0');
String clock(DateTime t) => '${two(t.hour)}:${two(t.minute)}';

/// «Actualizado a las 11:40», en la hora del móvil.
String updatedText(DateTime utc, DateTime nowUtc) =>
    tr.updated(utc.toLocal(), today: _sameDay(utc, nowUtc));

/// «Datos de las 11:40» o «Datos del lunes 21 a las 11:40».
String dataFromText(DateTime utc, DateTime nowUtc) =>
    tr.dataFrom(utc.toLocal(), today: _sameDay(utc, nowUtc));

bool _sameDay(DateTime a, DateTime b) {
  final t = a.toLocal(), now = b.toLocal();
  return t.year == now.year && t.month == now.month && t.day == now.day;
}
