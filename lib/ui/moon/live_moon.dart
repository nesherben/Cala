import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../home/timeline_sky.dart';
import '../widgets/scene_theme.dart';

/// La luna grande del calendario. La sombra se desliza hasta la fase del día elegido y,
/// en reposo, el halo respira y las estrellas parpadean. Sin animaciones, quieta.
class LiveMoon extends StatefulWidget {
  const LiveMoon(this.phase, {super.key});

  /// Lo que ocupa: la luna de 9 puntos y dos más de halo por cada lado.
  static const dot = 8.0, side = 13 * dot;

  final double phase;

  @override
  State<LiveMoon> createState() => _LiveMoonState();
}

class _LiveMoonState extends State<LiveMoon> with TickerProviderStateMixin {
  late final _rest = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late double _from = widget.phase - .2, _to = widget.phase;

  double get _phase =>
      _from + (_to - _from) * Curves.easeInOut.transform(_slide.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _rest.stop();
      _slide.value = 1;
    } else if (!_rest.isAnimating) {
      _rest.repeat();
      _slide.forward();
    }
  }

  @override
  void didUpdateWidget(LiveMoon old) {
    super.didUpdateWidget(old);
    if (old.phase == widget.phase) return;
    // Por el camino corto: de menguante a creciente se pasa por la nueva.
    final from = _phase;
    _from = from;
    _to = from + (widget.phase - from + .5) % 1 - .5;
    if (_rest.isAnimating) {
      _slide.forward(from: 0);
    } else {
      _slide.value = 1;
    }
  }

  @override
  void dispose() {
    _rest.dispose();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_rest, _slide]),
        builder: (_, _) => CustomPaint(
          size: const Size.square(LiveMoon.side),
          // A saltos de un octavo de segundo, como el resto del dibujo.
          painter: _LiveMoonPainter(
            _phase % 1,
            (_rest.value * 48).floor() / 48,
            t,
          ),
        ),
      ),
    );
  }
}

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// Las estrellas, en medios puntos, y en qué momento brilla cada una.
const _stars = [(1, 4, .0), (23, 2, .35), (24, 19, .6), (3, 23, .8)];

class _LiveMoonPainter extends CustomPainter {
  const _LiveMoonPainter(this.phase, this.beat, this.t);

  final double phase, beat;
  final Tones t;

  @override
  void paint(Canvas canvas, Size size) {
    const half = LiveMoon.dot / 2, cells = 26;
    final paint = Paint()..isAntiAlias = false;
    void cell(int x, int y, Color color) => canvas.drawRect(
      Rect.fromLTWH(x * half, y * half, half, half),
      paint..color = color,
    );
    // El halo, en trama y más fuerte cuanta más luna se ve.
    final lit = (1 - math.cos(phase * 2 * math.pi)) / 2;
    final glow = lit * (.5 + .14 * math.sin(beat * 2 * math.pi));
    for (var y = 0; y < cells; y++) {
      for (var x = 0; x < cells; x++) {
        final dx = x + .5 - cells / 2, dy = y + .5 - cells / 2;
        final far = (math.sqrt(dx * dx + dy * dy) - 9) / 4;
        if (far >= 1) continue;
        final tone = glow * (1 - math.max(0, far));
        if (tone > (_bayer[(y & 3) * 4 + (x & 3)] + .5) / 16) {
          cell(x, y, t.dim);
        }
      }
    }
    for (final (x, y, at) in _stars) {
      final shine = math.cos((beat - at) * 2 * math.pi);
      cell(x, y, shine > .55 ? t.text : (shine > -.4 ? t.soft : t.mid));
    }
    const edge = 2 * LiveMoon.dot;
    paintMoon(
      canvas,
      const Offset(edge, edge),
      LiveMoon.dot,
      phase,
      light: t.text,
      shade: t.mid,
    );
  }

  @override
  bool shouldRepaint(_LiveMoonPainter old) =>
      old.phase != phase || old.beat != beat || old.t != t;
}
