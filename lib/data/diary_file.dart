import 'package:flutter/services.dart';

import '../domain/diary.dart';
import 'drive_backup.dart';

/// El diario en un archivo que elige cada persona, con el mismo formato que la copia de
/// Drive. Sirve para llevarlo a otro móvil o de la versión de GitHub a la de Google Play.
class DiaryFile {
  static const _platform = MethodChannel('cala/platform');

  /// `false` si se ha cerrado la ventana sin elegir sitio.
  Future<bool> save(List<DiaryDay> days) async =>
      await _platform.invokeMethod<bool>('saveText', {
        'name': DriveBackup.fileName,
        'text': DriveBackup.encode(days),
      }) ??
      false;

  /// `null` si no se ha elegido ninguno. Lanza [BackupException] si no es un diario.
  Future<List<DiaryDay>?> open() async {
    final text = await _platform.invokeMethod<String>('openText');
    return text == null ? null : DriveBackup.decode(text);
  }
}
