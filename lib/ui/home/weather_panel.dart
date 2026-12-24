import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/air.dart';
import '../../domain/forecast.dart';
import '../../scene/bitmaps.dart';
import '../about/about_button.dart';
import '../providers.dart';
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
        FailureNotice(state: state),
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
        HourBars(
          view: view,
          units: units,
          // Con TalkBack se va más despacio: la hora se queda.
          onSelect: MediaQuery.accessibleNavigationOf(context)
              ? home.selectSlot
              : home.peekSlot,
        ),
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

  /// Desde aquí se ve lejos: metros a partir de los que la visibilidad no dice nada.
  static const _clear = 10000.0;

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

  /// «64 % crece», o «nueva» y «llena» cuando casi lo está.
  Measure _moon(double phase) {
    final lit = ((1 - math.cos(phase * 2 * math.pi)) * 50).round();
    if (lit <= 1) return Measure(tr.newMoon);
    if (lit >= 99) return Measure(tr.fullMoon);
    return Measure('$lit', '${tr.percent} ${tr.moonGrows(phase < .5)}');
  }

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
    final groups = {
      tr.weatherGroup: [
        (tr.feelsLike, _or(p?.feelsLike, units.temperatureOf)),
        if (has((h) => h.rainProbability))
          (tr.rain, _percent(p?.rainProbability)),
        if (has((h) => h.rainMm)) (tr.amount, _or(p?.rainMm, units.amount)),
        (tr.wind, _or(p?.windKmh, units.speed)),
        if (has((h) => h.gustKmh)) (tr.gusts, _or(p?.gustKmh, units.speed)),
        (tr.humidity, _percent(p?.humidity)),
        // Estos dos, solo el día en que importan.
        if (view.slots
            .skip(from)
            .any((s) => (s.point?.visibility ?? _clear) < _clear))
          (tr.visibility, _or(p?.visibility, units.distance)),
        if (view.slots.any((s) => (s.point?.snowDepth ?? 0) >= .01))
          (tr.snowDepth, _or(p?.snowDepth, units.snow)),
      ],
      tr.skyGroup: [
        (tr.sunrise, _sun(view.day.sunrise)),
        (tr.sunset, _sun(view.day.sunset)),
        if (view.day.sunHours case final hours?)
          (tr.sunHours, Measure(tr.decimal(hours), ' h')),
        if (has((h) => h.uv)) ('UV', _uv(p?.uv)),
        (tr.moon, _moon(view.moon)),
      ],
      tr.air: [
        if (has((h) => h.aqi)) (tr.airQuality, _air(p?.aqi)),
        if (has((h) => h.pollen?.toDouble()))
          (
            tr.pollen,
            p?.pollen == null ? _none : Measure(tr.pollenLevel(p!.pollen!)),
          ),
        if (has((h) => h.pressure))
          (tr.pressure, _or(p?.pressure, units.pressure)),
      ],
      tr.seaGroup: [
        if (has((h) => h.wave)) (tr.waves, _or(p?.wave, units.wave)),
        if (has((h) => h.seaTemp))
          (tr.water, _or(p?.seaTemp, units.temperatureOf)),
      ],
    };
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
        Widget table(List<(String, Measure)> facts) => Wrap(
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
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Swap('$value', child: MeasureText(value, size: 19)),
                          if (name == tr.wind &&
                              p?.windFrom != null &&
                              units.speed(p!.windKmh ?? 0).value != '0')
                            _WindArrow(p.windFrom!),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final MapEntry(key: title, value: facts) in groups.entries)
              if (facts.isNotEmpty) ...[
                _GroupTitle(title, first: title == tr.weatherGroup),
                table(facts),
              ],
          ],
        );
      },
    );
  }
}

/// El título de un grupo, con una raya hasta el borde.
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, {required this.first});

  final String title;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 16, bottom: 8),
      child: Row(
        spacing: 10,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: pixelText(16, t.text)),
          ),
          Expanded(
            child: Container(height: 2, color: t.soft.withValues(alpha: .35)),
          ),
        ],
      ),
    );
  }
}

/// Hacia dónde sopla el viento, en ocho direcciones. Viene de [from] grados.
class _WindArrow extends StatelessWidget {
  const _WindArrow(this.from);

  final double from;

  @override
  Widget build(BuildContext context) {
    final to = ((from + 180) / 45).round() % 8;
    return Semantics(
      label: tr.windFrom((from / 45).round() % 8),
      child: RotatedBox(
        quarterTurns: to ~/ 2,
        child: PixelIcon(
          to.isEven ? arrowBitmap : arrowSlantBitmap,
          color: SceneTheme.of(context).text,
          size: 18,
        ),
      ),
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
            child: Text.rich(
              TextSpan(
                text: '${tr.credit(forecast.source.label)}.',
                style: TextStyle(
                  decoration: TextDecoration.underline,
                  decorationColor: t.soft,
                ),
                children: [
                  for (final more in [
                    if (forecast.hasAir) tr.airCredit,
                    if (forecast.hasSea) tr.seaCredit,
                  ])
                    TextSpan(
                      text: '\n$more',
                      style: const TextStyle(decoration: TextDecoration.none),
                    ),
                ],
              ),
              style: pixelText(14, t.soft),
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
          '${i == 0 ? '${tr.today}, ' : ''}${tr.longDate(d.date)}, '
          '${d.sky.label}, '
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
              Text(
                tr.shortDate(d.date),
                maxLines: 1,
                style: pixelText(14, covered ? t.back : t.soft),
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
    final view = state.view;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (view?.point != null) const ShareButton(),
        _GroupTitle(tr.more, first: false),
        _Menu([
          if (view != null) const UnitsButton(),
          if (view != null && ref.watch(canAddWidgetsProvider).value == true)
            const WidgetsButton(),
          const AboutButton(tile: true),
        ]),
        const SizedBox(height: 12),
        if (view != null) _Credit(view.forecast),
        const MadeBy(),
      ],
    );
  }
}

/// Botones iguales, uno al lado del otro o, con la letra muy grande, en columna.
class _Menu extends StatelessWidget {
  const _Menu(this.buttons);

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) > 13
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: buttons,
        )
      : IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [for (final b in buttons) Expanded(child: b)],
          ),
        );
}

/// Qué ha fallado y de cuándo son los datos, con «Reintentar».
class FailureNotice extends ConsumerWidget {
  const FailureNotice({super.key, required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = state.view, failure = state.failure;
    if (failure == null) return const SizedBox.shrink();
    final t = SceneTheme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(border: Border.all(color: t.soft, width: 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              view == null
                  ? '${failure.message}.'
                  : '${failure.message}. '
                        '${dataFromText(view.forecast.fetchedAt, view.now)}.',
              style: pixelText(16, t.text),
            ),
          ),
          PixelButton(
            state.loading ? tr.loading : tr.retry,
            framed: true,
            onPressed: state.loading
                ? null
                : ref.read(homeProvider.notifier).refresh,
          ),
        ],
      ),
    );
  }
}
