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

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// «Sábado 26 de diciembre».
String longDate(DateTime date) {
  final day = weekday(date);
  return '${day[0].toUpperCase()}${day.substring(1)} ${date.day} de '
      '${_months[date.month - 1]}';
}
