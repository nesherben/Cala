import 'package:url_launcher/url_launcher.dart';

/// Abre una página en el navegador.
Future<void> openLink(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    // Sin navegador instalado no hay nada que abrir.
  }
}
