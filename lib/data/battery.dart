import 'package:flutter/services.dart';

class Battery {
  static const _platform = MethodChannel('cala/platform');

  /// Si el ahorro de batería de todo el móvil está encendido.
  Future<bool> saving() async {
    try {
      return await _platform.invokeMethod<bool>('batterySaving') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Los ajustes del ahorro de batería del móvil: solo lo quita quien lo usa.
  Future<void> openSaver() async {
    try {
      await _platform.invokeMethod<void>('openBatterySaver');
    } catch (_) {
      // Sin esa pantalla en este móvil: se queda el texto, que lo explica.
    }
  }
}
