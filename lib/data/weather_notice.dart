import 'package:flutter/services.dart';

/// El tiempo de ahora en una notificación. La dibuja y la renueva el lado nativo, con las
/// imágenes de los widgets.
class WeatherNotice {
  static const _platform = MethodChannel('cala/platform');

  Future<bool> isOn() async {
    try {
      return await _platform.invokeMethod<bool>('weatherNotice') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Al encenderla, Android puede preguntar. Devuelve si ha quedado encendida.
  Future<bool> set(bool on) async {
    try {
      return await _platform.invokeMethod<bool>('setWeatherNotice', on) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
