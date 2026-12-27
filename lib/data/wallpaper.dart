import 'package:flutter/services.dart';

import '../domain/wallpaper_spot.dart';

/// Medidas de la pantalla en vertical, lado de cada punto y si el móvil admite un fondo que
/// cambie solo.
typedef WallpaperInfo = ({int width, int height, int cell, bool live});

/// Ya era el fondo y ha cambiado en el sitio; se ha abierto la vista previa de Android, y si
/// se acepta o no, no se sabe; o no se ha podido.
enum LiveResult { set, asked, failed }

/// El fondo de pantalla del móvil.
class Wallpaper {
  static const _platform = MethodChannel('cala/platform');

  /// `null` si aquí no se puede cambiar.
  Future<WallpaperInfo?> info() async {
    try {
      final m = await _platform.invokeMapMethod<String, Object>('wallpaper');
      return m == null
          ? null
          : (
              width: m['width']! as int,
              height: m['height']! as int,
              cell: m['cell']! as int,
              live: m['live']! as bool,
            );
    } catch (_) {
      return null;
    }
  }

  /// Anota la medida: desde ahí, los widgets se publican también con las imágenes del fondo.
  Future<void> prepare() => _platform.invokeMethod<void>('prepareWallpaper');

  /// Pone el que dibuja Cala, con lo guardado en `WallpaperLookStore`.
  Future<LiveResult> openLive() async =>
      switch (await _platform.invokeMethod<String>('openWallpaper')) {
        'set' => LiveResult.set,
        'open' => LiveResult.asked,
        _ => LiveResult.failed,
      };

  Future<bool> set(Uint8List png, WallpaperSpot spot) async =>
      await _platform.invokeMethod<bool>('setWallpaper', {
        'png': png,
        'where': spot.index + 1,
      }) ??
      false;
}
