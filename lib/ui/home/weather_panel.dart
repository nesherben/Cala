import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/air.dart';
import '../../domain/forecast.dart';
import '../../scene/bitmaps.dart';
import '../../support/coffee.dart';
import '../about/about_button.dart';
import '../dates.dart';
import '../diary/diary_screen.dart';
import '../moon/moon_row.dart';
import '../onboarding/first_tip.dart';
import '../pin/widgets_screen.dart';
import '../providers.dart';
import '../settings/settings_screen.dart';
import '../share/share_button.dart';
import '../units/units_controller.dart';
import '../wallpaper/wallpaper_screen.dart';
import '../widgets/measure_text.dart';
import '../widgets/motion.dart';
import '../widgets/open_link.dart';
import '../widgets/scene_theme.dart';
import '../widgets/sky_icon.dart';
import 'feast_controller.dart';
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
        const FirstTip(),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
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
        // En una línea, para que nada se mueva al pasar de un día a otro.
        if ([
              if (ref.watch(feastProvider) case final feast?)
                ?tr.feastLine(feast),
              ?view.rain,
            ]
            case final line when line.isNotEmpty)
          Text(line.join(' · '), style: pixelText(17, t.text)),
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

/// Cuántas casillas lleva cada fila para repartir [n] sin que quede una suelta: siete
/// son tres, dos y dos.
List<int> rowsFor(int n, int most) {
  final rows = (n / most).ceil();
  return [for (var i = 0; i < rows; i++) (n + rows - 1 - i) ~/ rows];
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
    final ground = p == null ? null : groundAt(view.forecast.hours, p);
    final groups = {
      tr.weatherGroup: [
        (tr.feelsLike, _or(p?.feelsLike, units.temperatureOf)),
        if (!view.isPast && has((h) => h.rainProbability))
          (tr.rain, _percent(p?.rainProbability)),
        if (has((h) => h.rainMm)) (tr.amount, _or(p?.rainMm, units.amount)),
        (tr.wind, _or(p?.windKmh, units.speed)),
        if (has((h) => h.gustKmh)) (tr.gusts, _or(p?.gustKmh, units.speed)),
        (tr.humidity, _percent(p?.humidity)),
        (tr.clouds, _percent(p?.cloud)),
        if (has((h) => h.visibility))
          (tr.visibility, _or(p?.visibility, units.distance)),
        if (ground != null || has((h) => h.groundTemp))
          (
            tr.ground,
            p?.groundTemp == null && ground != null
                ? Measure(tr.groundIs(ground))
                : _or(p?.groundTemp, units.temperatureOf),
          ),
      ],
      tr.skyGroup: [
        (tr.sunrise, _sun(view.day.sunrise)),
        (tr.sunset, _sun(view.day.sunset)),
        if (view.day.sunHours case final hours?)
          (tr.sunHours, Measure(tr.decimal(hours), ' h')),
        if (has((h) => h.uv)) ('UV', _uv(p?.uv)),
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
        final most = ((box.maxWidth + gap) / (word + gap)).floor().clamp(1, 3);
        Widget fact(String name, Measure value) => MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: pixelText(14, t.soft)),
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Swap('$value', child: MeasureText(value, size: 19)),
                  if (name == tr.wind &&
                      p?.windFrom != null &&
                      units.speed(p!.windKmh ?? 0).value != '0')
                    _WindArrow(p.windFrom!),
                  if (name == tr.ground &&
                      p?.groundTemp != null &&
                      ground != null)
                    Text(
                      // Con nieve, cuánta.
                      ground == Ground.snow
                          ? '${tr.groundIs(ground)} ${units.snow(p!.snowDepth!)}'
                          : tr.groundIs(ground),
                      style: pixelText(15, t.soft),
                    ),
                ],
              ),
            ],
          ),
        );
        Widget table(List<(String, Measure)> facts) {
          var at = 0;
          return Column(
            spacing: 10,
            children: [
              for (final count in rowsFor(facts.length, most))
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: gap,
                  children: [
                    for (final (name, value) in facts.sublist(at, at += count))
                      Expanded(child: fact(name, value)),
                  ],
                ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final MapEntry(key: title, value: facts) in groups.entries)
              if (facts.isNotEmpty) ...[
                _GroupTitle(title, first: title == tr.weatherGroup),
                table(facts),
                if (title == tr.skyGroup)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: MoonRow(view),
                  ),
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
    // «Today 24» es más largo que «Hoy 24».
    final letters = tr.today.length > 3 ? 4.6 : 3.9;
    final need = MediaQuery.textScalerOf(context).scale(14) * letters + 5;
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.max(need, box.maxWidth / 5.5);
        final row = _DayRow(
          // Con otro ancho, o al llegar los días pasados, se coloca de nuevo.
          key: ValueKey((width, view.todayIndex)),
          view,
          units,
          width: width,
          room: box.maxWidth,
          onSelect: onSelect,
        );
        // Hasta los bordes de la pantalla, por encima de los márgenes del panel.
        return OverflowBox(
          fit: OverflowBoxFit.deferToChild,
          minWidth: box.maxWidth + _DayRow.margin * 2,
          maxWidth: box.maxWidth + _DayRow.margin * 2,
          child: row,
        );
      },
    );
  }
}

/// Empieza con ayer y hoy enteros, y asoma un día más por cada lado: así se ve que hay
/// días pasados y que se desliza. Mientras quede algo por ver, ese extremo lleva una trama
/// de puntos.
class _DayRow extends StatefulWidget {
  const _DayRow(
    this.view,
    this.units, {
    super.key,
    required this.width,
    required this.room,
    required this.onSelect,
  });

  final ForecastView view;
  final Units units;

  /// El del panel, a cada lado.
  static const margin = 18.0;

  /// Lo que mide un día y lo que mide el panel sin sus márgenes.
  final double width, room;
  final ValueChanged<int> onSelect;

  @override
  State<_DayRow> createState() => _DayRowState();
}

class _DayRowState extends State<_DayRow> {
  late final double _home = math.max(
    0,
    (widget.view.todayIndex - 1.25) * widget.width,
  );
  late final _scroll = ScrollController(initialScrollOffset: _home);

  double get _end =>
      math.max(0, widget.view.days.length * widget.width - widget.room);

  @override
  void didUpdateWidget(_DayRow old) {
    super.didUpdateWidget(old);
    final view = widget.view, was = old.view;
    if (view.dayIndex == was.dayIndex || !_scroll.hasClients) return;
    // Al volver a «Ahora», la fila también vuelve. Si no, el día elegido entra entero.
    final at = _scroll.position, left = view.dayIndex * widget.width;
    final margin = widget.width * .25;
    final to = view.isNow
        ? _home
        : at.pixels.clamp(
            left + widget.width + margin - widget.room,
            math.max(left - margin, left + widget.width + margin - widget.room),
          );
    final end = to.clamp(0.0, at.maxScrollExtent).toDouble();
    final time = motion(context);
    if (time == Duration.zero) {
      _scroll.jumpTo(end);
    } else {
      _scroll.animateTo(end, duration: time, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _DayRow(:view, :width) = widget;
    final row = SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: _DayRow.margin),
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
    return ListenableBuilder(
      listenable: _scroll,
      child: row,
      builder: (context, row) {
        final at = _scroll.hasClients ? _scroll.offset : _home;
        return Stack(
          children: [
            ?row,
            for (final (way, left) in [(-1, at), (1, _end - at)])
              if (left > .5)
                Positioned(
                  left: way < 0 ? 0 : null,
                  right: way > 0 ? 0 : null,
                  top: 0,
                  bottom: 0,
                  width: _DayRow.margin + 14,
                  // Sin estorbar: el día de debajo se sigue tocando.
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _EdgeShade(
                        SceneTheme.of(context).dim,
                        way,
                        // Salen poco a poco: del todo, a algo más de medio día del final.
                        math.min(1, left / 48),
                        MediaQuery.devicePixelRatioOf(context),
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  /// [covered] si tiene detrás el recuadro.
  Widget _day(BuildContext context, int i, {required bool covered}) {
    final _DayRow(:view, :units, :onSelect) = widget;
    final t = SceneTheme.of(context);
    final d = view.days[i], today = view.todayIndex;
    // Los pasados, más apagados.
    final color = covered
        ? t.back
        : i < today
        ? t.soft
        : t.text;
    final max = units.degrees(d.max), min = units.degrees(d.min);
    final letter = units.temperature.letter;
    final near = switch (i - today) {
      0 => '${tr.today}, ',
      -1 => '${tr.yesterday}, ',
      _ => '',
    };
    return Semantics(
      button: true,
      selected: i == view.dayIndex,
      label:
          '$near${tr.longDate(d.date)}, '
          '${d.sign.label}, '
          '${tr.maxMin(max, min)}',
      onTap: () => onSelect(i),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 7),
          child: Column(
            spacing: 5,
            children: [
              Text(
                '${i == today ? tr.today : tr.shortWeekday(d.date)} '
                '${d.date.day}',
                maxLines: 1,
                style: pixelText(14, color),
              ),
              PixelIcon(signBitmaps[d.sign]!, color: color),
              // Con tres cifras o bajo cero, un poco más pequeño antes que cortado.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  spacing: 5,
                  children: [
                    MeasureText(
                      Measure('$max°', letter),
                      size: 15,
                      color: color,
                    ),
                    MeasureText(
                      Measure('$min°', letter),
                      size: 14,
                      color: covered ? t.back : t.soft,
                    ),
                  ],
                ),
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
    final tiles = [
      if (view != null) ...[
        if (ref.watch(canAddWidgetsProvider).value == true ||
            (ref.watch(placedWidgetsProvider).value ?? const []).isNotEmpty)
          const WidgetsButton(),
        if (ref.watch(wallpaperInfoProvider).value != null)
          const WallpaperButton(),
        const SettingsButton(),
      ],
      const AboutButton(tile: true),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (view?.point != null) const ShareButton(),
        _GroupTitle(tr.more, first: false),
        if (view != null) ...[const DiaryButton(), const SizedBox(height: 8)],
        // Cuatro van en dos filas: arriba, lo que se saca de la app.
        if (tiles.length > 3) ...[
          _Menu(tiles.sublist(0, 2)),
          const SizedBox(height: 8),
          _Menu(tiles.sublist(2)),
        ] else
          _Menu(tiles),
        const SizedBox(height: 12),
        if (view != null) _Credit(view.forecast),
        const SizedBox(height: 8),
        // A la izquierda, quién lo hace; a la derecha, a la misma altura, su café. Con la
        // letra muy grande, debajo.
        const Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [MadeBy(), CoffeeForCala()],
        ),
      ],
    );
  }
}

/// Botones iguales, uno al lado del otro o, con la letra muy grande, en columna.
class _Menu extends StatelessWidget {
  const _Menu(this.buttons);

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => buttons.isEmpty
      ? const SizedBox.shrink()
      : MediaQuery.textScalerOf(context).scale(10) > 13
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

/// Trama de un tono más claro que el fondo, pegada al borde de la pantalla: los puntos se aclaran hacia
/// dentro, y también arriba y abajo para no acabar en seco. [way] es −1 a la izquierda y 1 a la
/// derecha.
class _EdgeShade extends CustomPainter {
  const _EdgeShade(this.color, this.way, this.strength, this.density);

  final Color color;
  final int way;

  /// De 0, ningún punto, a 1.
  final double strength;
  final double density;

  static const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    // Un número entero de píxeles de la pantalla: así todos los puntos miden igual.
    final dot = (2 * density).round() / density;
    final columns = size.width ~/ dot, rows = size.height ~/ dot;
    for (var i = 0; i < columns; i++) {
      final x = way < 0 ? i * dot : size.width - (i + 1) * dot;
      for (var j = 0; j < rows; j++) {
        final ends = math.min(1.0, (math.min(j, rows - 1 - j) + 1) / 9);
        final full = .75 * strength * (1 - i / columns) * ends;
        if (full <= (_bayer[j % 4 * 4 + i % 4] + .5) / 16) continue;
        canvas.drawRect(Rect.fromLTWH(x, j * dot, dot, dot), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_EdgeShade old) =>
      old.color != color ||
      old.way != way ||
      old.density != density ||
      old.strength != strength;
}
