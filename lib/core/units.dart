import 'strings.dart';

enum TemperatureUnit {
  celsius('°C'),
  fahrenheit('°F');

  const TemperatureUnit(this.symbol);
  final String symbol;
}

enum WindUnit {
  kmh('km/h', 1),
  mph('mph', 1.609344),
  ms('m/s', 3.6);

  const WindUnit(this.symbol, this.size);
  final String symbol;

  /// Cuántos km/h son una unidad.
  final double size;
}

enum RainUnit {
  mm('mm'),
  inch('in');

  const RainUnit(this.symbol);
  final String symbol;
}

/// Las unidades en que se enseña el tiempo. Los datos van siempre en °C, km/h y mm:
/// solo se convierten al escribirlos.
class Units {
  const Units({
    this.temperature = TemperatureUnit.celsius,
    this.wind = WindUnit.kmh,
    this.rain = RainUnit.mm,
  });

  /// Las habituales en un país, por su código de dos letras.
  factory Units.of(String? country) => switch (country?.toUpperCase()) {
    'US' ||
    'PR' ||
    'GU' ||
    'VI' ||
    'AS' ||
    'MP' ||
    'UM' || // EE. UU.
    'BS' ||
    'BZ' ||
    'KY' ||
    'PW' ||
    'FM' ||
    'MH' ||
    'LR' => const Units(
      temperature: TemperatureUnit.fahrenheit,
      wind: WindUnit.mph,
      rain: RainUnit.inch,
    ),
    'GB' => const Units(wind: WindUnit.mph),
    'SE' ||
    'NO' ||
    'DK' ||
    'FI' ||
    'IS' ||
    'RU' ||
    'JP' ||
    'KR' => const Units(wind: WindUnit.ms),
    _ => const Units(),
  };

  final TemperatureUnit temperature;
  final WindUnit wind;
  final RainUnit rain;

  Units copy({TemperatureUnit? temperature, WindUnit? wind, RainUnit? rain}) =>
      Units(
        temperature: temperature ?? this.temperature,
        wind: wind ?? this.wind,
        rain: rain ?? this.rain,
      );

  int degrees(double celsius) => switch (temperature) {
    TemperatureUnit.celsius => celsius.round(),
    TemperatureUnit.fahrenheit => (celsius * 1.8 + 32).round(),
  };

  String speed(double kmh) => '${(kmh / wind.size).round()} ${wind.symbol}';

  String amount(double mm) {
    if (rain == RainUnit.mm) return '${tr.decimal(mm)} ${rain.symbol}';
    final inches = mm / 25.4;
    // Una llovizna no debe parecer que no llueve.
    return mm > 0 && inches < .005
        ? '<${tr.decimal(.01, 2)} ${rain.symbol}'
        : '${tr.decimal(inches, 2)} ${rain.symbol}';
  }

  @override
  bool operator ==(Object other) =>
      other is Units &&
      other.temperature == temperature &&
      other.wind == wind &&
      other.rain == rain;

  @override
  int get hashCode => Object.hash(temperature, wind, rain);
}
