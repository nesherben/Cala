/// Las plantas de las que hay previsión, con los granos/m³ de media diaria desde los que
/// su nivel es moderado y alto. Fuentes, en el apartado 5.1 bis de las especificaciones.
enum Pollen {
  alder(11, 70),
  birch(11, 70),
  grass(26, 51),
  mugwort(26, 51),
  olive(51, 201),
  ragweed(6, 11);

  const Pollen(this.moderate, this.high);
  final double moderate, high;

  /// 0 nada, 1 bajo, 2 moderado y 3 alto.
  int level(double grains) => grains >= high
      ? 3
      : grains >= moderate
      ? 2
      : grains >= 1
      ? 1
      : 0;
}

/// El aire de una hora: índice europeo y nivel de polen de su día.
class AirPoint {
  const AirPoint({this.aqi, this.pollen, this.pollenKind});

  final double? aqi;
  final int? pollen;
  final Pollen? pollenKind;
}

/// Hasta qué índice europeo el aire es bueno, aceptable, regular, malo y muy malo.
const airBands = [20, 40, 60, 80, 100];

/// De 0, bueno, a 5, pésimo.
int airBand(double aqi) {
  final band = airBands.indexWhere((top) => aqi.round() <= top);
  return band < 0 ? airBands.length : band;
}
