import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/landscape.dart';
import '../providers.dart';

/// Si las ciudades con fondo propio lo enseñan. Lo guardado ya se ha leído en `main`.
final townsProvider = NotifierProvider<TownsController, bool>(
  TownsController.new,
);

class TownsController extends Notifier<bool> {
  /// Cuando ya se ha guardado: el fondo de pantalla lo lee de ahí.
  Future<void> saved = Future.value();

  @override
  bool build() => townsOn;

  void toggle() {
    townsOn = !state;
    saved = _save(townsOn);
    state = townsOn;
  }

  Future<void> _save(bool on) async {
    try {
      await ref.read(townsStoreProvider).write(on);
    } catch (_) {
      // Sin espacio: vale hasta cerrar la aplicación.
    }
  }
}
