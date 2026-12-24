import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/strings.dart';
import '../providers.dart';
import '../update/update_notice.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';

/// Atribuciones, privacidad y licencias.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updates = ref.watch(updaterProvider) != null;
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
    return ScenePage(
      children: [
        PageTitle(tr.madeBy),
        if (updates) const UpdateSection(),
        PageTitle(tr.sourcesTitle),
        PageText(tr.sourcesText),
        link('Open-Meteo', 'https://open-meteo.com/'),
        if (metContact.isNotEmpty) ...[
          const SizedBox(height: 8),
          PageText(tr.backupText),
          link('MET Norway', 'https://api.met.no/'),
        ],
        const SizedBox(height: 8),
        link(tr.dataLicence, tr.dataLicenceUrl),
        PageTitle(tr.privacyTitle),
        for (final s in tr.privacyTexts) PageText(s),
        if (updates) PageText(tr.updatePrivacy),
        PageTitle(tr.licencesTitle),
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
    );
  }
}
