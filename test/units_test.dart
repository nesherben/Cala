import 'package:cala/core/strings.dart';
import 'package:cala/core/units.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada país con sus unidades', () {
    expect(Units.of('ES'), const Units());
    expect(Units.of(null), const Units());
    expect(Units.of('us').temperature, TemperatureUnit.fahrenheit);
    expect(Units.of('US').rain, RainUnit.inch);
    // En el Reino Unido: grados Celsius y millas.
    expect(Units.of('GB'), const Units(wind: WindUnit.mph));
    expect(Units.of('NO').wind, WindUnit.ms);
  });

  test('convierte y redondea', () {
    const usa = Units(
      temperature: TemperatureUnit.fahrenheit,
      wind: WindUnit.mph,
      rain: RainUnit.inch,
    );
    expect(usa.degrees(0), 32);
    expect(usa.degrees(-40), -40);
    expect(usa.degrees(37.8), 100);
    expect('${usa.speed(100)}', '62 mph');
    expect('${const Units(wind: WindUnit.ms).speed(36)}', '10 m/s');
    expect('${const Units(wind: WindUnit.kn).speed(37)}', '20 kn');
    expect('${usa.temperatureOf(0)}', '32°F');
    tr = const Strings('en');
    addTearDown(() => tr = const Strings('es'));
    expect('${usa.amount(25.4)}', '1.00 in');
    expect('${usa.amount(0)}', '0.00 in');
    expect('${usa.amount(.1)}', '<0.01 in');
    tr = const Strings('es');
    expect('${const Units().amount(1.44)}', '1,4 mm');
  });
}
