import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../data/widget_pinner.dart';
import '../../scene/bitmaps.dart';
import '../../scene/lcd.dart';
import '../home/feast_controller.dart';
import '../home/home_controller.dart';
import '../providers.dart';
import '../widgets/follow_card.dart';
import '../widgets/pixel_card.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';

/// Solo sale si la pantalla de inicio deja añadirlos desde una aplicación o ya hay alguno.
class WidgetsButton extends ConsumerWidget {
  const WidgetsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PixelTile(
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

  /// Se ha ido a elegir la ciudad de uno.
  bool _choosing = false;
  Timer? _later;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_choosing) {
          unawaited(ref.read(homeProvider.notifier).widgetsChanged());
        }
        _choosing = false;
        ref.invalidate(placedWidgetsProvider);
        // El recién añadido puede tardar un poco en constar.
        _later?.cancel();
        _later = Timer(
          const Duration(seconds: 1),
          () => ref.invalidate(placedWidgetsProvider),
        );
      },
    );
  }

  @override
  void dispose() {
    _later?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _choose(PlacedWidget w) {
    _choosing = true;
    unawaited(ref.read(widgetPinnerProvider).chooseCity(w.id));
  }

  Future<void> _add(HomeWidget widget) async {
    final asked = await ref.read(widgetPinnerProvider).add(widget);
    if (mounted) setState(() => _failed = asked ? null : widget);
  }

  Widget _placed(PlacedWidget w) {
    final (icon, name) = switch (w.widget) {
      HomeWidget.weather => (thermometerBitmap, tr.weatherWidget),
      HomeWidget.clock => (clockBitmap, tr.clockWidget),
      HomeWidget.cat => (catBitmap, tr.catWidget),
      HomeWidget.diary => (diaryBitmap, tr.diaryWidget),
    };
    final label = '$name: ${w.city ?? tr.widgetFollows}';
    return PixelButton(
      label,
      icon: icon,
      framed: true,
      semanticsLabel: '$label. ${tr.changeWidgetCity}',
      onPressed: () => _choose(w),
    );
  }

  @override
  Widget build(BuildContext context) {
    final placed = ref.watch(placedWidgetsProvider).value ?? const [];
    return ScenePage(
      title: tr.widgets,
      scene: ref.watch(sceneProvider),
      children: [
        PixelCard(
          icon: pinBitmap,
          title: tr.widgetCity,
          text: tr.widgetCityText(placed: placed.isNotEmpty),
          child: placed.isEmpty
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [for (final w in placed) _placed(w)],
                ),
        ),
        const FollowCard(),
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
          (
            HomeWidget.diary,
            diaryBitmap,
            tr.diaryWidget,
            tr.diaryWidgetText,
            'journal',
          ),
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
                      child: _InTone(
                        child: Image.asset(
                          'android/app/src/main/res/${tr.code == 'es' ? 'drawable-es-nodpi' : 'drawable-nodpi'}/pick_$image.png',
                          height: 110,
                          filterQuality: FilterQuality.medium,
                        ),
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

/// Una imagen en color, del tono de lo demás con la pantalla LCD.
class _InTone extends StatelessWidget {
  const _InTone({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => lcd
      ? ColorFiltered(colorFilter: ColorFilter.matrix(lcdMatrix), child: child)
      : child;
}
