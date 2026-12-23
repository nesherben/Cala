import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/forecast.dart';
import '../about/about_screen.dart';
import '../spanish.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'home_controller.dart';
import 'home_state.dart';
import 'hour_bars.dart';

/// Hora, barras, datos, días y pie.
class WeatherPanel extends ConsumerWidget {
  const WeatherPanel({super.key, required this.state, required this.view});

  final HomeState state;
  final ForecastView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = SceneTheme.of(context);
    final home = ref.read(homeProvider.notifier);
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
              Text(
                '${two(view.slot.hour)}:00 ${view.dayName}',
                style: pixelText(22, t.text, bold: true),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!still)
                    PixelButton(
                      state.playing ? 'Parar' : 'Ver el día',
                      onPressed: home.togglePlay,
                    ),
                  if (!view.isNow)
                    PixelButton('Ahora', onPressed: home.goToNow),
                ],
              ),
            ],
          ),
        ),
        if (view.rain case final rain?) ...[
          Text(rain, style: pixelText(17, t.text)),
          const SizedBox(height: 6),
        ],
        HourBars(view: view, onSelect: home.selectSlot),
        const SizedBox(height: 12),
        _Days(view, onSelect: home.selectDay),
        const SizedBox(height: 14),
        _Facts(view),
        const SizedBox(height: 14),
        PanelFooter(state: state),
      ],
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts(this.view);

  final ForecastView view;

  static const _none = '–';

  String _unit(double? v, String unit) =>
      v == null ? _none : '${v.round()}$unit';

  String _millimetres(double? v) =>
      v == null ? _none : '${v.toStringAsFixed(1).replaceAll('.', ',')} mm';

  String _uv(double? v) {
    if (v == null) return _none;
    final n = v.round();
    final level = switch (n) {
      <= 2 => 'bajo',
      <= 5 => 'moderado',
      <= 7 => 'alto',
      <= 10 => 'muy alto',
      _ => 'extremo',
    };
    return '$n $level';
  }

  String _sun(DateTime? utc) {
    if (utc != null) return clock(view.city.local(utc));
    return view.day.alwaysUp ? 'Sol todo el día' : 'Noche polar';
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
      ('Sensación', _unit(p?.feelsLike, '°')),
      if (has((h) => h.rainProbability))
        ('Lluvia', _unit(p?.rainProbability, ' %')),
      ('Viento', _unit(p?.windKmh, ' km/h')),
      if (has((h) => h.rainMm)) ('Cantidad', _millimetres(p?.rainMm)),
      if (has((h) => h.gustKmh)) ('Rachas', _unit(p?.gustKmh, ' km/h')),
      ('Humedad', _unit(p?.humidity, ' %')),
      if (has((h) => h.uv)) ('UV', _uv(p?.uv)),
      ('Amanece', _sun(view.day.sunrise)),
      ('Anochece', _sun(view.day.sunset)),
    ];
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final columns = large ? 2 : 3;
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
                      Text(value, style: pixelText(19, t.text)),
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

class _Days extends StatelessWidget {
  const _Days(this.view, {required this.onSelect});

  final ForecastView view;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    // Se escala el tamaño de letra real: Android no agranda todos por igual.
    final need = MediaQuery.textScalerOf(context).scale(15) * 2.4 + 4;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.max(math.max(48.0, need), box.maxWidth / 7);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Con letra normal caben los siete y no hay nada que desplazar.
          physics: width * view.days.length <= box.maxWidth + .5
              ? const NeverScrollableScrollPhysics()
              : null,
          child: Row(
            children: [
              for (var i = 0; i < view.days.length; i++)
                SizedBox(width: width, child: _day(context, i)),
            ],
          ),
        );
      },
    );
  }

  Widget _day(BuildContext context, int i) {
    final t = SceneTheme.of(context);
    final d = view.days[i], chosen = i == view.dayIndex;
    final color = chosen ? t.back : t.text;
    return Semantics(
      button: true,
      selected: chosen,
      label:
          '${i == 0 ? 'Hoy' : weekday(d.date)}, ${d.sky.label}, '
          'máxima ${d.max.round()}, mínima ${d.min.round()}',
      onTap: () => onSelect(i),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(i),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 5),
          color: chosen ? t.text : null,
          child: Column(
            spacing: 3,
            children: [
              Text(
                i == 0 ? 'Hoy' : shortWeekday(d.date),
                maxLines: 1,
                style: pixelText(15, color),
              ),
              SkyIcon(d.sky, color: color),
              Text(
                '${d.max.round()}°',
                maxLines: 1,
                style: pixelText(15, color),
              ),
              Text(
                '${d.min.round()}°',
                maxLines: 1,
                style: pixelText(14, chosen ? t.back : t.soft),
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
        : '${failure.message}. Datos de '
                  '${whenFetched(view.forecast.fetchedAt, view.now)}.'
              .replaceFirst('de el ', 'del ');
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
            state.loading ? 'Cargando' : 'Reintentar',
            framed: true,
            onPressed: state.loading
                ? null
                : ref.read(homeProvider.notifier).refresh,
          ),
          const SizedBox(height: 12),
        ],
        if (view != null)
          Text(
            'Datos de ${view.forecast.source.label} (CC BY 4.0), '
            'adaptados por Cala.',
            style: pixelText(14, t.soft),
          ),
        Transform.translate(
          offset: const Offset(-12, 0),
          child: PixelButton(
            'Fuentes y privacidad',
            onPressed: () {
              ref.read(homeProvider.notifier).pause();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SceneTheme(
                    notifier: SceneTheme.notifierOf(context),
                    child: const AboutScreen(),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
