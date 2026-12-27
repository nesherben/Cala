import 'package:flutter/services.dart';

/// [held]: Android frena a Cala con la app cerrada para gastar menos. [saving]: el ahorro de
/// batería de todo el móvil está encendido.
typedef BatteryState = ({bool held, bool saving});

class Battery {
  static const _platform = MethodChannel('cala/platform');

  Future<BatteryState> read() async {
    try {
      final now = await _platform.invokeMapMethod<String, bool>('battery');
      return (held: now?['held'] ?? false, saving: now?['saving'] ?? false);
    } catch (_) {
      return (held: false, saving: false);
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
