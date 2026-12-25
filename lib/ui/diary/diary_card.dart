import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/strings.dart';
import '../../domain/diary.dart';
import '../../scene/bitmaps.dart';
import '../share/share_card.dart';
import '../widgets/scene_theme.dart';
import 'diary_tile.dart';

/// Casilla del primer día del mes, con el lunes en la 0.
int firstCell(DateTime month) =>
    DateTime.utc(month.year, month.month).weekday - 1;

int daysIn(DateTime month) => DateTime.utc(month.year, month.month + 1, 0).day;

/// Un día sin marcar desde que hay diario. Los de antes y los que faltan por llegar no
/// son olvidos: se dibujan más tenues.
bool isSkipped(DateTime date, DateTime? since, DateTime today) =>
    since != null && date.isAfter(since) && date.isBefore(today);

/// El color de un día en la vista de año.
Color emptyOr(
  Map<DateTime, DiaryDay> byDate,
  DateTime date,
  DateTime today,
  Tones t,
) => switch (byDate[date]) {
  final day? => Color(day.mood.color),
  null when date == today => t.text,
  null when isSkipped(date, byDate.keys.firstOrNull, today) => t.dim,
  null => Color.lerp(t.dim, t.back, .65)!,
};

/// Dibujo de 9×9 del tiempo de un día; sin él, la cara.
List<String> iconOf(DiaryDay d) => switch (d.weather) {
  null => moodBitmaps[d.mood]!,
  final w => w.isMoon ? moonBitmap : skyBitmaps[w.sky]!,
};

/// El mes o el año en una imagen, para compartir. Ni el lugar ni lo escrito.
Future<Uint8List> renderDiaryCard(
  DateTime month,
  List<DiaryDay> days,
  Tones colors, {
  required bool year,
  required DateTime today,
}) async {
  const left = 60.0, right = shareWidth - left, top = 216.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(colors.back, BlendMode.src);
  void text(String s, double size, double x, double baseline, [Color? color]) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: pixelText(
          size,
          color ?? colors.text,
        ).copyWith(fontFamily: 'CalaPixel'),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    p.paint(
      canvas,
      Offset(
        // Con una posición negativa, pegado a la derecha.
        x < 0 ? right - p.width : x,
        baseline - p.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
    p.dispose();
  }

  final byDate = {for (final d in days) d.date: d};
  if (year) {
    text('${month.year}', 77, left, 150);
    const names = 100.0, step = (right - left - names) / 31, high = 72.0;
    for (var m = 1; m <= 12; m++) {
      final first = DateTime.utc(month.year, m), y = top + (m - 1) * high;
      text(tr.shortMonth(first), 38, left, y + 46, colors.soft);
      for (var d = 1; d <= daysIn(first); d++) {
        canvas.drawRect(
          Rect.fromLTWH(left + names + (d - 1) * step, y, step - 3, high - 8),
          Paint()
            ..color = emptyOr(
              byDate,
              DateTime.utc(month.year, m, d),
              today,
              colors,
            ),
        );
      }
    }
  } else {
    text(tr.month(month), 77, left, 150);
    const gap = 8.0, step = (right - left + gap) / 7, cell = step - gap;
    final first = firstCell(month);
    for (var n = 1; n <= daysIn(month); n++) {
      final at = first + n - 1;
      final x = left + at % 7 * step, y = top + at ~/ 7 * step;
      final day = byDate[DateTime.utc(month.year, month.month, n)];
      final box = Rect.fromLTWH(x, y, cell, cell);
      final date = DateTime.utc(month.year, month.month, n);
      if (day == null) {
        paintTile(canvas, box, emptyOr(byDate, date, today, colors), 8);
        text(
          '$n',
          34,
          x + 20,
          y + 42,
          date == today ? colors.back : colors.soft,
        );
        continue;
      }
      paintMood(canvas, box, day.mood, colors.back, 8);
      paintIcon(
        canvas,
        iconOf(day),
        // El número, arriba a la izquierda, como en la aplicación.
        Rect.fromLTWH(x + cell - 88, y + cell - 88, 72, 72),
        day.mood,
      );
      text('$n', 34, x + 20, y + 42, Color(day.mood.ink));
    }
  }
  // Qué quiere decir cada color. Con seis semanas, el mes llega hasta 1056.
  const slot = (right - left) / 5;
  for (final (i, m) in Mood.values.indexed) {
    final x = left + i * slot;
    final box = Rect.fromLTWH(x, 1101, 48, 48);
    paintMood(canvas, box, m, colors.back, 4);
    paintIcon(
      canvas,
      moodBitmaps[m]!,
      Rect.fromCenter(center: box.center, width: 36, height: 36),
      m,
    );
    text(tr.mood(m), 36, x + 58, 1138);
  }
  text('Cala', 66, -1, 1236);
  text(tr.tagline, 44, left, 1236);
  text(tr.credit('Open-Meteo.com'), 33, left, 1300);

  final picture = recorder.endRecording();
  final image = await picture.toImage(shareWidth, shareHeight);
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return Uint8List.sublistView(data!);
  } finally {
    image.dispose();
  }
}
