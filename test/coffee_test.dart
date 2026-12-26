import 'package:cala/support/coffee_art.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la taza de café no cambia de medida y cierra la vuelta', () {
    for (var f = 0; f < coffeeFrames; f++) {
      final rows = coffeeFrame(f);
      expect(rows, hasLength(coffeeHigh));
      expect(rows.every((r) => r.length == coffeeWide), isTrue);
      // El gato siempre se ve, aunque solo sean las orejas.
      expect(rows.join(), contains('#'));
    }
    expect(coffeeFrame(coffeeFrames), coffeeFrame(0));
  });
}
