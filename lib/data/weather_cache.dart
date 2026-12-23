import 'dart:convert';
import 'dart:io';

import '../domain/forecast.dart';

/// Última previsión en un archivo. Se conserva aunque caduque, para usarla sin
/// conexión.
class WeatherCache {
  WeatherCache(this._folder);

  final Future<Directory> Function() _folder;

  Future<File> get _file async =>
      File('${(await _folder()).path}/forecast.json');

  Future<Forecast?> read() async {
    try {
      final file = await _file;
      if (!await file.exists()) return null;
      return Forecast.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      );
    } catch (_) {
      // Archivo dañado o de otra versión: como si no hubiera.
      return null;
    }
  }

  Future<void> write(Forecast forecast) async {
    final file = await _file;
    // Se escribe aparte y se renombra: si se corta, queda el anterior.
    final draft = File('${file.path}.tmp');
    await draft.writeAsString(jsonEncode(forecast.toJson()), flush: true);
    await draft.rename(file.path);
  }
}
