import 'package:flutter/services.dart';

/// Los widgets de Cala. El nombre es el que entiende `CalaActivity.kt`.
enum HomeWidget { weather, clock, cat, diary }

/// Uno ya puesto. Con [city] a `null`, sigue a la de la aplicación.
typedef PlacedWidget = ({int id, HomeWidget widget, String? city});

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

  /// Los puestos que pueden tener ciudad propia: todos menos el diario.
  Future<List<PlacedWidget>> placed() async {
    try {
      final all = await _platform.invokeListMethod<Map<Object?, Object?>>(
        'placedWidgets',
      );
      return [
        for (final w in all ?? const <Map<Object?, Object?>>[])
          (
            id: w['id']! as int,
            widget: HomeWidget.values.byName(w['kind']! as String),
            city: w['city'] as String?,
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Abre la pantalla de elegir la ciudad de ese widget.
  Future<void> chooseCity(int id) async {
    try {
      await _platform.invokeMethod<void>('chooseWidgetCity', id);
    } catch (_) {
      // Sin ella, todo sigue como estaba.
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
