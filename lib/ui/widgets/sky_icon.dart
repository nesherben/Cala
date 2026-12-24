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
  Widget build(BuildContext context) =>
      PixelIcon(skyBitmaps[sky]!, color: color, size: size);
}

/// Un dibujo de 9×9 cualquiera, con contorno si va sobre la escena.
class PixelIcon extends StatelessWidget {
  const PixelIcon(
    this.map, {
    super.key,
    required this.color,
    this.outline,
    this.size = 27,
  });

  final List<String> map;
  final Color color;
  final Color? outline;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _Painter(map, color, outline),
  );
}

class _Painter extends CustomPainter {
  _Painter(this.map, this.color, this.outline);

  final List<String> map;
  final Color color;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    if (outline case final o?) _draw(canvas, size.width / 9, o, 1.5);
    _draw(canvas, size.width / 9, color, 0);
  }

  void _draw(Canvas canvas, double s, Color color, double grow) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 9; x++) {
        if (map[y][x] == '#') {
          canvas.drawRect(
            Rect.fromLTWH(x * s, y * s, s, s).inflate(grow),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.map != map || old.color != color || old.outline != outline;
}
