import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/updater.dart';
import '../../domain/sky_kind.dart';
import '../../scene/bitmaps.dart';
import '../../scene/scene_params.dart';
import '../home/feast_controller.dart';
import 'about_button.dart';
import '../providers.dart';
import '../update/update_notice.dart';
import '../widgets/open_link.dart';
import '../widgets/pixel_card.dart';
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
      widthFactor: 1,
      child: PixelButton(
        s,
        framed: true,
        icon: openBitmap,
        onPressed: () => openLink(url),
      ),
    );
    final icons = [
      pinBitmap,
      townBitmap,
      skyBitmaps[SkyKind.cloudy]!,
      phoneBitmap,
      shareBitmap,
    ];
    return ScenePage(
      title: tr.about,
      scene: ref.watch(sceneProvider) ?? _dusk,
      children: [
        PageTitle(tr.privacyTitle),
        PixelNone([
          (personBitmap, tr.accounts),
          (megaphoneBitmap, tr.ads),
          (chartBitmap, tr.statistics),
        ]),
        PageText(tr.privacyTexts.first),
        for (final (i, (title, text)) in tr.privacyShort.indexed)
          PixelDetails(
            icon: icons[i],
            title: title,
            text: text,
            details: tr.privacyTexts[i + 1],
          ),
        if (ref.watch(driveBackupProvider) != null)
          PixelDetails(
            icon: cloudUpBitmap,
            title: tr.driveTitle,
            text: tr.driveShort,
            details: tr.drivePrivacy,
          ),
        if (updates)
          PixelDetails(
            icon: downloadBitmap,
            title: tr.updatesTitle,
            text: tr.updatesShort,
            details: tr.updatePrivacy,
          ),
        PageTitle(tr.sourcesTitle),
        PixelCard(
          icon: skyBitmaps[SkyKind.partly]!,
          title: tr.weatherData,
          text: tr.sourcesText,
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              link('Open-Meteo', 'https://open-meteo.com/'),
              link(tr.dataLicence, tr.dataLicenceUrl),
            ],
          ),
        ),
        if (metContact.isNotEmpty)
          PixelCard(
            icon: skyBitmaps[SkyKind.cloudy]!,
            title: tr.backupTitle,
            text: tr.backupText,
            child: link('MET Norway', 'https://api.met.no/'),
          ),
        PixelCard(
          icon: windBitmap,
          title: tr.airTitle,
          text: tr.airText,
          child: link('CAMS', 'https://atmosphere.copernicus.eu/'),
        ),
        PixelCard(
          icon: waveBitmap,
          title: tr.seaTitle,
          text: tr.seaText,
          child: link('Copernicus Marine', 'https://marine.copernicus.eu/'),
        ),
        PageTitle(tr.licencesTitle),
        link(tr.fontLicence, 'https://github.com/eifetx/Pixelify-Sans'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: PixelButton(
            tr.otherSoftware,
            framed: true,
            icon: pageBitmap,
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'Cala'),
          ),
        ),
        PageTitle(tr.codeTitle),
        PixelCard(
          icon: pageBitmap,
          title: 'GitHub',
          text: tr.codeText,
          child: link(tr.codeLink, 'https://github.com/nesherben/Cala'),
        ),
        if (selfUpdates && playStoreLive)
          link(
            tr.playLink,
            'https://play.google.com/store/apps/details?id=io.github.nesherben.cala',
          ),
        PageTitle(tr.appTitle),
        const MadeBy(),
        if (updates) const UpdateSection(),
      ],
    );
  }
}

/// La cala antes de elegir ciudad.
const _dusk = SceneParams(
  hour: 18.6,
  sky: SkyKind.partly,
  cloud: 35,
  windKmh: 8,
  sunrise: 7.5,
  sunset: 19.5,
);
