import 'package:flutter/widgets.dart';

import '../../domain/diary.dart';
import '../../scene/bitmaps.dart';

/// Cuánto se mete cada fila en las esquinas, en puntos. El mismo que en
/// `JournalWidget.kt`.
const _corner = [3, 1, 1];

/// Un cuadro de esquinas redondas, a escalones.
void paintTile(Canvas canvas, Rect box, Color color, double dot) {
  final paint = Paint()
    ..color = color
    ..isAntiAlias = false;
  // Uno dentro de otro, y no fila a fila: así no quedan costuras.
  for (final (j, inset) in [..._corner, 0].indexed) {
    canvas.drawRect(
      Rect.fromLTRB(
        box.left + inset * dot,
        box.top + j * dot,
        box.right - inset * dot,
        box.bottom - j * dot,
      ),
      paint,
    );
  }
}

/// El color de un estado, con la luz de arriba a la izquierda y la sombra en trama.
void paintMood(Canvas canvas, Rect box, Mood mood, Color back, double dot) {
  final color = Color(mood.color);
  paintTile(canvas, box, color, dot);
  final shade = Paint()
    ..color = Color.lerp(color, back, .38)!
    ..isAntiAlias = false;
  final w = (box.width / dot).floor(), h = (box.height / dot).floor();
  for (var j = 0; j < h; j++) {
    final inset = j >= h - _corner.length ? _corner[h - 1 - j] : 0;
    for (var i = 0; i < w - inset; i++) {
      if ((i + j).isOdd || i / w + j / h < 1.4) continue;
      canvas.drawRect(
        Rect.fromLTWH(box.left + i * dot, box.top + j * dot, dot, dot),
        shade,
      );
    }
  }
}

/// Un dibujo de 9×9. El del tiempo, con la parte de abajo en trama de medio punto; la
/// cara del gato va lisa, que con trama se ensucia.
void paintIcon(Canvas canvas, List<String> map, Rect box, Mood mood) {
  final flat = identical(map, moodBitmaps[mood]);
  final dot = box.width / 9, half = dot / 2;
  final ink = Paint()
    ..color = Color(mood.ink)
    ..isAntiAlias = false;
  final shade = Paint()
    ..color = Color.lerp(Color(mood.ink), Color(mood.color), .42)!
    ..isAntiAlias = false;
  for (var j = 0; j < 9; j++) {
    for (var i = 0; i < 9; i++) {
      if (map[j][i] != '#') continue;
      final x = box.left + i * dot, y = box.top + j * dot;
      canvas.drawRect(Rect.fromLTWH(x, y, dot, dot), ink);
      if (flat || i + j * 1.5 < 11) continue;
      canvas
        ..drawRect(Rect.fromLTWH(x, y, half, half), shade)
        ..drawRect(Rect.fromLTWH(x + half, y + half, half, half), shade);
    }
  }
}

/// Una casilla entera: con [mood], su color y su dibujo; sin él, el hueco.
class DiaryTile extends CustomPainter {
  const DiaryTile({
    required this.back,
    this.mood,
    this.icon,
    this.iconSide = 27,
    this.centered = true,
    this.fill,
    this.border,
  });

  static const dot = 3.0;

  /// Grueso de los bordes: más fino que los puntos.
  static const line = 1.5;

  final Color back;
  final Mood? mood;
  final List<String>? icon;
  final double iconSide;
  final bool centered;

  /// De los huecos.
  final Color? fill;
  final Color? border;

  @override
  void paint(Canvas canvas, Size size) {
    var box = Offset.zero & size;
    if (border case final c?) {
      paintTile(canvas, box, c, dot);
      box = box.deflate(line);
      // Lo elegido lleva además una línea de separación.
      paintTile(canvas, box, mood == null ? fill ?? back : back, dot);
      if (mood != null) box = box.deflate(line);
    } else if (mood == null) {
      paintTile(canvas, box, fill ?? back, dot);
    }
    final m = mood;
    if (m == null) return;
    paintMood(canvas, box, m, back, dot);
    if (icon case final map?) {
      final at = centered
          ? (Offset.zero & size).center - Offset(iconSide / 2, iconSide / 2)
          : Offset(size.width - iconSide - 6, size.height - iconSide - 6);
      paintIcon(canvas, map, at & Size.square(iconSide), m);
    }
  }

  @override
  bool shouldRepaint(DiaryTile old) =>
      old.mood != mood ||
      old.icon != icon ||
      old.back != back ||
      old.fill != fill ||
      old.border != border;
}
