import 'package:flutter/services.dart';

import '../domain/alert_plan.dart';
import '../domain/weather_news.dart';
import 'notice_picture.dart';

/// Los avisos del tiempo: la lluvia que está al caer y lo destacado de hoy y mañana. Si están
/// encendidos se guarda en el lado nativo, que también lo consulta para programar las
/// actualizaciones con la app cerrada.
class WeatherAlerts {
  static const _platform = MethodChannel('cala/platform');

  Future<bool> isOn() async {
    try {
      return await _platform.invokeMethod<bool>('weatherAlerts') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Al encenderlos, Android puede preguntar. Devuelve si han quedado encendidos.
  Future<bool> set(bool on) async {
    try {
      return await _platform.invokeMethod<bool>('setWeatherAlerts', on) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// La hora a la que empezaba la lluvia del último aviso.
  Future<DateTime?> lastRain() async {
    final ms = await _platform.invokeMethod<int>('lastRainAlert') ?? 0;
    return ms == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// [channel] es como se llaman los avisos en los ajustes de Android.
  Future<void> showRain(
    String title,
    String text,
    DateTime start, {
    required String channel,
    NoticePicture? picture,
  }) => _platform.invokeMethod<void>('showRainAlert', {
    ..._content(title, text, channel, picture),
    'start': start.millisecondsSinceEpoch,
  });

  Future<LastNews?> last() async {
    final saved = await _platform.invokeMethod<String>('lastWeatherNews');
    final [name, at, ...] = (saved ?? ' 0').split(' ');
    final kind = NewsKind.values.asNameMap()[name], ms = int.tryParse(at);
    return kind == null || ms == null
        ? null
        : (
            kind: kind,
            at: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
          );
  }

  /// [now] es cuándo se avisa, y [until], hasta cuándo sirve.
  Future<void> show(
    String title,
    String text, {
    required NewsKind kind,
    required DateTime now,
    required DateTime until,
    required String channel,
    NoticePicture? picture,
  }) => _platform.invokeMethod<void>('showWeatherNews', {
    ..._content(title, text, channel, picture),
    'until': until.millisecondsSinceEpoch,
    'last': '${kind.name} ${now.millisecondsSinceEpoch}',
  });

  /// El horario y lo que se ha elegido.
  Future<AlertPlan> plan() async {
    try {
      return readPlan(await _platform.invokeMethod<String>('alertPlan'));
    } catch (_) {
      return usualPlan;
    }
  }

  Future<void> setPlan(AlertPlan plan) =>
      _platform.invokeMethod<void>('setAlertPlan', writePlan(plan));

  /// El último resumen dado: qué día y cuál de los dos.
  Future<String?> lastDaily() =>
      _platform.invokeMethod<String>('lastDailyWeather');

  Future<void> showDaily(
    String title,
    String text, {
    required String id,
    required DateTime until,
    required String channel,
    NoticePicture? picture,
  }) => _platform.invokeMethod<void>('showDailyWeather', {
    ..._content(title, text, channel, picture),
    'until': until.millisecondsSinceEpoch,
    'last': id,
  });

  static Map<String, Object?> _content(
    String title,
    String text,
    String channel,
    NoticePicture? picture,
  ) => {
    'title': title,
    'text': text,
    'channel': channel,
    'scene': picture?.scene,
    'small': picture?.small,
    'ink': picture?.ink,
    'back': picture?.back,
    'color': picture?.color,
  };
}
