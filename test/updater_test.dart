import 'dart:io';
import 'dart:convert';

import 'package:cala/data/updater.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> file(String name, {String? digest = 'sha256:abc'}) => {
  'name': name,
  'browser_download_url':
      'https://github.com/nesherben/Cala/releases/download/v/$name',
  'digest': digest,
};

void main() {
  test('elige la más nueva del móvil, no la del reloj', () {
    final body = jsonEncode([
      {
        'draft': false,
        'assets': [file('Cala-reloj-9.0.0.apk')],
      },
      {
        'draft': true,
        'assets': [file('Cala-8.0.0.apk')],
      },
      {
        'draft': false,
        // Sin suma no se puede comprobar: no vale.
        'assets': [file('Cala-7.0.0.apk', digest: null)],
      },
      {
        'draft': false,
        'assets': [
          {
            ...file('Cala-6.0.0.apk'),
            'browser_download_url': 'https://example.com/Cala-6.0.0.apk',
          },
        ],
      },
      {
        'draft': false,
        'assets': [file('Cala-1.9.0.apk')],
      },
      {
        'draft': false,
        'assets': [file('Cala-reloj-1.0.1.apk'), file('Cala-1.10.0.apk')],
      },
    ]);
    final r = Updater.parse(body)!;
    expect((r.version, r.sha256), ('1.10.0', 'abc'));
    expect(Updater.parse('[]'), isNull);
  });

  test('en arm64 baja el ligero, y si no está, el completo', () {
    final both = [file('Cala-1.8.0.apk'), file('Cala-1.8.0-arm64.apk')];
    for (final assets in [both, both.reversed.toList()]) {
      final body = jsonEncode([
        {'draft': false, 'assets': assets},
        {
          'draft': false,
          'assets': [file('Cala-1.7.9-arm64.apk')],
        },
      ]);
      expect(
        Updater.parse(body, arm64: true)!.url,
        endsWith('/Cala-1.8.0-arm64.apk'),
      );
      expect(Updater.parse(body)!.url, endsWith('/Cala-1.8.0.apk'));
    }
    final old = jsonEncode([
      {
        'draft': false,
        'assets': [file('Cala-1.7.2.apk')],
      },
    ]);
    expect(Updater.parse(old, arm64: true)!.version, '1.7.2');
  });

  test('compara versiones número a número', () {
    expect(Updater.isNewer('1.10.0', '1.9.9'), isTrue);
    expect(Updater.isNewer('1.4.0', '1.4.0'), isFalse);
    expect(Updater.isNewer('1.4', '1.4.0'), isFalse);
    expect(Updater.isNewer('1.4.0.1', '1.4.0'), isTrue);
  });

  // FileProvider falla si se le da la ruta de un archivo: la 1.4.0 no podía instalar.
  test('las rutas que se prestan a otras aplicaciones son carpetas', () {
    final xml = File('android/app/src/main/res/xml/share_paths.xml')
        .readAsStringSync();
    final paths = RegExp(r' path="([^"]*)"').allMatches(xml);
    expect(paths, hasLength(2));
    for (final p in paths) {
      expect(p[1], endsWith('/'));
    }
  });
}
