import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/widget_pinner.dart';
import '../../scene/bitmaps.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../units/units_controller.dart';
import '../widgets/pixel_card.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';

/// Solo sale si la pantalla de inicio deja añadirlos desde una aplicación.
class WidgetsButton extends ConsumerWidget {
  const WidgetsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(canAddWidgetsProvider).value != true) {
      return const SizedBox.shrink();
    }
    return PixelButton(
      tr.widgets,
      icon: widgetsBitmap,
      onPressed: () {
        ref.read(homeProvider.notifier).pause();
        openScenePage(context, const WidgetsScreen());
      },
    );
  }
}

class WidgetsScreen extends ConsumerStatefulWidget {
  const WidgetsScreen({super.key});

  @override
  ConsumerState<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _WidgetsScreenState extends ConsumerState<WidgetsScreen> {
  /// El que no se ha podido añadir.
  HomeWidget? _failed;

  Future<void> _add(HomeWidget widget) async {
    final asked = await ref.read(widgetPinnerProvider).add(widget);
    if (mounted) setState(() => _failed = asked ? null : widget);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(homeProvider).view;
    return ScenePage(
      title: tr.widgets,
      scene: view?.scene(ref.watch(unitsProvider)),
      children: [
        for (final (widget, icon, title, text, image) in [
          (
            HomeWidget.weather,
            thermometerBitmap,
            tr.weatherWidget,
            tr.weatherWidgetText,
            'widget',
          ),
          (
            HomeWidget.clock,
            clockBitmap,
            tr.clockWidget,
            tr.clockWidgetText,
            'clock',
          ),
          (HomeWidget.cat, catBitmap, tr.catWidget, tr.catWidgetText, 'pet'),
        ])
          PixelCard(
            icon: icon,
            title: title,
            text: text,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    ExcludeSemantics(
                      child: Image.asset(
                        'android/app/src/main/res/drawable-nodpi/${image}_preview.png',
                        height: 110,
                        filterQuality: image == 'widget'
                            ? FilterQuality.none
                            : FilterQuality.medium,
                      ),
                    ),
                    Semantics(
                      label: '${tr.add}: $title',
                      excludeSemantics: true,
                      button: true,
                      onTap: () => _add(widget),
                      child: PixelButton(
                        tr.add,
                        framed: true,
                        onPressed: () => _add(widget),
                      ),
                    ),
                  ],
                ),
                if (_failed == widget)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      tr.addWidgetByHand,
                      style: pixelText(15, SceneTheme.of(context).text),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
