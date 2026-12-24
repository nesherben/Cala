import '../../core/strings.dart';
import '../../core/units.dart';
import '../../core/weather_failure.dart';
import '../../domain/city_time.dart';
import '../../domain/feast.dart';
import '../../domain/forecast.dart';
import '../../domain/landscape.dart';
import '../../domain/place.dart';
import '../../domain/rain_summary.dart';
import '../../domain/scene_mapping.dart';
import '../../domain/sky_kind.dart';
import '../../scene/scene_params.dart';

/// Todo lo que se ve con datos: el día y la hora elegidos ya resueltos.
class ForecastView {
  ForecastView._(
    this.forecast,
    this.city,
    this.days,
    this.todayIndex,
    this.dayIndex,
    this.slots,
    this.slotIndex,
    this.now,
  );

  /// `null` si a la previsión ya no le quedan días: demasiado vieja.
  static ForecastView? of(
    Forecast forecast,
    DateTime now, {
    DateTime? date,
    int? slotIndex,
  }) {
    final city = CityTime(forecast.place.timezone);
    final today = city.dateOf(now);
    final days = [
      for (final d in forecast.days)
        if (today.difference(d.date).inDays <= Forecast.pastDays) d,
    ];
    final first = days.indexWhere((d) => !d.date.isBefore(today));
    // Un día de adelanto se acepta: el reloj del móvil puede ir algo atrasado
    // justo a medianoche.
    if (first < 0 || days[first].date.difference(today).inDays > 1) {
      return null;
    }
    var day = date == null ? first : days.indexWhere((d) => d.date == date);
    if (day < 0) day = first;
    final slots = city.slots(days[day].date, forecast.hours);
    final view = ForecastView._(
      forecast,
      city,
      days,
      first,
      day,
      slots,
      (slotIndex ?? 0).clamp(0, slots.length - 1),
      now,
    );
    return slotIndex == null && day == first ? view._at(view.nowIndex) : view;
  }

  final Forecast forecast;
  final CityTime city;

  /// Los anteriores a hoy que se conozcan, hoy y los siguientes.
  final List<DaySummary> days;
  final int todayIndex, dayIndex;
  final List<HourSlot> slots;
  final int slotIndex;
  final DateTime now;

  ForecastView _at(int i) =>
      ForecastView._(forecast, city, days, todayIndex, dayIndex, slots, i, now);

  DaySummary get day => days[dayIndex];
  HourSlot get slot => slots[slotIndex];
  HourPoint? get point => slot.point;
  bool get isToday => dayIndex == todayIndex;
  bool get isPast => dayIndex < todayIndex;

  /// La hora actual dentro de las de hoy.
  late final int nowIndex = slots
      .lastIndexWhere((s) => !s.timeUtc.isAfter(now))
      .clamp(0, slots.length - 1);
  bool get isNow => isToday && slotIndex == nowIndex;

  /// «Lluvia de 17 a 19», para el día elegido.
  /// Solo si hay bastante para que se note. Es el mismo todo el día.
  String? get pollen {
    for (final s in slots) {
      final level = s.point?.pollen, kind = s.point?.pollenKind;
      if (level != null && kind != null && level > 1) {
        return tr.pollenToday(kind, level);
      }
    }
    return null;
  }

  String? get rain => rainSummary(
    slots,
    from: isToday ? nowIndex : 0,
    today: isToday,
    past: isPast,
  );

  SkyKind? get sky => point?.sky;
  String get skyLabel => sky?.label ?? tr.noData;

  /// «hoy», «ayer», «sábado» o, de los pasados, «lunes 21».
  String get dayName => switch (dayIndex - todayIndex) {
    0 => tr.today.toLowerCase(),
    -1 => tr.yesterday.toLowerCase(),
    < 0 => '${tr.weekday(day.date)} ${day.date.day}',
    _ => tr.weekday(day.date),
  };
  SceneParams scene(
    Units units, {
    FeastDay? feast,
    Landscape land = Landscape.cove,
  }) => sceneFor(
    city,
    forecast.place,
    day,
    slot,
    units: units,
    feast: feast,
    land: land,
  );

  /// Lo que se celebra ese día en esa ciudad, o la estación.
  late final FeastDay? feast = feastAt(city, forecast.place, day);

  double get moon => nightPhase(city, day, slot);

  /// «16 horas, 18 grados, lluvia», para TalkBack.
  String spoken(int i, Units units) {
    final s = slots[i], p = s.point;
    final hour = tr.hours(s.hour);
    if (p == null) return '$hour, ${tr.noData.toLowerCase()}';
    return '$hour, ${tr.degrees(units.degrees(p.temp))}, '
        '${p.sky.label.toLowerCase()}';
  }

  /// Posición de la misma hora de reloj en otro día.
  int sameHour(DateTime date) {
    final other = city.slots(date, const []);
    final i = other.indexWhere((s) => s.hour == slot.hour);
    // La hora que se salta al adelantar el reloj: la siguiente.
    return i >= 0 ? i : other.indexWhere((s) => s.hour > slot.hour);
  }
}

class HomeState {
  const HomeState({
    this.starting = false,
    this.places = const [],
    this.place,
    this.forecast,
    this.view,
    this.failure,
    this.loading = false,
    this.playing = false,
  });

  /// Aún no se sabe si hay ciudad guardada.
  final bool starting;

  /// Las ciudades guardadas, en el orden en que se añadieron.
  final List<Place> places;

  /// La que se está viendo: una de [places].
  final Place? place;

  /// Lo último recibido, aunque ya no dé para una vista.
  final Forecast? forecast;
  final ForecastView? view;
  final WeatherFailure? failure;
  final bool loading, playing;

  HomeState copy({
    List<Place>? places,
    ForecastView? view,
    bool? loading,
    bool? playing,
  }) => HomeState(
    places: places ?? this.places,
    place: place,
    forecast: forecast,
    view: view ?? this.view,
    failure: failure,
    loading: loading ?? this.loading,
    playing: playing ?? this.playing,
  );
}
