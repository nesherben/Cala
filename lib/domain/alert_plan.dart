/// Cuándo y de qué avisa Cala, además de la lluvia y lo destacado. [from] y [to] son horas
/// del móvil: fuera de ellas no avisa. [daily] es el resumen de hoy y el de mañana, y [air],
/// el aire, el sol fuerte y el polen.
typedef AlertPlan = ({int from, int to, bool daily, bool air});

const AlertPlan usualPlan = (from: 8, to: 22, daily: false, air: true);

/// Las horas entre las que se elige.
const alertsFrom = [6, 7, 8, 9, 10], alertsTo = [20, 21, 22, 23, 24];

/// Lo guardado en el lado nativo; lo que falte o no valga, como viene de serie.
AlertPlan readPlan(String? saved) {
  final [from, to, daily, air, ...] = [...?saved?.split(' '), '', '', '', ''];
  int among(List<int> hours, String value, int usual) {
    final h = int.tryParse(value);
    return hours.contains(h) ? h! : usual;
  }

  return (
    from: among(alertsFrom, from, usualPlan.from),
    to: among(alertsTo, to, usualPlan.to),
    daily: daily.isEmpty ? usualPlan.daily : daily == '1',
    air: air.isEmpty ? usualPlan.air : air == '1',
  );
}

String writePlan(AlertPlan p) =>
    '${p.from} ${p.to} ${p.daily ? 1 : 0} ${p.air ? 1 : 0}';

/// Los dos resúmenes: por la mañana, el de hoy; por la noche, el de mañana.
enum Daily { today, tomorrow }

/// El que toca a esta hora del móvil, o `null`. Con margen, porque Android puede retrasarse.
Daily? dailyAt(DateTime local, AlertPlan plan) {
  if (!plan.daily) return null;
  final h = local.hour, night = plan.to > 20 ? 20 : plan.to - 1;
  if (h >= plan.from && h < 12) return Daily.today;
  return h >= night && h < plan.to ? Daily.tomorrow : null;
}
