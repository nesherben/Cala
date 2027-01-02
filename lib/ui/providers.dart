import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/trusted_client.dart';
import '../data/air_quality_api.dart';
import '../data/app_link.dart';
import '../data/app_version.dart';
import '../data/back_gesture.dart';
import '../data/backup_store.dart';
import '../data/battery.dart';
import '../data/climate_api.dart';
import '../data/diary_file.dart';
import '../data/diary_store.dart';
import '../data/drive_backup.dart';
import '../data/festive_store.dart';
import '../data/geocoding_api.dart';
import '../data/image_sharer.dart';
import '../data/landscape_store.dart';
import '../data/lcd_store.dart';
import '../data/location_service.dart';
import '../data/marine_api.dart';
import '../data/met_norway_api.dart';
import '../data/open_meteo_api.dart';
import '../data/place_store.dart';
import '../data/share_store.dart';
import '../data/sound_player.dart';
import '../data/sound_store.dart';
import '../data/towns_store.dart';
import '../data/units_store.dart';
import '../data/updater.dart';
import '../data/wallpaper.dart';
import '../data/wallpaper_look.dart';
import '../data/weather_alerts.dart';
import '../data/weather_cache.dart';
import '../data/weather_notice.dart';
import '../data/weather_repository.dart';
import '../data/widget_cities.dart';
import '../data/widget_pinner.dart';
import '../data/widget_publisher.dart';

/// Correo que MET Norway exige en cada petición. Se pasa al compilar:
/// `--dart-define=MET_CONTACT=correo`. Vacío, el respaldo queda apagado.
const metContact = String.fromEnvironment('MET_CONTACT');

final clockProvider = Provider<DateTime Function()>(
  (_) =>
      () => DateTime.now().toUtc(),
);

final httpProvider = Provider<http.Client>((ref) {
  final client = trustedClient();
  ref.onDispose(client.close);
  return client;
});

final repositoryProvider = Provider<WeatherRepository>((ref) {
  final client = ref.watch(httpProvider);
  return WeatherRepository(
    openMeteo: OpenMeteoApi(client),
    metNorway: MetNorwayApi(client, contact: metContact),
    cache: ref.watch(weatherCacheProvider),
    clock: ref.watch(clockProvider),
    air: AirQualityApi(client),
    sea: MarineApi(client),
    cities: ref.watch(geocodingProvider),
    climate: ClimateApi(client, ref.watch(clockProvider)),
  );
});

final weatherCacheProvider = Provider<WeatherCache>(
  (_) => WeatherCache(getApplicationSupportDirectory),
);
final geocodingProvider = Provider<GeocodingApi>(
  (ref) => GeocodingApi(ref.watch(httpProvider)),
);
final backGestureProvider = Provider<BackGesture>((_) => BackGesture());
final locationProvider = Provider<LocationService>((_) => LocationService());
final imageSharerProvider = Provider<ImageSharer>(
  (_) => ImageSharer(getTemporaryDirectory),
);
final placeStoreProvider = Provider<PlaceStore>((_) => PlaceStore());
final unitsStoreProvider = Provider<UnitsStore>((_) => UnitsStore());
final shareStoreProvider = Provider<ShareStore>((_) => ShareStore());
final landscapeStoreProvider = Provider<LandscapeStore>(
  (_) => LandscapeStore(),
);
final festiveStoreProvider = Provider<FestiveStore>((_) => FestiveStore());
final lcdStoreProvider = Provider<LcdStore>((_) => LcdStore());

final townsStoreProvider = Provider<TownsStore>((_) => TownsStore());
final diaryStoreProvider = Provider<DiaryStore>(
  (_) => DiaryStore(getApplicationSupportDirectory),
);

/// `null` en la versión de GitHub: sin Google no hay copia.
final driveBackupProvider = Provider<DriveBackup?>(
  (ref) => hasDrive ? DriveBackup(ref.watch(httpProvider)) : null,
);
final diaryFileProvider = Provider<DiaryFile>((_) => DiaryFile());
final backupStoreProvider = Provider<BackupStore>((_) => BackupStore());
final appLinkProvider = Provider<AppLink>((_) => AppLink());
final weatherAlertsProvider = Provider<WeatherAlerts>((_) => WeatherAlerts());
final batteryProvider = Provider<Battery>((_) => Battery());
final weatherNoticeProvider = Provider<WeatherNotice>((_) => WeatherNotice());
final soundStoreProvider = Provider<SoundStore>((_) => SoundStore());
final soundPlayerProvider = Provider<SoundPlayer>((_) => SoundPlayer());

final widgetPinnerProvider = Provider<WidgetPinner>((_) => WidgetPinner());
final canAddWidgetsProvider = FutureProvider<bool>(
  (ref) => ref.watch(widgetPinnerProvider).canAdd(),
);

/// Se vuelve a mirar al volver a la aplicación.
final placedWidgetsProvider = FutureProvider<List<PlacedWidget>>(
  (ref) => ref.watch(widgetPinnerProvider).placed(),
);

final wallpaperProvider = Provider<Wallpaper>((_) => Wallpaper());
final wallpaperLookProvider = Provider<WallpaperLookStore>(
  (_) => WallpaperLookStore(getApplicationSupportDirectory),
);
final wallpaperInfoProvider = FutureProvider<WallpaperInfo?>(
  (ref) => ref.watch(wallpaperProvider).info(),
);

final appVersionProvider = FutureProvider<String?>((_) => readAppVersion());

/// `null` en la versión de Google Play, donde actualiza la tienda.
final updaterProvider = Provider<Updater?>(
  (ref) => selfUpdates ? Updater(ref.watch(httpProvider)) : null,
);
final widgetPublisherProvider = Provider<WidgetPublisher>(
  (_) => WidgetPublisher(getApplicationSupportDirectory),
);
final widgetCitiesProvider = Provider<WidgetCities>(
  (ref) => WidgetCities(
    getApplicationSupportDirectory,
    ref.watch(repositoryProvider),
    ref.watch(widgetPublisherProvider),
  ),
);
