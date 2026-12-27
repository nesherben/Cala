import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// La versión de GitHub se actualiza sola. La de Google Play no puede: allí lo hace la
/// tienda, y este código desaparece al compilar (`--flavor play`).
const selfUpdates = appFlavor == 'github';

/// Ponerlo a `true` el día que Cala salga al público en Google Play: hasta entonces, el
/// enlace no se encuentra. Solo lo enseña la versión de GitHub.
const playStoreLive = false;

/// Una versión publicada. [sha256] es la suma que da GitHub del archivo.
typedef Release = ({String version, String url, String sha256});

/// Una descarga en marcha o terminada. [progress] va de 0 a 1.
typedef Download = ({String version, String state, double? progress});

class Updater {
  Updater(this._client);

  static const _platform = MethodChannel('cala/update');
  static const _repository = 'nesherben/cala';

  final http.Client _client;

  Future<String> installed() async =>
      (await _platform.invokeMethod<String>('installed'))!;

  /// Si al móvil le vale el archivo ligero. Ante la duda, el completo.
  Future<bool> _isArm64() async {
    try {
      return await _platform.invokeMethod<bool>('arm64') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// La versión más nueva publicada para el móvil. Lanza si GitHub no contesta.
  Future<Release?> latest() async {
    final r = await _client
        .get(
          Uri.https('api.github.com', '/repos/$_repository/releases', {
            'per_page': '20',
          }),
          headers: {'User-Agent': 'Cala'},
        )
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) {
      throw http.ClientException('GitHub ${r.statusCode}');
    }
    return parse(
      utf8.decode(r.bodyBytes, allowMalformed: true),
      arm64: await _isArm64(),
    );
  }

  /// El archivo se llama `Cala-1.2.3.apk`, o `Cala-1.2.3-arm64.apk` el ligero, que con
  /// [arm64] se prefiere. El del reloj no vale.
  static Release? parse(String body, {bool arm64 = false}) {
    final name = RegExp(r'^Cala-(\d+(?:\.\d+)+)(-arm64)?\.apk$');
    Release? best;
    var light = false;
    for (final release in (jsonDecode(body) as List).cast<Map>()) {
      if (release['draft'] == true) continue;
      for (final file in (release['assets'] as List).cast<Map>()) {
        final match = name.firstMatch(file['name'] as String);
        final version = match?.group(1), isLight = match?.group(2) != null;
        final url = file['browser_download_url'] as String;
        final digest = file['digest'] as String? ?? '';
        if (version == null ||
            isLight && !arm64 ||
            !digest.startsWith('sha256:') ||
            !url.startsWith(
              RegExp('https://github.com/$_repository/', caseSensitive: false),
            )) {
          continue;
        }
        if (best == null ||
            isNewer(version, best.version) ||
            isLight && !light && !isNewer(best.version, version)) {
          light = isLight;
          best = (version: version, url: url, sha256: digest.substring(7));
        }
      }
    }
    return best;
  }

  static bool isNewer(String version, String than) {
    final a = version.split('.').map(int.parse).toList();
    final b = than.split('.').map(int.parse).toList();
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  Future<void> start(Release r) => _platform.invokeMethod('start', {
    'url': r.url,
    'version': r.version,
    'sha256': r.sha256,
  });

  Future<Download?> status() async {
    final s = await _platform.invokeMapMethod<String, Object?>('status');
    return s == null
        ? null
        : (
            version: s['version']! as String,
            state: s['state']! as String,
            progress: s['progress'] as double?,
          );
  }

  Future<void> clear() => _platform.invokeMethod('clear');
  Future<void> install() => _platform.invokeMethod('install');
}
