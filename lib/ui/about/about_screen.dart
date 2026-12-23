import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/strings.dart';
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
              tr.back,
              framed: true,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          title(tr.madeBy),
          title(tr.sourcesTitle),
          text(tr.sourcesText),
          link('Open-Meteo', 'https://open-meteo.com/'),
          if (metContact.isNotEmpty) ...[
            const SizedBox(height: 8),
            text(tr.backupText),
            link('MET Norway', 'https://api.met.no/'),
          ],
          const SizedBox(height: 8),
          link(tr.dataLicence, tr.dataLicenceUrl),
          title(tr.privacyTitle),
          for (final s in tr.privacyTexts) text(s),
          title(tr.licencesTitle),
          link(tr.fontLicence, 'https://github.com/eifetx/Pixelify-Sans'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PixelButton(
              tr.otherSoftware,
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
