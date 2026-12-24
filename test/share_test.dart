import 'dart:io';
import 'dart:ui' as ui;

import 'package:cala/data/image_sharer.dart';
import 'package:cala/data/open_meteo_api.dart';
import 'package:cala/domain/place.dart';
import 'package:cala/ui/home/home_state.dart';
import 'package:cala/ui/share/share_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('CalaPixel')
      ..addFont(rootBundle.load('assets/fonts/CalaPixel-Regular.ttf'));
    await font.load();
  });

  ForecastView view(DateTime now) => ForecastView.of(
    OpenMeteoApi.parse(
      File('test/data/open_meteo_madrid.json').readAsStringSync(),
      Place(name: 'Madrid', lat: 40.42, lon: -3.7, timezone: 'Europe/Madrid'),
      now,
    ),
    now,
  )!;

  /// Para mirarlas: `flutter test --dart-define=SHARE_OUT=carpeta`.
  const out = String.fromEnvironment('SHARE_OUT');

  testWidgets('la imagen mide 1080×1350, con y sin lugar', (tester) async {
    final evening = view(DateTime.utc(2026, 12, 23, 21, 30));
    final day = view(DateTime.utc(2026, 12, 23, 11, 30));
    for (final (name, v, city) in [
      ('largo', evening, 'Las Palmas de Gran Canaria'),
      ('larguisimo', day, 'Llanfairpwllgwyngyllgogerychwyrndrobwllllantysilio'),
      ('sin_lugar', evening, null),
    ]) {
      await tester.runAsync(() async {
        final png = await renderShareCard(v, city: city);
        final codec = await ui.instantiateImageCodec(png);
        final image = (await codec.getNextFrame()).image;
        expect((image.width, image.height), (1080, 1350));
        if (out.isNotEmpty) File('$out/share_$name.png').writeAsBytesSync(png);
      });
    }
  });

  testWidgets('en «Ahora» pone la hora al minuto', (tester) async {
    final now = DateTime.utc(2026, 12, 23, 11, 37), v = view(now);
    await tester.runAsync(() async {
      final exact = await renderShareCard(v, now: now);
      if (out.isNotEmpty) File('$out/share_ahora.png').writeAsBytesSync(exact);
      final later = now.add(const Duration(minutes: 1));
      expect(await renderShareCard(v, now: later), isNot(exact));
      // Otra hora elegida no depende de la que sea.
      final other = ForecastView.of(
        v.forecast,
        now,
        slotIndex: v.slotIndex + 1,
      )!;
      expect(
        await renderShareCard(other, now: now),
        await renderShareCard(other, now: later),
      );
    });
  });

  testWidgets('borra las imágenes viejas y conserva las recientes', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('cala');
    addTearDown(() => folder.deleteSync(recursive: true));
    final names = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('cala/platform'),
      (call) async {
        names.add(call.arguments);
        return null;
      },
    );
    Directory('${folder.path}/share').createSync();
    final old = File('${folder.path}/share/cala-1.png')
      ..writeAsStringSync('x')
      ..setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 2)));
    final recent = File('${folder.path}/share/cala-2.png')
      ..writeAsStringSync('x');
    await tester.runAsync(
      () => ImageSharer(() async => folder).share(Uint8List(3)),
    );
    expect(old.existsSync(), isFalse);
    expect(recent.existsSync(), isTrue);
    expect(File('${folder.path}/share/${names.single}').lengthSync(), 3);
  });
}
