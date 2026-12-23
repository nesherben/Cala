import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers.dart';
import '../widgets/scene_theme.dart';

/// Atribuciones, privacidad y licencias.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    Widget title(String s) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(s, style: pixelText(21, t.text, bold: true)),
      ),
    );
    Widget text(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(s, style: pixelText(16, t.text)),
    );
    Widget link(String s, String url) => Align(
      alignment: Alignment.centerLeft,
      child: PixelButton(
        s,
        framed: true,
        onPressed: () async {
          try {
            await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
          } catch (_) {
            // Sin navegador instalado no hay nada que abrir.
          }
        },
      ),
    );
    return Scaffold(
      backgroundColor: t.back,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          18,
          MediaQuery.paddingOf(context).top + 8,
          18,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: PixelButton(
              'Volver',
              framed: true,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          title('De dónde salen los datos'),
          text(
            'La previsión y la búsqueda de ciudades son de Open-Meteo, con '
            'licencia CC BY 4.0. Cala redondea los datos y los convierte en '
            'dibujo.',
          ),
          link('Open-Meteo', 'https://open-meteo.com/'),
          if (metContact.isNotEmpty) ...[
            const SizedBox(height: 8),
            text(
              'Si Open-Meteo no responde, la previsión es de MET Norway, '
              'también con licencia CC BY 4.0.',
            ),
            link('MET Norway', 'https://api.met.no/'),
          ],
          const SizedBox(height: 8),
          link(
            'Licencia CC BY 4.0',
            'https://creativecommons.org/licenses/by/4.0/deed.es',
          ),
          title('Privacidad'),
          text(
            'Cala no tiene cuentas, anuncios ni estadísticas de uso, y no '
            'guarda nada en ningún servidor propio.',
          ),
          text(
            'Si usas tu ubicación, solo se pide la aproximada y se redondea '
            'a 2 decimales (cerca de un kilómetro) antes de guardarla en el '
            'móvil o enviarla.',
          ),
          text(
            'Para darte la previsión, esas coordenadas y la dirección IP del '
            'móvil llegan al servicio del tiempo. Si buscas una ciudad, '
            'también llega el nombre que escribes.',
          ),
          text(
            'Tus ciudades y la última previsión de cada una se guardan solo en '
            'este móvil. Las de una ciudad se borran al quitarla, y todas, al '
            'desinstalar la app o borrar sus datos.',
          ),
          text(
            'Al compartir, la imagen va a la aplicación que elijas. Si es de tu '
            'ubicación, no dice el lugar.',
          ),
          title('Licencias'),
          link(
            'Letra: Pixelify Sans modificada (SIL OFL 1.1)',
            'https://github.com/eifetx/Pixelify-Sans',
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PixelButton(
              'Programas de otros autores',
              framed: true,
              onPressed: () =>
                  showLicensePage(context: context, applicationName: 'Cala'),
            ),
          ),
        ],
      ),
    );
  }
}
