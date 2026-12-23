import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/geocoding_api.dart';
import '../data/image_sharer.dart';
import '../data/location_service.dart';
import '../data/met_norway_api.dart';
import '../data/open_meteo_api.dart';
import '../data/place_store.dart';
import '../data/weather_cache.dart';
import '../data/weather_repository.dart';
import '../data/widget_publisher.dart';

/// Correo que MET Norway exige en cada petición. Se pasa al compilar:
/// `--dart-define=MET_CONTACT=correo`. Vacío, el respaldo queda apagado.
const metContact = String.fromEnvironment('MET_CONTACT');

final clockProvider = Provider<DateTime Function()>(
  (_) =>
      () => DateTime.now().toUtc(),
);

final httpProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final repositoryProvider = Provider<WeatherRepository>((ref) {
  final client = ref.watch(httpProvider);
  return WeatherRepository(
    openMeteo: OpenMeteoApi(client),
    metNorway: MetNorwayApi(client, contact: metContact),
    cache: WeatherCache(getApplicationSupportDirectory),
    clock: ref.watch(clockProvider),
  );
});

final geocodingProvider = Provider<GeocodingApi>(
  (ref) => GeocodingApi(ref.watch(httpProvider)),
);
final locationProvider = Provider<LocationService>((_) => LocationService());
final imageSharerProvider = Provider<ImageSharer>(
  (_) => ImageSharer(getTemporaryDirectory),
);
final placeStoreProvider = Provider<PlaceStore>((_) => PlaceStore());
final widgetPublisherProvider = Provider<WidgetPublisher>(
  (_) => WidgetPublisher(getApplicationSupportDirectory),
);
