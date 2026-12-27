import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import '../about/about_button.dart';
import '../backup/backup_screen.dart';
import '../search/locate_button.dart';
import '../search/search_sheet.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';

/// Primer arranque. El permiso solo se pide al tocar «Usar mi ubicación», y la cuenta
/// de Google, al tocar «Conectar con Google Drive».
class OnboardingPanel extends StatelessWidget {
  const OnboardingPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(tr.welcomeTitle, style: pixelText(22, t.text, bold: true)),
        const SizedBox(height: 8),
        Text(tr.welcomeText, style: pixelText(16, t.soft)),
        const SizedBox(height: 14),
        const LocateButton(filled: true),
        const SizedBox(height: 10),
        PixelButton(
          tr.searchCity,
          framed: true,
          onPressed: () => showSearchSheet(context),
        ),
        const SizedBox(height: 12),
        // Opcional: sin conectar se sigue igual.
        const BackupCard(welcome: true),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            tr.featuresTitle,
            style: pixelText(18, t.text, bold: true),
          ),
        ),
        const SizedBox(height: 12),
        _Feature(clockBitmap, tr.featureHours, tr.featureHoursText),
        _Feature(megaphoneBitmap, tr.featureAlerts, tr.featureAlertsText),
        _Feature(peaksBitmap, tr.featureLands, tr.featureLandsText),
        _Feature(diaryBitmap, tr.featureDiary, tr.featureDiaryText),
        _Feature(widgetsBitmap, tr.widgets, tr.featureWidgetsText),
        const SizedBox(height: 4),
        const AboutButton(),
        const MadeBy(),
      ],
    );
  }
}

/// Una función: su dibujo, su nombre y una frase. No se toca.
class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.title, this.text);

  final List<String> icon;
  final String title, text;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Container(
              color: t.dim,
              padding: const EdgeInsets.all(8),
              child: PixelIcon(icon, color: t.text),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: pixelText(17, t.text, bold: true)),
                  Text(text, style: pixelText(15, t.soft)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
