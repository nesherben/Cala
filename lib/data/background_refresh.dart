import 'package:flutter/foundation.dart';

import '../core/strings.dart';
import '../core/units.dart';
import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/rain_alert.dart';
import '../domain/weather_news.dart';
import 'festive_store.dart';
import 'landscape_store.dart';
import 'notice_picture.dart';
import 'place_store.dart';
import 'rain_alerts.dart';
import 'units_store.dart';
import 'weather_alerts.dart';
import 'weather_repository.dart';
import 'widget_cities.dart';
import 'widget_publisher.dart';

/// Lo que hace Cala con la app cerrada: pide la previsión de la última ciudad elegida,
/// deja al día los widgets, también los de una ciudad fija, y, si toca, avisa de la
/// lluvia o de un cambio destacado. No mira dónde está el móvil.
class BackgroundRefresh {
  const BackgroundRefresh({
    required this._places,
    required this._units,
    required this._festive,
    required this._landscape,
    required this._repository,
    required this._publisher,
    required this._cities,
    required this._alerts,
    required this._news,
    required this._clock,
    required this._usualUnits,
  });

  final PlaceStore _places;
  final UnitsStore _units;
  final FestiveStore _festive;
  final LandscapeStore _landscape;
  final WeatherRepository _repository;
  final WidgetPublisher _publisher;
  final WidgetCities _cities;
  final RainAlerts _alerts;
  final WeatherAlerts _news;
  final DateTime Function() _clock;

  /// Las del país del móvil, mientras no se elijan otras.
  final Units _usualUnits;

  /// Dos avisos seguidos por la misma lluvia molestan.
  static const between = Duration(hours: 6);

  /// De noche no se avisa: de las 22 a las 8 en la hora del móvil.
  static bool isQuiet(DateTime local) => local.hour >= 22 || local.hour < 8;

  Future<void> run() async {
    final stored = await _places.read();
    if (stored == null) return;
    final load = await _repository.load(stored.all[stored.active]);
    // Sin red se queda lo que había: con datos viejos se avisaría mal.
    if (load.failure != null) return;
    final forecast = load.forecast;
    final units = await _units.read() ?? _usualUnits;
    final festive = await _festive.read(), landscape = await _landscape.read();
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
    final now = _clock();
    if (isQuiet(now.toLocal())) return;
    // De uno en uno: el de la lluvia, que es el más urgente, va antes.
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
    await _tellNews(forecast, now, units, picture);
  }

  /// `null` si no se sabe dónde está el móvil.
  static String? _city(Forecast f) =>
      f.place.isHere && f.place.spot == null ? null : f.place.name;

  Future<bool> _tellRain(
    Forecast forecast,
    DateTime now,
    NoticePicture? Function(DateTime) picture,
  ) async {
    if (!await _alerts.isOn()) return false;
    final rain = rainAhead(forecast, now);
    if (rain == null) return false;
    final last = await _alerts.last();
    if (last != null && rain.start.difference(last).abs() < between) {
      return false;
    }
    await _alerts.show(
      tr.rainAlert(rain.sky.label, _city(forecast)),
      tr.rainAlertStart(
        CityTime(forecast.place.timezone).local(rain.start).hour,
      ),
      rain.start,
      channel: tr.rainAlerts,
      picture: picture(rain.start),
    );
    return true;
  }

  Future<void> _tellNews(
    Forecast forecast,
    DateTime now,
    Units units,
    NoticePicture? Function(DateTime) picture,
  ) async {
    if (!await _news.isOn()) return;
    final news = weatherNews(forecast, now);
    if (news == null || !isNewsworthy(news.kind, now, await _news.last())) {
      return;
    }
    await _news.show(
      tr.newsTitle(news.kind, _city(forecast)),
      newsText(news, CityTime(forecast.place.timezone), now, units),
      kind: news.kind,
      now: now,
      until: news.at.add(const Duration(hours: 1)),
      channel: tr.newsAlerts,
      picture: picture(news.at),
    );
  }

  /// «Mañana, hacia las 17: rachas de 72 km/h.»
  static String newsText(
    WeatherNews news,
    CityTime time,
    DateTime now,
    Units units,
  ) {
    final value = news.value, before = news.before;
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
        _ => null,
      },
    );
  }
}
