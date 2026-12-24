import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/air.dart';
import '../../domain/forecast.dart';
import '../about/about_button.dart';
import '../share/share_button.dart';
import '../dates.dart';
import '../widgets/scene_theme.dart';
import '../units/units_controller.dart';
import '../pin/widgets_screen.dart';
import '../units/units_screen.dart';
import '../widgets/measure_text.dart';
import '../widgets/motion.dart';
import '../widgets/open_link.dart';
import '../widgets/sky_icon.dart';
import 'home_controller.dart';
import 'home_state.dart';
import 'hour_bars.dart';
import 'live_clock.dart';

/// Hora, barras, datos, días y pie.
class WeatherPanel extends ConsumerWidget {
  const WeatherPanel({super.key, required this.state, required this.view});

  final HomeState state;
  final ForecastView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = SceneTheme.of(context);
    final home = ref.read(homeProvider.notifier);
    final units = ref.watch(unitsProvider);
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // En «Ahora», la hora real; si no, la elegida.
              if (view.isNow)
                LiveClock(
                  city: view.city,
                  day: view.dayName,
                  style: pixelText(22, t.text, bold: true),
                )
              else
                Text(
                  '${two(view.slot.hour)}:00 ${view.dayName}',
                  style: pixelText(22, t.text, bold: true),
                ),
              // Su texto acaba donde las barras: el margen del botón queda fuera.
              Transform.translate(
                offset: Offset(
                  MediaQuery.textScalerOf(context).scale(10) > 13 ? 0 : 12,
                  0,
                ),
                child: Wrap(
                  children: [
                    if (!still)
                      PixelButton(
                        state.playing ? tr.stop : tr.playDay,
                        onPressed: home.togglePlay,
                      ),
                    if (!view.isNow)
                      PixelButton(tr.now, onPressed: home.goToNow),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (view.rain case final rain?)
          Text(rain, style: pixelText(17, t.text)),
        if (view.pollen case final pollen?)
          Text(pollen, style: pixelText(17, t.text)),
        const SizedBox(height: 6),
        HourBars(view: view, units: units, onSelect: home.selectSlot),
        const SizedBox(height: 12),
        _Days(view, units, onSelect: home.selectDay),
        const SizedBox(height: 14),
        _Facts(view, units),
        const SizedBox(height: 14),
        PanelFooter(state: state),
      ],
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts(this.view, this.units);

  final ForecastView view;
  final Units units;

  static const _none = Measure('–');

  Measure _or(double? v, Measure Function(double) text) =>
      v == null ? _none : text(v);

  Measure _percent(double? v) =>
      _or(v, (v) => Measure('${v.round()}', tr.percent));

  Measure _uv(double? v) {
    if (v == null) return _none;
    final n = v.round();
    return Measure('$n', ' ${tr.uvLevel(n)}');
  }

  Measure _air(double? v) =>
      _or(v, (v) => Measure('${v.round()}', ' ${tr.airLevel(airBand(v))}'));

  Measure _sun(DateTime? utc) {
    if (utc != null) return Measure(clock(view.city.local(utc)));
    return Measure(view.day.alwaysUp ? tr.sunAllDay : tr.polarNight);
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final p = view.point;
    // Un dato que el servicio no da no ocupa sitio. Hoy, las horas pasadas
    // pueden venir de otro servicio: cuentan solo si se están mirando.
    final from = view.isToday ? math.min(view.nowIndex, view.slotIndex) : 0;
    bool has(double? Function(HourPoint) of) => view.slots
        .skip(from)
        .any((s) => s.point != null && of(s.point!) != null);
    final facts = [
      (tr.feelsLike, _or(p?.feelsLike, units.temperatureOf)),
      if (has((h) => h.rainProbability))
        (tr.rain, _percent(p?.rainProbability)),
      (tr.wind, _or(p?.windKmh, units.speed)),
      if (has((h) => h.rainMm)) (tr.amount, _or(p?.rainMm, units.amount)),
      if (has((h) => h.gustKmh)) (tr.gusts, _or(p?.gustKmh, units.speed)),
      (tr.humidity, _percent(p?.humidity)),
      if (has((h) => h.uv)) ('UV', _uv(p?.uv)),
      if (has((h) => h.aqi)) (tr.air, _air(p?.aqi)),
      if (has((h) => h.pollen?.toDouble()))
        (
          tr.pollen,
          p?.pollen == null ? _none : Measure(tr.pollenLevel(p!.pollen!)),
        ),
      (tr.sunrise, _sun(view.day.sunrise)),
      (tr.sunset, _sun(view.day.sunset)),
    ];
    // Lo que ocupa la palabra más larga, para no partirla.
    final word = MediaQuery.textScalerOf(context).scale(19) * 5.1;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final columns = ((box.maxWidth + gap) / (word + gap)).floor().clamp(
          1,
          3,
        );
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 10,
          children: [
            for (final (name, value) in facts)
              SizedBox(
                width: width,
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: pixelText(14, t.soft)),
                      Swap('$value', child: MeasureText(value, size: 19)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// De quién son los datos, con enlace: lo pide su licencia.
class _Credit extends StatelessWidget {
  const _Credit(this.forecast);

  final Forecast forecast;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    void open() => openLink(switch (forecast.source) {
      WeatherSource.openMeteo => 'https://open-meteo.com/',
      WeatherSource.metNorway => 'https://api.met.no/',
    });
    return Semantics(
      link: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: Text(
              '${tr.credit(forecast.source.label)}.'
              '${forecast.hasAir ? ' ${tr.airCredit}' : ''}',
              style: pixelText(14, t.soft).copyWith(
                decoration: TextDecoration.underline,
                decorationColor: t.soft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Days extends StatelessWidget {
  const _Days(this.view, this.units, {required this.onSelect});

  final ForecastView view;
  final Units units;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    // Se escala el tamaño de letra real: Android no agranda todos por igual.
    // «Today» es más largo que «Hoy».
    final letters = tr.today.length > 3 ? 3.0 : 2.4;
    final need = MediaQuery.textScalerOf(context).scale(15) * letters + 4;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.max(math.max(48.0, need), box.maxWidth / 7);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Con letra normal caben los siete y no hay nada que desplazar.
          physics: width * view.days.length <= box.maxWidth + .5
              ? const NeverScrollableScrollPhysics()
              : null,
          // El recuadro se desliza de un día a otro.
          child: TweenAnimationBuilder(
            tween: Tween(end: view.dayIndex.toDouble()),
            duration: motion(context),
            curve: Curves.easeOutCubic,
            builder: (context, at, _) => Stack(
              children: [
                Positioned(
                  left: width * at + 1.5,
                  width: width - 3,
                  top: 0,
                  bottom: 0,
                  child: ColoredBox(color: SceneTheme.of(context).text),
                ),
                Row(
                  children: [
                    for (var i = 0; i < view.days.length; i++)
                      SizedBox(
                        width: width,
                        child: _day(context, i, covered: (i - at).abs() < .5),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// [covered] si tiene detrás el recuadro.
  Widget _day(BuildContext context, int i, {required bool covered}) {
    final t = SceneTheme.of(context);
    final d = view.days[i], chosen = i == view.dayIndex;
    final color = covered ? t.back : t.text;
    final max = units.degrees(d.max), min = units.degrees(d.min);
    final letter = units.temperature.letter;
    return Semantics(
      button: true,
      selected: chosen,
      label:
          '${i == 0 ? tr.today : tr.weekday(d.date)}, ${d.sky.label}, '
          '${tr.maxMin(max, min)}',
      onTap: () => onSelect(i),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(i),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            spacing: 3,
            children: [
              Text(
                i == 0 ? tr.today : tr.shortWeekday(d.date),
                maxLines: 1,
                style: pixelText(15, color),
              ),
              SkyIcon(d.sky, color: color),
              MeasureText(Measure('$max°', letter), size: 15, color: color),
              MeasureText(
                Measure('$min°', letter),
                size: 14,
                color: covered ? t.back : t.soft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso de datos o de error, atribución y privacidad.
class PanelFooter extends ConsumerWidget {
  const PanelFooter({super.key, required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = SceneTheme.of(context);
    final view = state.view, failure = state.failure;
    final notice = failure == null
        ? null
        : view == null
        ? '${failure.message}.'
        : '${failure.message}. '
              '${dataFromText(view.forecast.fetchedAt, view.now)}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (notice != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(notice, style: pixelText(16, t.text)),
          ),
          const SizedBox(height: 8),
          PixelButton(
            state.loading ? tr.loading : tr.retry,
            framed: true,
            onPressed: state.loading
                ? null
                : ref.read(homeProvider.notifier).refresh,
          ),
          const SizedBox(height: 12),
        ],
        if (view?.point != null) ...[
          const ShareButton(),
          const SizedBox(height: 12),
        ],
        if (view != null) _Credit(view.forecast),
        Transform.translate(
          offset: const Offset(-12, 0),
          child: Wrap(
            children: [
              if (view != null) const UnitsButton(),
              if (view != null) const WidgetsButton(),
              const AboutButton(),
            ],
          ),
        ),
        const MadeBy(),
      ],
    );
  }
}
