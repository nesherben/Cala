import 'air.dart';
import 'city_time.dart';
import 'forecast.dart';
import 'sky_kind.dart';
import 'sky_sign.dart';

/// Lo que merece un aviso, de más a menos importante. El nombre se guarda: no cambiarlo.
enum NewsKind {
  storm,
  snow,
  gale,
  heat,
  frost,
  air,
  uv,
  pollen,
  colder,
  warmer,
  sun,
}

/// [at] es cuándo se espera. [value] son las rachas en km/h con el viento, y los grados que se
/// esperan en lo demás, salvo en el aire, el sol y el polen, que es su índice o su nivel.
/// [before] es la máxima de hoy, para contar cuánto cambia, y [plant], la del polen.
typedef WeatherNews = ({
  NewsKind kind,
  DateTime at,
  double? value,
  double? before,
  Pollen? plant,
});

/// Rachas en km/h, grados de calor y de helada, y cambio de la máxima de un día a otro.
const _gale = 60.0, _heat = 35.0, _frost = 0.0, _change = 6.0;

/// Aire muy malo, sol muy fuerte y polen alto.
const _badAir = 4, _strongSun = 8, _highPollen = 3;

/// Desde esta hora se habla de mañana.
const _evening = 17;

/// Lo más importante que cambia en las próximas 24 horas, o `null`. Solo lo que aún no está
/// pasando: con una semana de calor se avisa el primer día. Sin [air] no mira el aire, el sol
/// ni el polen, y sin [tomorrow], cómo cambia mañana: ya lo dice el resumen.
WeatherNews? weatherNews(
  Forecast f,
  DateTime now, {
  bool air = true,
  bool tomorrow = true,
}) {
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
          plant: null,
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
        ? (
            kind: kind,
            at: top.timeUtc,
            value: top.temp,
            before: null,
            plant: null,
          )
        : null;
  }

  return first(NewsKind.storm, (h) => falls(h, SkyKind.storm)) ??
      first(NewsKind.snow, (h) => falls(h, SkyKind.snow)) ??
      first(NewsKind.gale, (h) => (h.gustKmh ?? 0) >= _gale) ??
      extreme(NewsKind.heat, (t) => t >= _heat, 1) ??
      extreme(NewsKind.frost, (t) => t <= _frost, -1) ??
      (air ? _air(f, now) : null) ??
      (tomorrow ? _tomorrow(f, now) : null);
}

/// Lo que hoy llega a un nivel que ayer, de día, no tenía.
WeatherNews? _air(Forecast f, DateTime now) {
  final time = CityTime(f.place.timezone), today = time.dateOf(now);
  final yesterday = DateTime.utc(today.year, today.month, today.day - 1);
  final before = <HourPoint>[], ahead = <HourPoint>[];
  for (final h in f.hours) {
    final date = time.dateOf(h.timeUtc), hour = time.local(h.timeUtc).hour;
    if (date == yesterday && hour >= 8 && hour < 20) before.add(h);
    if (date == today && h.timeUtc.isAfter(now)) ahead.add(h);
  }
  WeatherNews? risen(
    NewsKind kind,
    double? Function(HourPoint) of,
    bool Function(double) reached,
  ) {
    final old = before.map(of).nonNulls;
    if (old.isEmpty || old.any(reached)) return null;
    HourPoint? top;
    for (final h in ahead) {
      final value = of(h);
      if (value != null && (top == null || value > of(top)!)) top = h;
    }
    if (top == null || !reached(of(top)!)) return null;
    return (
      kind: kind,
      at: top.timeUtc,
      value: of(top),
      before: null,
      plant: top.pollenKind,
    );
  }

  return risen(NewsKind.air, (h) => h.aqi, (v) => airBand(v) >= _badAir) ??
      risen(NewsKind.uv, (h) => h.uv, (v) => v.round() >= _strongSun) ??
      risen(
        NewsKind.pollen,
        (h) => h.pollenKind == null ? null : h.pollen?.toDouble(),
        (v) => v >= _highPollen,
      );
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
          plant: null,
        );
}

/// Uno al día como mucho, salvo que venga algo más importante que lo último avisado.
bool isNewsworthy(NewsKind kind, DateTime now, LastNews? last) =>
    last == null ||
    now.difference(last.at) >= const Duration(hours: 20) ||
    kind.index < last.kind.index;

/// El último aviso y cuándo se dio.
typedef LastNews = ({NewsKind kind, DateTime at});
