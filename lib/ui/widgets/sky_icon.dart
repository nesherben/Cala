import 'package:flutter/material.dart';

import '../../domain/sky_kind.dart';
import '../../scene/bitmaps.dart';

/// Icono de 9×9 píxeles.
class SkyIcon extends StatelessWidget {
  const SkyIcon(this.sky, {super.key, required this.color, this.size = 27});

  final SkyKind sky;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _Painter(skyBitmaps[sky]!, color),
  );
}

class _Painter extends CustomPainter {
  _Painter(this.map, this.color);

  final List<String> map;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    final s = size.width / 9;
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 9; x++) {
        if (map[y][x] == '#') {
          canvas.drawRect(Rect.fromLTWH(x * s, y * s, s, s), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.map != map || old.color != color;
}
