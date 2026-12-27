import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/almanac.dart';
import '../../domain/city_time.dart';
import '../../domain/moon_phase.dart';
import '../../scene/bitmaps.dart';
import '../home/home_controller.dart';
import '../home/home_state.dart';
import '../widgets/measure_text.dart';
import '../widgets/motion.dart';
import '../widgets/scene_page.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'moon_picture.dart';
import 'moon_screen.dart';

/// «64 % crece», o «nueva» y «llena» cuando casi lo está.
Measure moonMeasure(double phase) {
  final lit = moonLight(phase);
  if (lit <= 1) return Measure(tr.newMoon);
  if (lit >= 99) return Measure(tr.fullMoon);
  return Measure('$lit', '${tr.percent} ${tr.moonGrows(phase < .5)}');
}

/// La luna de la noche de [date], a medianoche; el día que cambia de fase, la fase justa.
({MoonChange? change, double phase}) moonOf(CityTime city, DateTime date) {
  final next = moonChanges(city.startOf(date)).first, end = city.endOf(date);
  return next.utc.isBefore(end)
      ? (change: next, phase: next.phase)
      : (change: null, phase: moonPhase(end));
}

/// La luna del día elegido y su próximo cambio. Abre el calendario lunar.
class MoonRow extends ConsumerWidget {
  const MoonRow(this.view, {super.key});

  final ForecastView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = SceneTheme.of(context);
    final phase = moonOf(view.city, view.day.date).phase,
        value = moonMeasure(phase);
    final next = moonChanges(view.city.startOf(view.day.date)).first;
    final at = view.city.local(next.utc);
    void open() {
      ref.read(homeProvider.notifier).pause();
      openScenePage(
        context,
        MoonScreen(
          city: view.city,
          south: view.forecast.place.lat < 0,
          today: view.city.dateOf(view.now),
          day: view.day.date,
        ),
      );
    }

    return Semantics(
      button: true,
      hint: tr.moonCalendar,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            spacing: 12,
            children: [
              MoonPicture(
                view.forecast.place.lat < 0 ? 1 - phase : phase,
                dot: 5,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr.moon, style: pixelText(14, t.soft)),
                    Swap('$value', child: MeasureText(value, size: 19)),
                    Text(
                      '${tr.moonChange(next.quarter)}: '
                      '${tr.weekday(at)} ${at.day}',
                      style: pixelText(15, t.text),
                    ),
                  ],
                ),
              ),
              RotatedBox(
                quarterTurns: 3,
                child: PixelIcon(downBitmap, color: t.text, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
