import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../data/wallpaper.dart';
import '../../scene/detail.dart';
import '../../scene/detail_canvas.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_engine.dart';
import '../../scene/scene_params.dart';
import '../../scene/snapshot.dart';
import '../share/share_card.dart';
import 'paint_worker.dart';

/// Lo dibujado en otro isolate, en puntos y sin ampliar. Sin textos: encima van la hora del
/// móvil y los iconos.
Future<ui.Image> paintedImage(Painted p) async {
  final (:pixels, :width, :height, :details, :argb) = p;
  final scene = await pixelImage(pixels, width, height);
  if (details.isEmpty) return scene;
  // Al doble, para que quepan los detalles.
  const cell = 2;
  final recorder = ui.PictureRecorder();
  _enlarge(ui.Canvas(recorder), scene, details, argb, cell);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(scene.width * cell, scene.height * cell);
  } finally {
    picture.dispose();
    scene.dispose();
  }
}

typedef _Wallpaper = ({
  ui.Image scene,
  List<Detail> details,
  SceneColors colors,
});

Future<_Wallpaper> _paint(SceneParams params, WallpaperInfo info) async {
  int cells(int pixels) => (pixels + info.cell - 1) ~/ info.cell;
  final height = cells(info.height);
  final engine = SceneEngine(cells(info.width), wallpaperRows(height));
  final colors = SceneColors(paintSnapshot(engine, params));
  final scene = await pixelImage(
    wallpaperPixels(engine, height, colors),
    engine.width,
    height,
  );
  return (scene: scene, details: engine.details, colors: colors);
}

void _enlarge(
  ui.Canvas canvas,
  ui.Image scene,
  List<Detail> details,
  List<int> argb,
  int cell,
) {
  final w = scene.width.toDouble(), h = scene.height.toDouble();
  canvas.drawImageRect(
    scene,
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Rect.fromLTWH(0, 0, w * cell, h * cell),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
  drawDetails(canvas, details, argb, cell);
}

/// La escena del fondo, en PNG y ampliada a los píxeles exactos del móvil.
Future<Uint8List> renderWallpaper(
  SceneParams params,
  WallpaperInfo info,
) async {
  final (:scene, :details, :colors) = await _paint(params, info);
  final recorder = ui.PictureRecorder();
  _enlarge(ui.Canvas(recorder), scene, details, colors.argb, info.cell);
  final picture = recorder.endRecording();
  final image = await picture.toImage(info.width, info.height);
  picture.dispose();
  scene.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return Uint8List.sublistView(data!);
  } finally {
    image.dispose();
  }
}
