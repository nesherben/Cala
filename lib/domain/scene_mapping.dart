import '../scene/scene_params.dart';
import 'city_time.dart';
import 'forecast.dart';
import 'sky_kind.dart';

/// Traduce una hora de la previsión a lo que entiende la escena.
SceneParams sceneFor(CityTime city, DaySummary day, HourSlot slot) {
  final p = slot.point;
  final rise = day.sunrise, set = day.sunset;
  final (sunrise, sunset) = rise != null && set != null
      ? (city.clockHours(rise, day.date), city.clockHours(set, day.date))
      // Sin amanecer ni anochecer: horas fuera del día, para que la escena se
      // quede siempre de día o siempre de noche.
      : day.alwaysUp
      ? (-2.0, 26.0)
      : (36.0, -12.0);
  return SceneParams(
    hour: slot.hour.toDouble(),
    sky: p?.sky ?? SkyKind.clear,
    cloud: p?.cloud ?? 0,
    windKmh: p?.windKmh ?? 10,
    sunrise: sunrise,
    sunset: sunset,
    temperature: p?.temp.round(),
  );
}
