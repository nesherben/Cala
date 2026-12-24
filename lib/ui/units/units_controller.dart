import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/units.dart';
import '../providers.dart';

final unitsProvider = NotifierProvider<UnitsController, Units>(
  UnitsController.new,
);

class UnitsController extends Notifier<Units> {
  /// Cuando ya se ha leído lo guardado. Se espera antes de enseñar el tiempo, para
  /// que los grados no cambien a la vista.
  late Future<void> ready;
  bool _chosen = false;

  @override
  Units build() {
    ready = _load();
    return Units.of(
      WidgetsBinding.instance.platformDispatcher.locale.countryCode,
    );
  }

  Future<void> _load() async {
    final saved = await ref.read(unitsStoreProvider).read();
    if (saved != null && ref.mounted && !_chosen) state = saved;
  }

  void choose(Units units) {
    _chosen = true;
    state = units;
    unawaited(_save(units));
  }

  Future<void> _save(Units units) async {
    try {
      await ref.read(unitsStoreProvider).write(units);
    } catch (_) {
      // Sin espacio: valen hasta cerrar la aplicación.
    }
  }
}
