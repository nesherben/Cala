import 'strings.dart';

/// Por qué no hay datos nuevos.
enum WeatherFailure implements Exception {
  offline,
  timeout,
  limited,
  service;

  String get message => switch (this) {
    offline => tr.offline,
    timeout => tr.timeout,
    limited => tr.limited,
    service => tr.serviceDown,
  };
}
