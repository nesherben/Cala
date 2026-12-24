import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../widgets/motion.dart';
import '../widgets/scene_theme.dart';

/// Actualizar al tirar de la pantalla: una fila que se abre entre la escena y la hora, con
/// un sol al que le salen los rayos o, de noche, una luna que crece. Luego dice ahí cómo
/// ha ido y se cierra.
class RefreshStrip extends StatefulWidget {
  const RefreshStrip({
    super.key,
    required this.pull,
    required this.busy,
    required this.message,
    required this.night,
  });

  /// Cuánto se ha tirado: con 1, al soltar se actualiza.
  final double pull;
  final bool busy, night;
  final String? message;

  @override
  State<RefreshStrip> createState() => _RefreshStripState();
}

class _RefreshStripState extends State<RefreshStrip> {
  static const _tall = 30.0;
  Timer? _timer;
  int _frame = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(RefreshStrip old) {
    super.didUpdateWidget(old);
    if (old.busy != widget.busy) _run();
  }

  void _run() {
    _timer?.cancel();
    _frame = 0;
    if (!widget.busy || MediaQuery.disableAnimationsOf(context)) return;
    _timer = Timer.periodic(
      const Duration(milliseconds: 110),
      (_) => setState(() => _frame++),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    final pulling = !widget.busy && widget.message == null;
    final text = pulling
        ? (widget.pull < 1 ? tr.pullMore : tr.pullRelease)
        : widget.message ?? tr.updating;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          CustomPaint(
            size: const Size.square(18),
            painter: SkyDial(
              fill: pulling ? widget.pull : 1,
              frame: widget.busy ? _frame : null,
              night: widget.night,
              color: t.text,
              dim: t.dim,
            ),
          ),
          Expanded(
            child: Semantics(
              liveRegion: !pulling,
              child: Text(text, style: pixelText(16, t.text)),
            ),
          ),
        ],
      ),
    );
    final Widget body;
    if (!pulling) {
      body = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _tall),
        child: row,
      );
    } else if (widget.pull > 0) {
      body = ClipRect(
        child: SizedBox(
          height: _tall * widget.pull,
          child: OverflowBox(
            alignment: Alignment.bottomLeft,
            minHeight: 0,
            maxHeight: double.infinity,
            child: row,
          ),
        ),
      );
    } else {
      body = const SizedBox(width: double.infinity);
    }
    // Con duración cero, `AnimatedSize` se queda a medias.
    if (MediaQuery.disableAnimationsOf(context)) return body;
    return AnimatedSize(
      // Con el dedo, se abre a la vez que se tira; al soltar, sola.
      duration: pulling && widget.pull > 0
          ? const Duration(milliseconds: 1)
          : motion(context),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      child: body,
    );
  }
}

/// Sol o luna de 9×9. [fill] va de 0 a 1; con [frame], da vueltas.
class SkyDial extends CustomPainter {
  SkyDial({
    required this.fill,
    required this.frame,
    required this.night,
    required this.color,
    required this.dim,
  });

  final double fill;
  final int? frame;
  final bool night;
  final Color color, dim;

  /// Los rayos, en el sentido del reloj desde arriba.
  static const _rays = [
    (4, 0),
    (7, 1),
    (8, 4),
    (7, 7),
    (4, 8),
    (1, 7),
    (0, 4),
    (1, 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 9, paint = Paint()..isAntiAlias = false;
    void dot(int x, int y, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x * s, y * s, s, s), paint..color = c);
    if (!night) {
      for (var i = 0; i < 8; i++) {
        final on = frame == null
            ? i < (fill * 8).round()
            : (frame! - i) % 8 > 2;
        dot(_rays[i].$1, _rays[i].$2, on ? color : dim);
      }
    }
    // Hasta la luna llena al tirar; actualizando, pasan todas las fases.
    final phase = frame == null ? fill / 2 : (.5 + frame! / 12) % 1;
    final radius = night ? 4.2 : 2.6;
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 9; x++) {
        final dx = x - 4, dy = y - 4;
        if (dx * dx + dy * dy > radius * radius) continue;
        final edge =
            math.sqrt(radius * radius - dy * dy) *
            math.cos(phase * 2 * math.pi);
        final lit = !night || (phase <= .5 ? dx >= edge : dx <= -edge);
        dot(x, y, lit ? color : dim);
      }
    }
  }

  @override
  bool shouldRepaint(SkyDial old) =>
      old.fill != fill ||
      old.frame != frame ||
      old.night != night ||
      old.color != color ||
      old.dim != dim;
}
