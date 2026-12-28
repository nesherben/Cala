import 'package:cala/domain/landscape.dart';
import 'package:cala/scene/painters/land_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada ciudad con fondo propio se reconoce en su centro y no fuera', () {
    for (final t in Town.values) {
      expect(Town.at(t.lat, t.lon), t);
      expect(Town.at(t.lat + t.reach / 111.2 + .02, t.lon), isNull);
      expect(
        housesOf(Landscape(LandKind.city, town: t)).any((h) => h.$2),
        isTrue,
        reason: '${t.name} sin casas en los widgets',
      );
    }
    // Vecinas con nombre propio, que no son la de al lado.
    for (final (name, lat, lon) in const [
      ('Almada', 38.679, -9.157),
      ('Belén', 31.705, 35.202),
      ('Sharjah', 25.346, 55.421),
      ('Osaka', 34.694, 135.502),
      ('Badalona', 41.450, 2.247),
      ('Shenzhen', 22.543, 114.058),
      ('Potsdam', 52.391, 13.064),
      ('Oakland', 37.804, -122.271),
    ]) {
      expect(Town.at(lat, lon), isNull, reason: name);
    }
  });
}
