import 'package:flutter/services.dart';

/// Lo que se puede abrir desde fuera. Los nombres son los de `shortcuts.xml`.
enum AppScreen { search, diary, widgets, wallpaper }

/// La pantalla que pide un acceso rápido del icono o el widget del diario.
class AppLink {
  static const _platform = MethodChannel('cala/platform');

  /// `null` si se ha abierto sin más. Solo contesta una vez.
  Future<AppScreen?> take() async {
    try {
      final name = await _platform.invokeMethod<String>('screenTouch');
      return AppScreen.values.asNameMap()[name];
    } catch (_) {
      return null;
    }
  }
}
