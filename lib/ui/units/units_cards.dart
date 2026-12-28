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
import 'units_controller.dart';

/// Las tarjetas de grados, viento y lluvia, dentro de los ajustes.
class UnitsCards extends ConsumerWidget {
  const UnitsCards({super.key});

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelCard(
          icon: thermometerBitmap,
          title: tr.temperature,
          trailing: value(p == null ? null : units.temperatureOf(p.temp)),
          child: PixelOptions(
            TemperatureUnit.values,
            chosen: units.temperature,
            even: true,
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
            even: true,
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
            even: true,
            label: (u) => u.symbol,
            onChoose: (u) => choose(units.copy(rain: u)),
          ),
        ),
        PageText(tr.unitsNote),
      ],
    );
  }
}
