import 'dart:math' as math;

import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../scene/bitmaps.dart';
import '../widgets/edge_drag.dart';
import '../widgets/motion.dart';
import '../widgets/scene_theme.dart';
import '../dates.dart';
import 'home_state.dart';
import 'timeline_sky.dart';

/// Una barra por hora real del día, sobre el cielo de ese día. Se toca o se arrastra
/// de lado.
class HourBars extends StatefulWidget {
  const HourBars({
    super.key,
    required this.view,
    required this.units,
    required this.onSelect,
  });

  final ForecastView view;
  final Units units;
  final ValueChanged<int> onSelect;

  @override
  State<HourBars> createState() => _HourBarsState();
}

/// Dónde está el velero, en barras, y lo alta que es cada una.
typedef _Frame = ({double at, List<double> heights});

class _HourBarsState extends State<HourBars>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, value: 1);
  late _Frame _to = _frameOf(widget.view), _from = _to;
  TimelineSky? _sky;

  static _Frame _frameOf(ForecastView view) {
    final temps = [for (final s in view.slots) ?s.point?.temp];
    final min = temps.isEmpty ? 0.0 : temps.reduce(math.min);
    final max = temps.isEmpty ? 0.0 : temps.reduce(math.max);
    return (
      at: view.slotIndex.toDouble(),
      heights: [
        for (final s in view.slots)
          s.point == null
              ? 10.0
              : (14 + (s.point!.temp - min) / math.max(max - min, 3) * 50)
                    .roundToDouble(),
      ],
    );
  }

  /// Lo que se ve ahora mismo, de camino a [_to].
  _Frame get _now {
    final t = Curves.easeOutCubic.transform(_move.value);
    // Los días con cambio de hora tienen una barra más o una menos.
    final same = _from.heights.length == _to.heights.length;
    return (
      at: math.min(lerpDouble(_from.at, _to.at, t)!, _to.heights.length - 1.0),
      heights: same
          ? [
              for (final (i, h) in _to.heights.indexed)
                lerpDouble(_from.heights[i], h, t)!,
            ]
          : _to.heights,
    );
  }

  @override
  void didUpdateWidget(HourBars old) {
    super.didUpdateWidget(old);
    final to = _frameOf(widget.view);
    if (to.at == _to.at && listEquals(to.heights, _to.heights)) return;
    _from = _now;
    // Al arrastrar, pegado al dedo; de un salto o a otro día, con calma.
    final near =
        (to.at - _to.at).abs() < 3 && listEquals(to.heights, _to.heights);
    _to = to;
    _move
      ..duration = motion(context, near ? 110 : 300)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  TimelineSky _skyFor(double width) {
    final view = widget.view,
        slots = view.slots,
        scene = view.scene(widget.units);
    final size = Size(width, _BarsPainter._floor), old = _sky;
    if (old != null && old.fits(size, scene)) return old;
    return _sky = TimelineSky(size, scene, (x) {
      final at = (x / width * slots.length).clamp(0, slots.length - .001);
      return slots[at.floor()].hour + at % 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final HourBars(:view, :units, :onSelect) = widget;
    final t = SceneTheme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final last = view.slots.length - 1, i = view.slotIndex;
    return Semantics(
      container: true,
      slider: true,
      label: tr.hourOfDay,
      value: view.spoken(i, units),
      increasedValue: i < last ? view.spoken(i + 1, units) : null,
      decreasedValue: i > 0 ? view.spoken(i - 1, units) : null,
      onIncrease: i < last ? () => onSelect(i + 1) : null,
      onDecrease: i > 0 ? () => onSelect(i - 1) : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          void pick(Offset p) {
            final n = (p.dx / box.maxWidth * view.slots.length).floor();
            final to = n.clamp(0, last);
            if (to == view.slotIndex) return;
            HapticFeedback.selectionClick();
            onSelect(to);
          }

          // Solo gestos horizontales: el vertical sigue desplazando la pantalla.
          return EdgeDrag(
            onDrag: (part) => pick(Offset(part * box.maxWidth, 0)),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => pick(d.localPosition),
              onHorizontalDragStart: (d) => pick(d.localPosition),
              onHorizontalDragUpdate: (d) => pick(d.localPosition),
              child: AnimatedBuilder(
                animation: _move,
                builder: (context, _) => CustomPaint(
                  size: Size(
                    box.maxWidth,
                    _BarsPainter._floor + 6 + scaler.scale(14) * 1.4,
                  ),
                  painter: _BarsPainter(
                    view,
                    t,
                    scaler,
                    DefaultTextStyle.of(context).style,
                    _now,
                    _skyFor(box.maxWidth),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.view, this.t, this.scaler, this.base, this.frame, this.sky);

  final ForecastView view;
  final Tones t;
  final TextScaler scaler;
  final TextStyle base;
  final _Frame frame;
  final TimelineSky sky;

  /// Alto del cielo por encima de la barra más alta con su velero.
  static const _sky = 32.0;
  static const _floor = _sky + 80;

  @override
  void paint(Canvas canvas, Size size) {
    final slots = view.slots;
    final step = size.width / slots.length, width = step - 3;
    final paint = Paint()..isAntiAlias = false;
    sky.paint(canvas, day: t.dim, star: t.soft);
    for (var i = 0; i < slots.length; i++) {
      final p = slots[i].point;
      // Lo que viene se ve más que lo que ya ha pasado.
      final side = i < frame.at ? t.mid : t.soft;
      final height = frame.heights[i].roundToDouble();
      final bar = Rect.fromLTWH(i * step + 1.5, _floor - height, width, height);
      // Un filo oscuro la separa del cielo de día.
      canvas.drawRect(
        Rect.fromLTRB(bar.left - 1.5, bar.top - 2, bar.right + 1.5, bar.bottom),
        paint..color = t.back,
      );
      // Se enciende según llega el velero.
      final near = math.max(0.0, 1 - (i - frame.at).abs());
      if (near < .5 && (p == null || p.sky.isWet)) {
        _checker(canvas, bar, paint..color = p == null ? t.dim : side);
      } else {
        paint.color = Color.lerp(side, t.text, near)!;
        canvas.drawRect(bar, paint);
      }
    }
    // Entre dos horas, a media altura de sus barras y a media hora.
    final a = frame.at.floor(), b = frame.at.ceil(), part = frame.at - a;
    final center = (frame.at + .5) * step;
    final top = lerpDouble(frame.heights[a], frame.heights[b], part)!;
    _boat(
      canvas,
      center,
      _floor - top.roundToDouble(),
      size.width,
      paint..color = t.text,
    );
    paintTimelineOrb(
      canvas,
      size.width,
      center,
      lerpDouble(slots[a].hour, slots[b].hour, part)!,
      sky.scene,
      low: _sky - 18,
      light: t.text,
      shade: t.mid,
      back: t.back,
    );
    if (view.isToday) {
      paint.color = t.text;
      canvas.drawRect(
        Rect.fromLTWH(view.nowIndex * step + 1.5, _floor + 2, width, 2),
        paint,
      );
    }
    for (final hour in const [0, 6, 12, 18, 23]) {
      final i = slots.indexWhere((s) => s.hour == hour);
      if (i < 0) continue;
      final text = TextPainter(
        text: TextSpan(
          text: two(hour),
          style: base.merge(pixelText(14, t.soft)),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final x = (i + .5) * step - text.width / 2;
      text.paint(
        canvas,
        Offset(x.clamp(0, size.width - text.width), _floor + 7),
      );
      text.dispose();
    }
  }

  /// El velero de la cala navega sobre la barra elegida.
  static void _boat(
    Canvas canvas,
    double center,
    double floor,
    double width,
    Paint paint,
  ) {
    const s = 2.0;
    final left = (center - 4.5 * s).clamp(0.0, width - 9 * s);
    final top = floor - 1 - boatBitmap.length * s;
    for (var y = 0; y < boatBitmap.length; y++) {
      for (var x = 0; x < boatBitmap[y].length; x++) {
        if (boatBitmap[y][x] == '#') {
          canvas.drawRect(
            Rect.fromLTWH(left + x * s, top + y * s, s, s),
            paint,
          );
        }
      }
    }
  }

  static void _checker(Canvas canvas, Rect bar, Paint paint) {
    const s = 2.0;
    canvas
      ..save()
      ..clipRect(bar, doAntiAlias: false);
    var odd = false;
    for (var y = bar.top; y < bar.bottom; y += s) {
      for (var x = bar.left + (odd ? s : 0); x < bar.right; x += s * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, s, s), paint);
      }
      odd = !odd;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.frame != frame ||
      old.sky != sky ||
      old.view != view ||
      old.t.c != t.c ||
      old.scaler != scaler;
}
