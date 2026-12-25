import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../domain/feast.dart';
import '../../domain/landscape.dart';
import '../../domain/forecast.dart';
import '../../scene/detail_canvas.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_engine.dart';
import '../../scene/snapshot.dart';
import '../home/home_state.dart';
import '../dates.dart';
import '../widgets/scene_theme.dart';

const shareWidth = 1080, shareHeight = 1350;

const _scale = 5, _sceneWidth = 216, _sceneHeight = 234, _margin = 60.0;

/// Dibuja la hora elegida como imagen PNG para compartir. Con [city] a `null`
/// no se dice el lugar.
///
/// Si es la hora actual, con [now] se pone al minuto.
///
/// La letra no sigue el tamaño del sistema: la imagen es para otra persona.
Future<Uint8List> renderShareCard(
  ForecastView view, {
  String? city,
  Units units = const Units(),
  DateTime? now,
  FeastDay? feast,
  Landscape land = Landscape.cove,
}) async {
  final engine = SceneEngine(_sceneWidth, _sceneHeight);
  final params = view.scene(units, feast: feast, land: land);
  final degrees = params.temperature;
  final palette = paintSnapshot(
    engine,
    params,
    temperature: degrees == null
        ? null
        : (
            value: degrees,
            top: 46,
            left: 12,
            size: 48,
            from: null,
            progress: 1,
            unit: units.temperature.letter,
          ),
  );
  final colors = Tones(SceneColors(palette));
  final scene = await engineImage(engine);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(colors.back, BlendMode.src)
    ..drawImageRect(
      scene,
      Rect.fromLTWH(0, 0, _sceneWidth.toDouble(), _sceneHeight.toDouble()),
      Rect.fromLTWH(
        0,
        0,
        (_sceneWidth * _scale).toDouble(),
        (_sceneHeight * _scale).toDouble(),
      ),
      Paint()..filterQuality = FilterQuality.none,
    );
  drawDetails(canvas, engine.details, SceneColors(palette).argb, _scale);

  // El suelo de la escena y la franja de abajo son del mismo color.
  void text(
    String s,
    double size,
    double baseline, {
    bool outlined = false,
    bool right = false,
  }) {
    const room = shareWidth - _margin * 2;
    TextPainter at(double size) => TextPainter(
      text: TextSpan(
        text: s,
        style: pixelText(size, colors.text).copyWith(
          fontFamily: 'CalaPixel',
          shadows: outlined ? pixelOutline(colors.back, scale: 4) : null,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: room);

    // Múltiplos de 11: el alto de la letra en puntos, para que salga nítida.
    var p = at(size);
    while (p.didExceedMaxLines && size > 44) {
      p.dispose();
      size -= 11;
      p = at(size);
    }
    p.paint(
      canvas,
      Offset(
        right ? shareWidth - _margin - p.width : _margin,
        baseline - p.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
    p.dispose();
  }

  if (city != null) {
    text(city, 88, 120, outlined: true);
    text(view.skyLabel, 55, 184, outlined: true);
  } else {
    text(view.skyLabel, 88, 184, outlined: true);
  }
  // Fecha completa y no «hoy»: la imagen se verá otro día.
  final time = now != null && view.isNow
      ? clock(view.city.local(now))
      : '${two(view.slot.hour)}:00';
  text('${tr.longDate(view.day.date)}, $time', 44, 1226);
  text('Cala', 66, 1226, right: true);
  final source = switch (view.forecast.source) {
    WeatherSource.openMeteo => 'Open-Meteo.com',
    WeatherSource.metNorway => 'MET Norway',
  };
  text(tr.credit(source), 33, 1294);

  final picture = recorder.endRecording();
  final image = await picture.toImage(shareWidth, shareHeight);
  picture.dispose();
  scene.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return Uint8List.sublistView(data!);
  } finally {
    image.dispose();
  }
}

/// Lo último que ha dibujado el motor.
Future<ui.Image> engineImage(SceneEngine engine) =>
    pixelImage(engine.pixels, engine.width, engine.height);

Future<ui.Image> pixelImage(Uint32List pixels, int width, int height) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    Uint8List.sublistView(pixels),
    width,
    height,
    ui.PixelFormat.rgba8888,
    done.complete,
  );
  return done.future;
}
