import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/strings.dart';
import 'core/units.dart';
import 'core/weather_failure.dart';
import 'data/background_refresh.dart';
import 'domain/landscape.dart';
import 'scene/lcd.dart';
import 'ui/providers.dart';

/// Lo arranca `RefreshJob.kt`, sin pantalla. Pase lo que pase, dice que ha acabado:
/// así Android puede cerrarlo, o repetirlo pronto si ha fallado la red.
Future<void> runInBackground() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final phone = binding.platformDispatcher;
  tr = Strings(pickLanguage(phone.locales.map((l) => l.languageCode)));
  final box = ProviderContainer();
  var again = false;
  try {
    lcd = await box.read(lcdStoreProvider).read();
    townsOn = await box.read(townsStoreProvider).read();
    again = await BackgroundRefresh(
      location: box.read(locationProvider),
      places: box.read(placeStoreProvider),
      units: box.read(unitsStoreProvider),
      festive: box.read(festiveStoreProvider),
      landscape: box.read(landscapeStoreProvider),
      repository: box.read(repositoryProvider),
      publisher: box.read(widgetPublisherProvider),
      cities: box.read(widgetCitiesProvider),
      alerts: box.read(weatherAlertsProvider),
      clock: box.read(clockProvider),
      usualUnits: Units.of(phone.locale.countryCode),
    ).run();
  } on WeatherFailure catch (e) {
    again = e != WeatherFailure.limited;
  } catch (e) {
    debugPrint('Sin actualizar en segundo plano: $e');
  } finally {
    box.dispose();
    await const MethodChannel('cala/platform')
        .invokeMethod<void>('done', again);
  }
}
