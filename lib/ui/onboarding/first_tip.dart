import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../scene/bitmaps.dart';
import '../diary/diary_screen.dart';
import '../home/home_controller.dart';
import '../home/home_state.dart';
import '../pin/widgets_screen.dart';
import '../providers.dart';
import '../widgets/pixel_card.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';

/// Si se acaba de elegir la primera ciudad. No se guarda: dura hasta cerrar la aplicación.
final firstTipProvider = NotifierProvider<FirstTipController, bool>(
  FirstTipController.new,
);

class FirstTipController extends Notifier<bool> {
  @override
  bool build() {
    ref.listen<HomeState>(homeProvider, (before, now) {
      // Al arrancar con ciudad guardada, antes se estaba empezando.
      final welcome =
          before != null && !before.starting && before.place == null;
      if (welcome && now.place != null) state = true;
    });
    return false;
  }

  void close() => state = false;
}

/// Lleva al diario y a los widgets, que están al final de la pantalla.
class FirstTip extends ConsumerWidget {
  const FirstTip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(firstTipProvider)) return const SizedBox.shrink();
    final widgets = ref.watch(canAddWidgetsProvider).value == true;
    final close = ref.read(firstTipProvider.notifier).close;
    void open(Widget page) {
      close();
      ref.read(homeProvider.notifier).pause();
      openScenePage(context, page);
    }

    return PixelCard(
      icon: catBitmap,
      title: tr.tipTitle,
      text: tr.tipText(widgets: widgets),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          PixelButton(
            tr.featureDiary,
            framed: true,
            onPressed: () => open(const DiaryScreen()),
          ),
          if (widgets)
            PixelButton(
              tr.widgets,
              framed: true,
              onPressed: () => open(const WidgetsScreen()),
            ),
          PixelButton(tr.close, onPressed: close),
        ],
      ),
    );
  }
}
