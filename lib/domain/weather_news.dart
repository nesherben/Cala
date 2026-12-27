import 'city_time.dart';
import 'forecast.dart';
import 'sky_kind.dart';
import 'sky_sign.dart';

/// Lo que merece un aviso, de más a menos importante. El nombre se guarda: no cambiarlo.
enum NewsKind { storm, snow, gale, heat, frost, colder, warmer, sun }

/// [at] es cuándo se espera. [value] son las rachas en km/h con el viento, y los grados que se
/// esperan en lo demás; [before], la máxima de hoy, para contar cuánto cambia.
typedef WeatherNews = ({
  NewsKind kind,
  DateTime at,
  double? value,
  double? before,
});

/// Rachas en km/h, grados de calor y de helada, y cambio de la máxima de un día a otro.
const _gale = 60.0, _heat = 35.0, _frost = 0.0, _change = 6.0;

/// Desde esta hora se habla de mañana.
const _evening = 17;

/// Lo más importante que cambia en las próximas 24 horas, o `null`. Solo lo que aún no está
/// pasando: con una semana de calor se avisa el primer día.
WeatherNews? weatherNews(Forecast f, DateTime now) {
  const hour = Duration(hours: 1), day = Duration(days: 1);
  final ahead = <HourPoint>[], past = <HourPoint>[];
  for (final h in f.hours) {
    final wait = h.timeUtc.difference(now);
    if (wait > Duration.zero && wait <= day) ahead.add(h);
    if (wait <= Duration.zero && wait > -day) past.add(h);
  }
  // Sin la hora actual no se sabe si ya está pasando.
  if (ahead.isEmpty ||
      past.isEmpty ||
      now.difference(past.last.timeUtc) >= hour) {
    return null;
  }

  WeatherNews? first(NewsKind kind, bool Function(HourPoint) test) {
    if (test(past.last)) return null;
    for (final h in ahead) {
      if (test(h)) {
        return (
          kind: kind,
          at: h.timeUtc,
          value: kind == NewsKind.gale ? h.gustKmh : h.temp,
          before: null,
        );
      }
    }
    return null;
  }

  bool falls(HourPoint h, SkyKind sky) =>
      h.sky == sky && (h.rainProbability ?? 100) >= 50 && (h.rainMm ?? 1) >= .2;

  /// La más alta o la más baja de las que vienen, si en las de antes no se había llegado.
  WeatherNews? extreme(NewsKind kind, bool Function(double) reached, int sign) {
    // Hace falta casi todo el día anterior para saber que es nuevo.
    if (past.length < 20 || past.any((h) => reached(h.temp))) return null;
    final top = ahead.reduce((a, b) => (b.temp - a.temp) * sign > 0 ? b : a);
    return reached(top.temp)
        ? (kind: kind, at: top.timeUtc, value: top.temp, before: null)
        : null;
  }

  return first(NewsKind.storm, (h) => falls(h, SkyKind.storm)) ??
      first(NewsKind.snow, (h) => falls(h, SkyKind.snow)) ??
      first(NewsKind.gale, (h) => (h.gustKmh ?? 0) >= _gale) ??
      extreme(NewsKind.heat, (t) => t >= _heat, 1) ??
      extreme(NewsKind.frost, (t) => t <= _frost, -1) ??
      _tomorrow(f, now);
}

WeatherNews? _tomorrow(Forecast f, DateTime now) {
  final time = CityTime(f.place.timezone);
  if (time.local(now).hour < _evening) return null;
  final date = time.dateOf(now);
  DaySummary? on(DateTime d) =>
      f.days.where((s) => s.date.isAtSameMomentAs(d)).firstOrNull;
  final next = DateTime.utc(date.year, date.month, date.day + 1);
  final today = on(date), tomorrow = on(next);
  if (today == null || tomorrow == null) return null;
  final change = tomorrow.max - today.max;
  final kind = change <= -_change
      ? NewsKind.colder
      : change >= _change
      ? NewsKind.warmer
      : tomorrow.sign == SkySign.clear &&
            today.sign != SkySign.clear &&
            today.sign != SkySign.partly
      ? NewsKind.sun
      : null;
  return kind == null
      ? null
      : (
          kind: kind,
          at: time.noonOf(next),
          value: tomorrow.max,
          before: today.max,
        );
}

/// Uno al día como mucho, salvo que venga algo más importante que lo último avisado.
bool isNewsworthy(NewsKind kind, DateTime now, LastNews? last) =>
    last == null ||
    now.difference(last.at) >= const Duration(hours: 20) ||
    kind.index < last.kind.index;

/// El último aviso y cuándo se dio.
typedef LastNews = ({NewsKind kind, DateTime at});
