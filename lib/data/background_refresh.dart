import 'package:flutter/foundation.dart';

import '../core/strings.dart';
import '../core/units.dart';
import '../core/weather_failure.dart';
import '../domain/air.dart';
import '../domain/alert_plan.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/landscape.dart';
import '../domain/place.dart';
import '../domain/rain_alert.dart';
import '../domain/rain_summary.dart';
import '../domain/weather_news.dart';
import 'festive_store.dart';
import 'landscape_store.dart';
import 'location_service.dart';
import 'notice_picture.dart';
import 'place_store.dart';
import 'units_store.dart';
import 'weather_alerts.dart';
import 'weather_repository.dart';
import 'widget_cities.dart';
import 'widget_publisher.dart';

/// Lo que hace Cala con la app cerrada: pide la previsión de la última ciudad elegida,
/// deja al día los widgets, también los de una ciudad fija, y, si toca, avisa de la
/// lluvia o de un cambio destacado. Solo mira dónde está el móvil con «Seguir mi ubicación».
class BackgroundRefresh {
  const BackgroundRefresh({
    required this._location,
    required this._places,
    required this._units,
    required this._festive,
    required this._landscape,
    required this._repository,
    required this._publisher,
    required this._cities,
    required this._alerts,
    required this._clock,
    required this._usualUnits,
  });

  final LocationService _location;
  final PlaceStore _places;
  final UnitsStore _units;
  final FestiveStore _festive;
  final LandscapeStore _landscape;
  final WeatherRepository _repository;
  final WidgetPublisher _publisher;
  final WidgetCities _cities;
  final WeatherAlerts _alerts;
  final DateTime Function() _clock;

  /// Las del país del móvil, mientras no se elijan otras.
  final Units _usualUnits;

  /// Dos avisos seguidos por la misma lluvia molestan.
  static const between = Duration(hours: 6);

  /// Fuera del horario elegido no se avisa. Es la hora del móvil.
  static bool isQuiet(DateTime local, [AlertPlan plan = usualPlan]) =>
      local.hour >= plan.to || local.hour < plan.from;

  /// `true` si no se han podido pedir los datos y conviene repetirlo pronto.
  Future<bool> run() async {
    var stored = await _places.read();
    if (stored == null) return false;
    final here = await _moved(stored);
    if (here != null) stored = _with(stored, here);
    final units = await _units.read() ?? _usualUnits;
    final festive = await _festive.read(), landscape = await _landscape.read();
    await _cities.preview(
      stored.all,
      units,
      festive: festive,
      landscape: landscape,
    );
    final load = await _repository.load(stored.all[stored.active]);
    final failure = load.failure;
    // Sin datos nuevos no se cambia de sitio.
    if (failure != null && here != null) return failure != WeatherFailure.limited;
    if (here != null) {
      // Entretanto se ha podido abrir la app y cambiar la lista: manda ella.
      final now = await _places.read();
      if (now == null || now.active != stored.active) return false;
      if (!now.all.any((p) => p.isHere)) return false;
      stored = _with(now, here);
      await _places.write(stored);
      // Del sitio anterior no queda nada.
      await _repository.keepOnly(stored.all);
      await _cities.save(stored.all);
    }
    final forecast = load.forecast;
    await _publisher.publish(
      forecast,
      units,
      festive: festive,
      landscape: landscape,
    );
    await _cities.update(
      stored.all,
      forecast,
      units,
      festive: festive,
      landscape: landscape,
    );
    // Lo guardado basta para rehacer imágenes, pero con datos viejos se avisaría mal.
    if (failure != null) return failure != WeatherFailure.limited;
    await _notify(forecast, units, festive, landscape);
    return false;
  }

  /// Un aviso como mucho, si están encendidos y es hora.
  Future<void> _notify(
    Forecast forecast,
    Units units,
    bool festive,
    LandscapeChoice landscape,
  ) async {
    final now = _clock();
    if (!await _alerts.isOn()) return;
    final plan = await _alerts.plan();
    if (isQuiet(now.toLocal(), plan)) return;
    // De uno en uno: el de la lluvia, que es el más urgente, va antes. El resumen puede
    // esperar a la hora siguiente.
    NoticePicture? picture(DateTime at) {
      try {
        return noticePicture(
          forecast,
          at,
          festive: festive,
          landscape: landscape,
        );
      } catch (e) {
        // El aviso importa más que su dibujo.
        debugPrint('Aviso sin dibujo: $e');
        return null;
      }
    }

    if (await _tellRain(forecast, now, picture)) return;
    if (await _tellNews(forecast, now, units, plan, picture)) return;
    await _tellDaily(forecast, now, units, plan, picture);
  }

  static SavedPlaces _with(SavedPlaces places, Place here) => (
    all: [for (final p in places.all) p.isHere ? here : p],
    active: places.active,
  );

  /// Dónde está ahora «Mi ubicación», si ya no es donde se guardó; si no, `null`. Solo mira
  /// si se ha encendido y si algo la enseña.
  Future<Place?> _moved(SavedPlaces places) async {
    final old = places.all.where((p) => p.isHere).firstOrNull;
    if (old == null || !await _location.follows()) return null;
    if (!identical(places.all[places.active], old) &&
        !await _cities.isPinned(old)) {
      return null;
    }
    final here = await _location.current(closed: true);
    if (here == null) return null;
    final near = here.kmTo(old) < 2;
    // La aproximada baila unos 2 km: no basta para cambiar de nombre.
    if (near && !_location.precise) return null;
    final spot = await _location.nameOf(here);
    if (!near) return spot == null ? here : here.withSpot(spot);
    return spot == null || spot == old.spot ? null : old.withSpot(spot);
  }

  /// `null` si no se sabe dónde está el móvil.
  static String? _city(Forecast f) =>
      f.place.isHere && f.place.spot == null ? null : f.place.name;

  Future<bool> _tellRain(
    Forecast forecast,
    DateTime now,
    NoticePicture? Function(DateTime) picture,
  ) async {
    final rain = rainAhead(forecast, now);
    if (rain == null) return false;
    final last = await _alerts.lastRain();
    if (last != null && rain.start.difference(last).abs() < between) {
      return false;
    }
    await _alerts.showRain(
      tr.rainAlert(rain.sky.label, _city(forecast)),
      tr.rainAlertStart(
        CityTime(forecast.place.timezone).local(rain.start).hour,
      ),
      rain.start,
      channel: tr.weatherAlerts,
      picture: picture(rain.start),
    );
    return true;
  }

  Future<bool> _tellNews(
    Forecast forecast,
    DateTime now,
    Units units,
    AlertPlan plan,
    NoticePicture? Function(DateTime) picture,
  ) async {
    final news = weatherNews(
      forecast,
      now,
      air: plan.air,
      tomorrow: !plan.daily,
    );
    if (news == null || !isNewsworthy(news.kind, now, await _alerts.last())) {
      return false;
    }
    await _alerts.show(
      tr.newsTitle(news.kind, _city(forecast)),
      newsText(news, CityTime(forecast.place.timezone), now, units),
      kind: news.kind,
      now: now,
      until: news.at.add(const Duration(hours: 1)),
      channel: tr.weatherAlerts,
      picture: picture(news.at),
    );
    return true;
  }

  Future<void> _tellDaily(
    Forecast forecast,
    DateTime now,
    Units units,
    AlertPlan plan,
    NoticePicture? Function(DateTime) picture,
  ) async {
    final which = dailyAt(now.toLocal(), plan);
    if (which == null) return;
    final time = CityTime(forecast.place.timezone), today = time.dateOf(now);
    final date = which == Daily.today
        ? today
        : DateTime.utc(today.year, today.month, today.day + 1);
    final id = '${date.toIso8601String().substring(0, 10)} ${which.name}';
    if (await _alerts.lastDaily() == id) return;
    final day = forecast.days
        .where((d) => d.date.isAtSameMomentAs(date))
        .firstOrNull;
    if (day == null) return;
    final noon = time.noonOf(date);
    await _alerts.showDaily(
      tr.dailyTitle(
        which,
        _city(forecast),
        units.degrees(day.min),
        units.degrees(day.max),
      ),
      dailyText(forecast, day, time, now),
      id: id,
      // El de hoy sirve hasta la tarde; el de mañana, hasta que llega el siguiente.
      until: noon.add(Duration(hours: which == Daily.today ? 6 : -2)),
      channel: tr.weatherAlerts,
      picture: picture(noon),
    );
  }

  /// «Nubes y claros. Sin lluvia prevista.» Si llueve, basta con decir cuándo.
  static String dailyText(
    Forecast f,
    DaySummary day,
    CityTime time,
    DateTime now,
  ) {
    final slots = time.slots(day.date, f.hours);
    final isToday = day.date == time.dateOf(now);
    final next = slots.indexWhere((s) => s.timeUtc.isAfter(now));
    final from = isToday && next > 0 ? next - 1 : 0;
    final rain = rainSummary(slots, from: from, today: isToday);
    final falls = slots.skip(from).any((s) => s.point?.sky.isWet ?? false);
    return [
      if (rain == null || !falls) '${day.sign.label}.',
      if (rain != null) '$rain.',
    ].join(' ');
  }

  /// «Mañana, hacia las 17: rachas de 72 km/h.»
  static String newsText(
    WeatherNews news,
    CityTime time,
    DateTime now,
    Units units,
  ) {
    final value = news.value, before = news.before, plant = news.plant;
    if (news.kind == NewsKind.pollen && plant != null && value != null) {
      return '${tr.pollenToday(plant, value.round())}.';
    }
    if (value != null && before != null) {
      return tr.newsMax(
        '${units.temperatureOf(value)}',
        units.degrees(value) - units.degrees(before),
      );
    }
    return tr.newsWhen(
      time.local(news.at).hour,
      today: time.dateOf(news.at) == time.dateOf(now),
      amount: switch (news.kind) {
        NewsKind.gale => '${tr.gustsOf}${units.speed(value!)}',
        NewsKind.heat || NewsKind.frost => '${units.temperatureOf(value!)}',
        NewsKind.air => tr.airIndex(
          value!.round(),
          tr.airLevel(airBand(value)),
        ),
        NewsKind.uv => 'UV ${value!.round()}, ${tr.uvLevel(value.round())}',
        _ => null,
      },
    );
  }
}
