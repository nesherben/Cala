import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/strings.dart';
import '../../domain/diary.dart';
import '../../scene/scene_engine.dart';
import '../../scene/scene_params.dart';
import '../share/share_card.dart';
import '../widgets/scene_theme.dart';

/// Lado de cada miniatura en puntos: menos, y la cala ya no se entiende.
const diarySide = 48;

/// Una miniatura de la cala por día, en el mismo orden.
Future<List<ui.Image>> diaryImages(
  List<DiaryDay> days, {
  bool festive = true,
}) async {
  final engine = SceneEngine(diarySide, diarySide);
  final out = <ui.Image>[];
  for (final day in days) {
    engine.render(
      SceneState()..advance(day.scene(festive: festive), snap: true),
      4,
    );
    out.add(await engineImage(engine));
  }
  return out;
}

/// Casilla del primer día del mes, con el lunes en la 0.
int firstCell(DateTime month) =>
    DateTime.utc(month.year, month.month).weekday - 1;

int daysIn(DateTime month) => DateTime.utc(month.year, month.month + 1, 0).day;

/// El mes entero en una imagen, para compartir. No dice el lugar.
Future<Uint8List> renderMonthCard(
  DateTime month,
  List<DiaryDay> days,
  List<ui.Image> images,
  Tones colors,
) async {
  // Cada punto de la miniatura, a tres: 144 por casilla.
  const cell = diarySide * 3.0, gap = 4.0, step = cell + gap;
  const left = (shareWidth - step * 7 + gap) / 2, top = 216.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(colors.back, BlendMode.src);
  void text(
    String s,
    double size,
    double x,
    double baseline, {
    bool right = false,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: pixelText(size, colors.text).copyWith(fontFamily: 'CalaPixel'),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    p.paint(
      canvas,
      Offset(
        right ? x - p.width : x,
        baseline - p.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
    p.dispose();
  }

  text(tr.month(month), 77, left, 150);
  final first = firstCell(month);
  final empty = Paint()..color = colors.dim;
  for (var d = 1; d <= daysIn(month); d++) {
    final at = first + d - 1;
    final box = Rect.fromLTWH(
      left + at % 7 * step,
      top + at ~/ 7 * step,
      cell,
      cell,
    );
    final i = days.indexWhere((e) => e.date.day == d);
    if (i < 0) {
      canvas.drawRect(box, empty);
    } else {
      canvas.drawImageRect(
        images[i],
        Rect.fromLTWH(0, 0, diarySide.toDouble(), diarySide.toDouble()),
        box,
        Paint()..filterQuality = FilterQuality.none,
      );
    }
  }
  text('Cala', 66, shareWidth - left, 1226, right: true);
  text(tr.tagline, 44, left, 1226);
  text(tr.credit('Open-Meteo.com'), 33, left, 1294);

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
