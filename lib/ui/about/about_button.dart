import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'about_screen.dart';

class AboutButton extends ConsumerWidget {
  const AboutButton({super.key, this.tile = false});

  /// Cuadro con el icono encima, como los otros del pie.
  final bool tile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open() {
      ref.read(homeProvider.notifier).pause();
      openScenePage(context, const AboutScreen());
    }

    return tile
        ? PixelTile(tr.about, icon: pageBitmap, onPressed: open)
        : PixelButton(tr.about, icon: pageBitmap, onPressed: open);
  }
}

/// La versión y, debajo, la firma, al final de la pantalla.
class MadeBy extends ConsumerWidget {
  const MadeBy({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = pixelText(14, SceneTheme.of(context).soft);
    final version = ref.watch(appVersionProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (version != null) Text(tr.version(version), style: style),
        Text(tr.madeBy, style: style),
      ],
    );
  }
}
