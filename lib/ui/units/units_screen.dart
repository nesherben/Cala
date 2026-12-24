import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../scene/bitmaps.dart';
import '../home/home_controller.dart';
import '../widgets/measure_text.dart';
import '../widgets/motion.dart';
import '../widgets/pixel_card.dart';
import '../widgets/pixel_options.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'units_controller.dart';

class UnitsButton extends ConsumerWidget {
  const UnitsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelButton(
    tr.units,
    icon: thermometerBitmap,
    onPressed: () {
      ref.read(homeProvider.notifier).pause();
      openScenePage(context, const UnitsScreen());
    },
  );
}

/// Grados, viento y lluvia. Cada toque se aplica y se guarda al momento.
class UnitsScreen extends ConsumerWidget {
  const UnitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = ref.watch(unitsProvider);
    final choose = ref.read(unitsProvider.notifier).choose;
    // El tiempo que se estaba mirando, para ver el cambio al momento.
    final view = ref.watch(homeProvider).view, p = view?.point;
    Widget? value(Measure? m) => m == null
        ? null
        : Swap(
            '$m',
            alignment: Alignment.topRight,
            child: MeasureText(m, size: 24),
          );
    return ScenePage(
      title: tr.units,
      scene: view?.scene(units),
      children: [
        PixelCard(
          icon: thermometerBitmap,
          title: tr.temperature,
          trailing: value(p == null ? null : units.temperatureOf(p.temp)),
          child: PixelOptions(
            TemperatureUnit.values,
            chosen: units.temperature,
            label: (u) => u.symbol,
            onChoose: (u) => choose(units.copy(temperature: u)),
          ),
        ),
        PixelCard(
          icon: windBitmap,
          title: tr.wind,
          trailing: value(switch (p?.windKmh) {
            final v? => units.speed(v),
            _ => null,
          }),
          child: PixelOptions(
            WindUnit.values,
            chosen: units.wind,
            label: (u) => u.symbol,
            onChoose: (u) => choose(units.copy(wind: u)),
          ),
        ),
        PixelCard(
          icon: dropBitmap,
          title: tr.amount,
          trailing: value(switch (p?.rainMm) {
            final v? => units.amount(v),
            _ => null,
          }),
          child: PixelOptions(
            RainUnit.values,
            chosen: units.rain,
            label: (u) => u.symbol,
            onChoose: (u) => choose(units.copy(rain: u)),
          ),
        ),
        PageText(tr.unitsNote),
      ],
    );
  }
}
