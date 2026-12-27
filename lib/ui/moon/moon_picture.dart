import 'package:flutter/widgets.dart';

import '../home/timeline_sky.dart';
import '../widgets/scene_theme.dart';

/// La luna en 9×9 puntos, con su fase. En el hemisferio sur, [phase] llega ya del revés.
class MoonPicture extends StatelessWidget {
  const MoonPicture(this.phase, {super.key, required this.dot});

  final double phase, dot;

  @override
  Widget build(BuildContext context) {
    final t = SceneTheme.of(context);
    return CustomPaint(
      size: Size.square(9 * dot),
      painter: _MoonPainter(phase, dot, t.text, t.mid),
    );
  }
}

class _MoonPainter extends CustomPainter {
  const _MoonPainter(this.phase, this.dot, this.light, this.shade);

  final double phase, dot;
  final Color light, shade;

  @override
  void paint(Canvas canvas, Size size) =>
      paintMoon(canvas, Offset.zero, dot, phase, light: light, shade: shade);

  @override
  bool shouldRepaint(_MoonPainter old) =>
      old.phase != phase ||
      old.dot != dot ||
      old.light != light ||
      old.shade != shade;
}
