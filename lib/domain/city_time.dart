import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'forecast.dart';

/// Una hora real del día. [point] es `null` si no hay datos para ella.
typedef HourSlot = ({DateTime timeUtc, int hour, HourPoint? point});

/// Convierte entre instantes UTC y el calendario de una ciudad.
///
/// Un día puede tener 23, 24 o 25 horas, así que nada aquí multiplica por 24.
class CityTime {
  CityTime(String timezone) : _zone = _find(timezone);

  static bool _loaded = false;

  final tz.Location _zone;

  static tz.Location _find(String name) {
    if (!_loaded) {
      tzdata.initializeTimeZones();
      _loaded = true;
    }
    try {
      return tz.getLocation(name);
    } on tz.LocationNotFoundException {
      return tz.UTC;
    }
  }

  DateTime local(DateTime utc) => tz.TZDateTime.from(utc, _zone);

  /// Día del calendario de la ciudad, como medianoche UTC.
  DateTime dateOf(DateTime utc) {
    final t = local(utc);
    return DateTime.utc(t.year, t.month, t.day);
  }

  /// Primer instante de un día. En algunos países la medianoche no existe el
  /// día que se adelanta la hora.
  DateTime startOf(DateTime date) {
    var t = tz.TZDateTime(_zone, date.year, date.month, date.day);
    if (t.day != date.day) t = t.add(const Duration(hours: 1));
    return DateTime.fromMillisecondsSinceEpoch(
      t.millisecondsSinceEpoch,
      isUtc: true,
    );
  }

  DateTime endOf(DateTime date) =>
      startOf(DateTime.utc(date.year, date.month, date.day + 1));

  DateTime noonOf(DateTime date) =>
      tz.TZDateTime(_zone, date.year, date.month, date.day, 12).toUtc();

  /// Hora de reloj con decimales contada desde el inicio de [date]. Puede pasar
  /// de 24 si el sol se pone después de medianoche.
  double clockHours(DateTime utc, DateTime date) {
    final t = local(utc);
    return dateOf(utc).difference(date).inDays * 24 +
        t.hour +
        t.minute / 60 +
        t.second / 3600;
  }

  /// Una entrada por cada hora real del día.
  List<HourSlot> slots(DateTime date, List<HourPoint> hours) {
    final end = endOf(date);
    final out = <HourSlot>[];
    for (
      var t = startOf(date);
      t.isBefore(end);
      t = t.add(const Duration(hours: 1))
    ) {
      out.add((timeUtc: t, hour: local(t).hour, point: _near(t, hours)));
    }
    return out;
  }

  /// La hora que contiene el instante; hay zonas con medias horas.
  static HourPoint? _near(DateTime t, List<HourPoint> hours) {
    HourPoint? best;
    var distance = const Duration(minutes: 31);
    for (final h in hours) {
      final d = h.timeUtc.difference(t).abs();
      if (d < distance) {
        best = h;
        distance = d;
      }
    }
    return best;
  }
}
