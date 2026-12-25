import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../domain/backup.dart';
import '../domain/diary.dart';

/// Solo la versión de Google Play guarda copias en Drive.
const hasDrive = appFlavor == 'play';

class BackupException implements Exception {
  const BackupException(this.problem, {this.id});

  final BackupProblem problem;

  /// El archivo de Drive que no se ha podido entender.
  final String? id;

  @override
  String toString() => 'BackupException(${problem.name})';
}

/// Lo que hay en Drive. [saved] va en UTC.
typedef BackupCopy = ({String id, DateTime saved, List<DiaryDay> days});

/// El diario en la carpeta oculta de Cala del Drive de cada persona. El permiso que se
/// pide, `drive.appdata`, no deja ver ningún otro archivo.
class DriveBackup {
  DriveBackup(this._client);

  static const _platform = MethodChannel('cala/drive');
  static const fileName = 'cala-diario.json';

  /// Subirla si cambia el formato o los estados de ánimo: una versión vieja, al sumar los
  /// días, se dejaría los que no entiende.
  static const format = 1;

  final http.Client _client;

  /// La copia, o `null` si no hay ninguna. Con [ask], Google puede preguntar; con
  /// [choose], además deja elegir la cuenta.
  Future<BackupCopy?> read({bool ask = false, bool choose = false}) => _signed(
    (auth) async {
      final list = await _send(
        http.Request(
          'GET',
          Uri.https('www.googleapis.com', '/drive/v3/files', {
            'spaces': 'appDataFolder',
            'q': "name = '$fileName' and trashed = false",
            'orderBy': 'modifiedTime desc',
            'pageSize': '1',
            'fields': 'files(id,modifiedTime)',
          }),
        ),
        auth,
      );
      final file = ((_json(list)['files'] as List?) ?? const []).firstOrNull;
      if (file == null) return null;
      final id = (file as Map)['id'] as String;
      final body = await _send(
        http.Request(
          'GET',
          Uri.https('www.googleapis.com', '/drive/v3/files/$id', {
            'alt': 'media',
          }),
        ),
        auth,
      );
      try {
        return (
          id: id,
          saved: DateTime.parse(file['modifiedTime'] as String).toUtc(),
          days: decode(utf8.decode(body.bodyBytes, allowMalformed: true)),
        );
      } on BackupException catch (e) {
        throw BackupException(e.problem, id: id);
      }
    },
    ask: ask,
    choose: choose,
  );

  /// Escribe [days] en la copia [id], o en una nueva si es `null`.
  Future<BackupCopy> write(
    List<DiaryDay> days, {
    String? id,
    bool ask = false,
  }) => _signed((auth) async {
    const edge = 'cala-diario-7d1f';
    final about = jsonEncode(
      id == null
          ? {
              'name': fileName,
              'parents': ['appDataFolder'],
            }
          : const <String, Object>{},
    );
    final request =
        http.Request(
            id == null ? 'POST' : 'PATCH',
            Uri.https(
              'www.googleapis.com',
              '/upload/drive/v3/files${id == null ? '' : '/$id'}',
              {'uploadType': 'multipart', 'fields': 'id,modifiedTime'},
            ),
          )
          ..headers['Content-Type'] = 'multipart/related; boundary=$edge'
          ..bodyBytes = utf8.encode(
            '--$edge\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
            '$about\r\n'
            '--$edge\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
            '${encode(days)}\r\n--$edge--',
          );
    final file = _json(await _send(request, auth));
    return (
      id: file['id'] as String,
      saved: DateTime.parse(file['modifiedTime'] as String).toUtc(),
      days: days,
    );
  }, ask: ask);

  Future<void> delete(String id) => _signed((auth) async {
    try {
      await _send(
        http.Request(
          'DELETE',
          Uri.https('www.googleapis.com', '/drive/v3/files/$id'),
        ),
        auth,
      );
    } on BackupException catch (e) {
      // Ya no estaba: es lo que se quería.
      if (e.problem != BackupProblem.gone) rethrow;
    }
  }, ask: true);

  static String encode(List<DiaryDay> days) => jsonEncode({
    'format': format,
    'days': [for (final d in days) d.toJson()],
  });

  static List<DiaryDay> decode(String text) {
    try {
      final j = jsonDecode(text) as Map;
      if ((j['format'] as int) > format) {
        throw const BackupException(BackupProblem.newer);
      }
      return [
        for (final d in j['days'] as List)
          DiaryDay.fromJson(d as Map<String, dynamic>),
      ];
    } on BackupException {
      rethrow;
    } catch (_) {
      // Entera o nada: con días a medias, al guardar se perdería el resto.
      throw const BackupException(BackupProblem.unreadable);
    }
  }

  static Map<String, dynamic> _json(http.Response r) =>
      jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;

  /// El permiso caduca cada hora; Google lo renueva solo. Si el guardado ya no vale, se
  /// tira y se pide otro, una vez.
  Future<T> _signed<T>(
    Future<T> Function(String token) job, {
    bool ask = false,
    bool choose = false,
  }) async {
    try {
      final token = await _token(ask: ask, choose: choose);
      try {
        return await job(token);
      } on _Expired {
        await _platform.invokeMethod<void>('forget', token);
        return await job(await _token(ask: ask));
      }
    } on BackupException {
      rethrow;
    } on _Expired {
      throw const BackupException(BackupProblem.denied);
    } on TimeoutException {
      throw const BackupException(BackupProblem.offline);
    } on SocketException {
      throw const BackupException(BackupProblem.offline);
    } on http.ClientException {
      throw const BackupException(BackupProblem.offline);
    } catch (_) {
      throw const BackupException(BackupProblem.failed);
    }
  }

  Future<String> _token({bool ask = false, bool choose = false}) async {
    try {
      final token = await _platform.invokeMethod<String>('token', {
        'ask': ask,
        'choose': choose,
      });
      return token ?? (throw const BackupException(BackupProblem.denied));
    } on PlatformException catch (e) {
      throw BackupException(
        BackupProblem.values.asNameMap()[e.code] ?? BackupProblem.failed,
      );
    }
  }

  Future<http.Response> _send(http.Request request, String token) async {
    request.headers['Authorization'] = 'Bearer $token';
    final r = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 25));
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    if (r.statusCode == 401) throw const _Expired();
    throw BackupException(switch (r.statusCode) {
      404 => BackupProblem.gone,
      403 when r.body.contains('storageQuotaExceeded') => BackupProblem.full,
      403 when r.body.contains('nsufficient') => BackupProblem.denied,
      _ => BackupProblem.failed,
    });
  }
}

class _Expired implements Exception {
  const _Expired();
}
