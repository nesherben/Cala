import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/landscape.dart';
import 'detail.dart';

/// Imagen pequeña de tonos entre 0 (oscuro) y 1 (claro), sin colores.
class ToneBuffer {
  ToneBuffer(
    this.width,
    this.height, {
    this.round = false,
    this.land = Landscape.cove,
  }) : tones = Float32List(width * height),
       horizon = (height * (round ? .67 : .6)).round();

  final int width, height;

  /// El paisaje que se dibuja en ella.
  final Landscape land;

  /// Formato redondo, para el reloj: el faro y el velero se meten hacia dentro
  /// y la hora va abajo, junto al gato.
  final bool round;

  /// Ancho en el que se reparte la tierra.
  double get span => round ? width * .82 : width.toDouble();

  /// Fila del horizonte.
  final int horizon;
  final Float32List tones;

  /// Lo que se dibuja más fino que las celdas, encima de los tonos.
  final List<Detail> details = [];

  /// Tamaño de lo dibujado: 1 en la pantalla de un móvil, menos en el widget.
  late final double unit = math.min(width / 240, height / 205).clamp(.38, 1.25);

  /// Por aquí pasa todo lo que se dibuja con formas.
  void set(int p, double tone) => tones[p] = tone;

  void put(num px, num py, double tone) {
    final x = px.floor(), y = py.floor();
    if (x >= 0 && x < width && y >= 0 && y < height) {
      set(y * width + x, tone);
    }
  }

  void add(num px, num py, double amount) {
    final x = px.floor(), y = py.floor();
    if (x >= 0 && x < width && y >= 0 && y < height) {
      final p = y * width + x;
      tones[p] = (tones[p] + amount).clamp(0.0, 1.0);
    }
  }

  /// De [x] a [x]+[w], sin perder las formas de menos de un píxel.
  void rect(num x, num y, num w, num h, double tone) {
    final x0 = x.round(), y0 = y.round();
    final x1 = math.max(x0 + 1, (x + w).round());
    final y1 = math.max(y0 + 1, (y + h).round());
    for (var j = math.max(0, y0); j < math.min(height, y1); j++) {
      for (var i = math.max(0, x0); i < math.min(width, x1); i++) {
        set(j * width + i, tone);
      }
    }
  }

  void disc(num cx, num cy, num rx, num ry, double tone) {
    for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
      for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
        final dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry;
        if (dx * dx + dy * dy <= 1) put(x, y, tone);
      }
    }
  }

  void line(num x0, num y0, num x1, num y1, double tone, {double thick = 1}) {
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs()).ceil();
    for (var i = 0; i <= n; i++) {
      final t = n == 0 ? 0 : i / n;
      final x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t;
      if (thick <= 1.2) {
        put(x, y, tone);
      } else {
        rect(x - thick / 2, y, thick, 1, tone);
      }
    }
  }

  /// Dibuja las `#` de un mapa de bits ampliado o reducido.
  void bitmap(List<String> rows, num x, num y, double tone, {double k = 1}) {
    final h = (rows.length * k).round(), w = (rows[0].length * k).round();
    for (var j = 0; j < h; j++) {
      final row = rows[math.min(rows.length - 1, (j / k).floor())];
      for (var i = 0; i < w; i++) {
        final c = row[math.min(row.length - 1, (i / k).floor())];
        if (c == '#' || c == '1') put(x + i, y + j, tone);
      }
    }
  }
}
