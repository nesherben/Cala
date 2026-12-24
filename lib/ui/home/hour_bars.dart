import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../scene/bitmaps.dart';
import '../widgets/scene_theme.dart';
import '../dates.dart';
import 'home_state.dart';

/// Una barra por hora real del día. Se toca o se arrastra de lado.
class HourBars extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => pick(d.localPosition),
            onHorizontalDragStart: (d) => pick(d.localPosition),
            onHorizontalDragUpdate: (d) => pick(d.localPosition),
            child: CustomPaint(
              size: Size(box.maxWidth, 86 + scaler.scale(14) * 1.4),
              painter: _BarsPainter(
                view,
                t,
                scaler,
                DefaultTextStyle.of(context).style,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.view, this.t, this.scaler, this.base);

  final ForecastView view;
  final Tones t;
  final TextScaler scaler;
  final TextStyle base;

  static const _floor = 80.0;

  @override
  void paint(Canvas canvas, Size size) {
    final slots = view.slots;
    final step = size.width / slots.length, width = step - 3;
    final temps = [for (final s in slots) ?s.point?.temp];
    final min = temps.isEmpty ? 0.0 : temps.reduce(math.min);
    final max = temps.isEmpty ? 0.0 : temps.reduce(math.max);
    final paint = Paint()..isAntiAlias = false;
    for (var i = 0; i < slots.length; i++) {
      final p = slots[i].point, chosen = i == view.slotIndex;
      // Lo que viene se ve más que lo que ya ha pasado.
      final side = i < view.slotIndex ? t.mid : t.soft;
      final height = p == null
          ? 10.0
          : (14 + (p.temp - min) / math.max(max - min, 3) * 50).roundToDouble();
      final bar = Rect.fromLTWH(i * step + 1.5, _floor - height, width, height);
      if (chosen) {
        paint.color = t.text;
        canvas.drawRect(bar, paint);
        _boat(canvas, bar, size.width, paint);
      } else if (p == null || p.sky.isWet) {
        _checker(canvas, bar, paint..color = p == null ? t.dim : side);
      } else {
        paint.color = side;
        canvas.drawRect(bar, paint);
      }
    }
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
  static void _boat(Canvas canvas, Rect bar, double width, Paint paint) {
    const s = 2.0;
    final left = (bar.center.dx - 4.5 * s).clamp(0.0, width - 9 * s);
    final top = bar.top - 1 - boatBitmap.length * s;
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
      old.view != view || old.t.c != t.c || old.scaler != scaler;
}
