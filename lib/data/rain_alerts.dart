import 'package:flutter/services.dart';

import 'notice_picture.dart';

/// Los avisos de lluvia, en el lado nativo: ahí se guarda si están encendidos, porque
/// también lo consulta quien programa las actualizaciones con la app cerrada.
class RainAlerts {
  static const _platform = MethodChannel('cala/platform');

  Future<bool> isOn() async {
    try {
      return await _platform.invokeMethod<bool>('rainAlerts') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Al encenderlos, Android puede preguntar. Devuelve si han quedado encendidos.
  Future<bool> set(bool on) async {
    try {
      return await _platform.invokeMethod<bool>('setRainAlerts', on) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// La hora a la que empezaba la lluvia del último aviso.
  Future<DateTime?> last() async {
    final ms = await _platform.invokeMethod<int>('lastRainAlert') ?? 0;
    return ms == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// [channel] es como se llama este tipo de aviso en los ajustes de Android.
  Future<void> show(
    String title,
    String text,
    DateTime start, {
    required String channel,
    NoticePicture? picture,
  }) => _platform.invokeMethod<void>('showRainAlert', {
    'title': title,
    'text': text,
    'channel': channel,
    'scene': picture?.scene,
    'cat': picture?.cat,
    'color': picture?.color,
    'start': start.millisecondsSinceEpoch,
  });
}
