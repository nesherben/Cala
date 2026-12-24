import 'strings.dart';

enum TemperatureUnit {
  celsius('°C'),
  fahrenheit('°F');

  const TemperatureUnit(this.symbol);
  final String symbol;

  /// Sin el grado: «C» o «F».
  String get letter => symbol.substring(1);
}

enum WindUnit {
  kmh('km/h', 1),
  mph('mph', 1.609344),
  ms('m/s', 3.6),
  kn('kn', 1.852);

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

/// Un valor y su unidad, que se escribe al lado y más pequeña.
class Measure {
  const Measure(this.value, [this.unit = '']);

  final String value;

  /// Con el espacio de delante, si lo lleva.
  final String unit;

  @override
  String toString() => '$value$unit';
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

  Measure temperatureOf(double celsius) =>
      Measure('${degrees(celsius)}°', temperature.letter);

  Measure speed(double kmh) =>
      Measure('${(kmh / wind.size).round()}', ' ${wind.symbol}');

  Measure amount(double mm) {
    final unit = ' ${rain.symbol}';
    if (rain == RainUnit.mm) return Measure(tr.decimal(mm), unit);
    final inches = mm / 25.4;
    // Una llovizna no debe parecer que no llueve.
    return mm > 0 && inches < .005
        ? Measure('<${tr.decimal(.01, 2)}', unit)
        : Measure(tr.decimal(inches, 2), unit);
  }

  bool get _feet => rain == RainUnit.inch;

  /// Altura de las olas.
  Measure wave(double metres) => _feet
      ? Measure(tr.decimal(metres / .3048), ' ft')
      : Measure(tr.decimal(metres), ' m');

  /// Nieve en el suelo.
  Measure snow(double metres) => _feet
      ? Measure('${(metres / .0254).round()}', ' in')
      : Measure('${(metres * 100).round()}', ' cm');

  Measure pressure(double hpa) => _feet
      ? Measure(tr.decimal(hpa / 33.8639, 2), ' inHg')
      : Measure('${hpa.round()}', ' hPa');

  Measure distance(double metres) {
    final miles = wind == WindUnit.mph;
    final far = metres / (miles ? 1609.344 : 1000);
    return Measure(
      far < 10 ? tr.decimal(far) : '${far.round()}',
      miles ? ' mi' : ' km',
    );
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
