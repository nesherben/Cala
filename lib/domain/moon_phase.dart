import 'dart:math' as math;

/// Cuánto se ve iluminado de la luna, de 0 a 100.
int moonLight(double phase) =>
    ((1 - math.cos(phase * 2 * math.pi)) * 50).round();

/// Fase de la luna: 0 nueva, .25 cuarto creciente, .5 llena, .75 menguante.
///
/// Diferencia de longitud entre la luna y el sol con los términos principales
/// de Meeus, «Astronomical Algorithms»: acierta con pocos minutos de error.
double moonPhase(DateTime utc) {
  final d =
      utc.difference(DateTime.utc(2000, 1, 1, 12)).inSeconds /
      Duration.secondsPerDay;
  double sin(double degrees) => math.sin(degrees * math.pi / 180);
  final elongation = 297.8502 + 12.19074912 * d;
  final sun = 357.5291 + .98560028 * d;
  final moon = 134.9634 + 13.06499295 * d;
  final node = 93.2721 + 13.22935024 * d;
  final moonShift =
      6.2888 * sin(moon) +
      1.2740 * sin(2 * elongation - moon) +
      .6583 * sin(2 * elongation) +
      .2136 * sin(2 * moon) -
      .1851 * sin(sun) -
      .1143 * sin(2 * node) +
      .0588 * sin(2 * elongation - 2 * moon) +
      .0571 * sin(2 * elongation - sun - moon) +
      .0533 * sin(2 * elongation + moon) +
      .0458 * sin(2 * elongation - sun);
  final sunShift = 1.9146 * sin(sun) + .0200 * sin(2 * sun);
  return (elongation + moonShift - sunShift) / 360 % 1;
}
