import 'dart:io';

import 'package:flutter/services.dart';

/// Abre el menú de compartir de Android con una imagen.
class ImageSharer {
  ImageSharer(this._folder);

  static const _platform = MethodChannel('cala/platform');

  final Future<Directory> Function() _folder;

  Future<void> share(Uint8List png) async {
    await clean();
    final folder = Directory('${(await _folder()).path}/share');
    await folder.create(recursive: true);
    // El nombre no dice nada del lugar.
    final name = 'cala-${DateTime.now().millisecondsSinceEpoch}.png';
    await File('${folder.path}/$name').writeAsBytes(png, flush: true);
    await _platform.invokeMethod<void>('shareImage', name);
  }

  /// Borra las imágenes de hace más de una hora. No antes: la aplicación que la
  /// recibe puede seguir leyéndola al volver a Cala.
  Future<void> clean() async {
    try {
      final folder = Directory('${(await _folder()).path}/share');
      if (!await folder.exists()) return;
      final limit = DateTime.now().subtract(const Duration(hours: 1));
      await for (final file in folder.list()) {
        if (file is File && (await file.lastModified()).isBefore(limit)) {
          await file.delete();
        }
      }
    } catch (_) {
      // Están en la caché: Android también las borra si falta sitio.
    }
  }
}
