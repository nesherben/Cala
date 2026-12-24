import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../home/home_controller.dart';
import '../widgets/pixel_options.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import 'units_controller.dart';

class UnitsButton extends ConsumerWidget {
  const UnitsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelButton(
    tr.units,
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
    return ScenePage(
      children: [
        PageTitle(tr.temperature),
        PixelOptions(
          TemperatureUnit.values,
          chosen: units.temperature,
          label: (u) => u.symbol,
          onChoose: (u) => choose(units.copy(temperature: u)),
        ),
        PageTitle(tr.wind),
        PixelOptions(
          WindUnit.values,
          chosen: units.wind,
          label: (u) => u.symbol,
          onChoose: (u) => choose(units.copy(wind: u)),
        ),
        PageTitle(tr.amount),
        PixelOptions(
          RainUnit.values,
          chosen: units.rain,
          label: (u) => u.symbol,
          onChoose: (u) => choose(units.copy(rain: u)),
        ),
        const SizedBox(height: 20),
        PageText(tr.unitsNote),
      ],
    );
  }
}
