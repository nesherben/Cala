import 'package:flutter/services.dart';

/// Los widgets de Cala. El nombre es el que entiende `CalaActivity.kt`.
enum HomeWidget { weather, clock, cat, diary }

/// Pide a la pantalla de inicio que coloque un widget.
class WidgetPinner {
  static const _platform = MethodChannel('cala/platform');

  /// No todas las pantallas de inicio lo admiten, y Android 7 tampoco.
  Future<bool> canAdd() async {
    try {
      return await _platform.invokeMethod<bool>('canAddWidget') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// `false` si no se ha podido pedir. Que el usuario lo acepte o no, no se sabe.
  Future<bool> add(HomeWidget widget) async {
    try {
      return await _platform.invokeMethod<bool>('addWidget', widget.name) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
