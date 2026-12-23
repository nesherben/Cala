import 'dart:convert';
import 'dart:io';

import '../domain/forecast.dart';
import '../domain/place.dart';

/// Última previsión de cada lugar, en un archivo por lugar: una respuesta lenta
/// de otra ciudad nunca pisa a la que se está viendo. Se conserva aunque
/// caduque, para usarla sin conexión.
class WeatherCache {
  WeatherCache(this._folder);

  final Future<Directory> Function() _folder;
  Future<void> _queue = Future.value();

  Future<File> _file(Place p) async =>
      File('${(await _folder()).path}/forecast_${p.lat}_${p.lon}.json');

  Future<Forecast?> read(Place place) async {
    final own = await _load(await _file(place));
    if (own != null) return own;
    // Versiones anteriores guardaban una sola previsión.
    final old = await _load(File('${(await _folder()).path}/forecast.json'));
    return old != null && old.place.isSameSpot(place) ? old : null;
  }

  Future<Forecast?> _load(File file) async {
    try {
      if (!await file.exists()) return null;
      return Forecast.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      );
    } catch (_) {
      // Archivo dañado o de otra versión: como si no hubiera.
      return null;
    }
  }

  /// Las escrituras van en fila: dos a la vez se pisarían el borrador.
  Future<void> write(Forecast forecast) {
    final done = _queue.then((_) async {
      final file = await _file(forecast.place);
      final draft = File('${file.path}.tmp');
      await draft.writeAsString(jsonEncode(forecast.toJson()), flush: true);
      await draft.rename(file.path);
    });
    _queue = done.catchError((_) {});
    return done;
  }

  Future<void> remove(Place place) async {
    try {
      await (await _file(place)).delete();
    } on FileSystemException {
      // No había nada guardado.
    }
  }

  Future<File> get _pause async => File('${(await _folder()).path}/pause.txt');

  /// Hasta cuándo no hay que volver a llamar a Open-Meteo.
  Future<DateTime?> readPause() async {
    try {
      final ms = int.parse(await (await _pause).readAsString());
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    } catch (_) {
      return null;
    }
  }

  Future<void> writePause(DateTime until) async {
    try {
      await (await _pause).writeAsString('${until.millisecondsSinceEpoch}');
    } on FileSystemException {
      // Sin espacio: la pausa vale mientras la aplicación siga abierta.
    }
  }
}
