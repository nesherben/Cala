import 'forecast.dart';
import 'sky_kind.dart';

/// Lo que va a caer y desde cuándo.
typedef RainAhead = ({DateTime start, SkyKind sky});

/// Con cuánto adelanto se avisa.
const rainNotice = Duration(hours: 2);

/// Lluvia, nieve o tormenta que empieza dentro de [rainNotice]; `null` si no viene nada,
/// si ya está cayendo o si no es bastante segura: un aviso falso molesta más que ninguno.
RainAhead? rainAhead(Forecast f, DateTime now) {
  HourPoint? current;
  for (final h in f.hours) {
    if (!h.timeUtc.isAfter(now)) {
      current = h;
      continue;
    }
    if (current == null || current.sky.isWet) return null;
    // Falta la hora actual: no se sabe si ya llueve.
    if (now.difference(current.timeUtc) >= const Duration(hours: 1)) {
      return null;
    }
    if (h.timeUtc.difference(now) > rainNotice) return null;
    if (h.sky.isWet) {
      final sure = (h.rainProbability ?? 100) >= 50 && (h.rainMm ?? 1) >= .2;
      // Con una llovizna dudosa se sigue mirando: puede venir algo peor detrás.
      if (sure) return (start: h.timeUtc, sky: h.sky);
    }
  }
  return null;
}
