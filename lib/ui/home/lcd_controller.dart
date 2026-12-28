import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../scene/lcd.dart';
import '../providers.dart';
import '../wallpaper/wallpaper_image.dart';

/// Si todo se ve en la pantalla LCD. Lo guardado ya se ha leído en `main`: así no se abre
/// en color para cambiar después.
final lcdProvider = NotifierProvider<LcdController, bool>(LcdController.new);

class LcdController extends Notifier<bool> {
  @override
  bool build() => lcd;

  void toggle() {
    state = lcd = !state;
    unawaited(_save(state));
  }

  Future<void> _save(bool on) async {
    try {
      await ref.read(lcdStoreProvider).write(on);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }

  /// Lo que ya estaba dibujado y guardado: el diario de su widget y el fondo a gusto.
  Future<void> repaint() async {
    try {
      await ref.read(diaryStoreProvider).prepare();
      if (!ref.mounted) return;
      final store = ref.read(wallpaperLookProvider), look = await store.read();
      final own = look.own;
      if (own == null || !ref.mounted) return;
      final info = await ref.read(wallpaperInfoProvider.future);
      if (info != null) {
        await store.write(look, await renderWallpaper(own, info));
      }
    } catch (e) {
      debugPrint('Sin repintar: $e');
    }
  }
}
