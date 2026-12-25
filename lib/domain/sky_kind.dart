import '../core/strings.dart';

/// De menos a más severo: el índice sirve para resumir un día.
enum SkyKind {
  clear,
  partly,
  cloudy,
  fog,
  rain,
  snow,
  storm;

  String get label => switch (this) {
    clear => tr.clear,
    partly => tr.partly,
    cloudy => tr.cloudy,
    fog => tr.fog,
    rain => tr.rain,
    snow => tr.snow,
    storm => tr.storm,
  };

  /// Nubes de ese cielo cuando no se sabe más, de 0 a 100.
  double get usualCloud => switch (this) {
    clear => 5,
    partly => 45,
    cloudy => 100,
    fog => 80,
    rain || snow => 90,
    storm => 95,
  };

  bool get isWet => index >= SkyKind.rain.index;

  /// Códigos WMO de Open-Meteo.
  static SkyKind fromWmo(int code) => switch (code) {
    0 || 1 => clear,
    2 => partly,
    3 => cloudy,
    45 || 48 => fog,
    >= 95 => storm,
    >= 71 && <= 77 || 85 || 86 => snow,
    >= 51 => rain,
    _ => cloudy,
  };

  /// Símbolos de MET Norway, comprobados en este orden.
  static SkyKind fromMetSymbol(String s) {
    if (s.contains('thunder')) return storm;
    if (s.contains('snow') || s.contains('sleet')) return snow;
    if (s.contains('rain')) return rain;
    if (s.contains('fog')) return fog;
    if (s.startsWith('cloudy')) return cloudy;
    if (s.contains('partlycloudy')) return partly;
    if (s.contains('clearsky') || s.contains('fair')) return clear;
    return cloudy;
  }
}
