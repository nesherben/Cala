import 'package:flutter/services.dart';

import '../domain/weather_news.dart';
import 'notice_picture.dart';

/// Los avisos de cambios del tiempo. Como los de lluvia, si están encendidos se guarda en el
/// lado nativo.
class WeatherAlerts {
  static const _platform = MethodChannel('cala/platform');

  Future<bool> isOn() async {
    try {
      return await _platform.invokeMethod<bool>('weatherNews') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Al encenderlos, Android puede preguntar. Devuelve si han quedado encendidos.
  Future<bool> set(bool on) async {
    try {
      return await _platform.invokeMethod<bool>('setWeatherNews', on) ?? false;
    } catch (_) {
      return false;
    }
  }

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

  /// [now] es cuándo se avisa, y [until], hasta cuándo sirve. [channel] es como se llama este
  /// tipo de aviso en los ajustes de Android.
  Future<void> show(
    String title,
    String text, {
    required NewsKind kind,
    required DateTime now,
    required DateTime until,
    required String channel,
    NoticePicture? picture,
  }) => _platform.invokeMethod<void>('showWeatherNews', {
    'title': title,
    'text': text,
    'channel': channel,
    'scene': picture?.scene,
    'cat': picture?.cat,
    'color': picture?.color,
    'until': until.millisecondsSinceEpoch,
    'last': '${kind.name} ${now.millisecondsSinceEpoch}',
  });
}
