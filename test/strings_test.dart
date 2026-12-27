import 'dart:io';

import 'package:cala/core/strings.dart';
import 'package:cala/core/weather_failure.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const es = Strings('es'), en = Strings('en');
  tearDown(() => tr = es);

  test('el idioma sale del móvil y, si no lo hay, inglés', () {
    expect(pickLanguage(['es']), 'es');
    expect(pickLanguage(['en', 'es']), 'en');
    expect(pickLanguage(['fr']), 'en');
    expect(pickLanguage([]), 'en');
    // El móvil lleva los idiomas por orden: catalán y, después, español.
    expect(pickLanguage(['ca', 'es', 'en']), 'es');
  });

  test('las fechas y los avisos en los dos idiomas', () {
    final t = DateTime(2026, 12, 21, 11, 40),
        one = DateTime(2026, 12, 21, 1, 5);
    expect(es.longDate(t), 'Lunes 21 de diciembre');
    expect(en.longDate(t), 'Monday, December 21');
    expect((es.shortWeekday(t), en.shortWeekday(t)), ('Lun', 'Mon'));
    expect(es.updated(t, today: true), 'Actualizado a las 11:40');
    expect(es.updated(one, today: true), 'Actualizado a la 01:05');
    expect(es.dataFrom(t, today: true), 'Datos de las 11:40');
    expect(es.dataFrom(t, today: false), 'Datos del lunes 21 a las 11:40');
    expect(en.updated(t, today: true), 'Updated at 11:40');
    expect(en.dataFrom(t, today: true), 'Data from 11:40');
    expect(en.dataFrom(t, today: false), 'Data from Monday 21 at 11:40');
    expect(es.degrees(-1), 'menos 1 grado');
    expect(en.degrees(5), '5 degrees');
    expect(es.newsMax('14°C', -8), 'Máxima de 14°C, 8° menos que hoy.');
    expect(es.newsMax('20°C', -1), 'Máxima de 20°C.');
    expect(
      en.newsWhen(17, today: false, amount: '37°C'),
      'Tomorrow, around 17:00: 37°C.',
    );
  });

  test('cielos, fallos y ubicación siguen al idioma elegido', () {
    final here = Place(
      name: Place.hereName,
      lat: 1,
      lon: 1,
      timezone: 'UTC',
      isHere: true,
    );
    expect(here.name, 'Mi ubicación');
    tr = en;
    expect(here.name, 'My location');
    expect(SkyKind.partly.label, 'Partly cloudy');
    expect(WeatherFailure.offline.message, 'No connection');
  });

  test('cada texto de privacidad tiene su resumen', () {
    for (final s in const [es, en]) {
      expect(s.privacyShort, hasLength(s.privacyTexts.length - 1));
    }
  });

  test('el widget tiene los mismos textos en los dos idiomas', () {
    List<String> names(String folder) => [
      for (final m in RegExp('name="([a-z_]+)"').allMatches(
        File('android/app/src/main/res/$folder/strings.xml').readAsStringSync(),
      ))
        m[1]!,
    ];
    expect(names('values-es'), names('values'));
    // Los cielos del widget se llaman como en la aplicación.
    for (final s in const [en, es]) {
      final xml = File(
        'android/app/src/main/res/${s.code == 'es' ? 'values-es' : 'values'}/strings.xml',
      ).readAsStringSync();
      tr = s;
      for (final sky in SkyKind.values) {
        expect(xml, contains('name="sky_${sky.name}">${sky.label}<'));
      }
    }
  });
}
