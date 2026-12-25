import 'dart:ui';

import 'detail.dart';

/// Pinta los detalles sobre una escena ampliada a [cell] píxeles por celda. Cada píxel mide
/// [unit]: 1 en una imagen y, en la pantalla, lo que ocupe en dp.
void drawDetails(
  Canvas canvas,
  List<Detail> details,
  List<int> argb,
  int cell, {
  double unit = 1,
}) {
  final dot = detailDot(cell), paint = Paint()..isAntiAlias = false;
  for (final d in details) {
    canvas.drawRect(
      Rect.fromLTWH(
        ((d.x * cell).round() + d.dx * dot) * unit,
        ((d.y * cell).round() + d.dy * dot) * unit,
        dot * unit,
        dot * unit,
      ),
      paint..color = Color(argb[d.ink]),
    );
  }
}
