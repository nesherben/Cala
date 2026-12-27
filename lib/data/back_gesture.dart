import 'package:flutter/services.dart';

/// Las zonas de la pantalla donde deslizar desde el borde no es «atrás».
class BackGesture {
  static const _platform = MethodChannel('cala/platform');

  final _zones = <Object, Rect>{};

  /// La zona de [owner], en píxeles de la ventana; `null` la quita.
  Future<void> keepOut(Object owner, Rect? zone) async {
    if (_zones[owner] == zone) return;
    zone == null ? _zones.remove(owner) : _zones[owner] = zone;
    try {
      await _platform.invokeMethod<void>('keepBackOut', [
        for (final z in _zones.values)
          for (final side in [z.left, z.top, z.right, z.bottom]) side.round(),
      ]);
    } catch (_) {
      // Sin esto solo se pierde el arrastre que empieza en el mismo borde.
    }
  }
}
