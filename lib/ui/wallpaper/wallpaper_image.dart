import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../data/wallpaper.dart';
import '../../scene/scene_colors.dart';
import '../../scene/scene_engine.dart';
import '../../scene/scene_params.dart';
import '../../scene/snapshot.dart';
import '../share/share_card.dart';

/// La escena a la medida de la pantalla, en puntos y sin ampliar. Sin textos: encima van la
/// hora del móvil y los iconos.
Future<ui.Image> paintWallpaper(SceneParams params, WallpaperInfo info) {
  int cells(int pixels) => (pixels + info.cell - 1) ~/ info.cell;
  final height = cells(info.height);
  final engine = SceneEngine(cells(info.width), wallpaperRows(height));
  final colors = SceneColors(paintSnapshot(engine, params));
  return pixelImage(
    wallpaperPixels(engine, height, colors),
    engine.width,
    height,
  );
}

/// La misma, en PNG y ampliada a los píxeles exactos del móvil.
Future<Uint8List> renderWallpaper(
  SceneParams params,
  WallpaperInfo info,
) async {
  final scene = await paintWallpaper(params, info);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    scene,
    ui.Rect.fromLTWH(0, 0, scene.width.toDouble(), scene.height.toDouble()),
    ui.Rect.fromLTWH(
      0,
      0,
      (scene.width * info.cell).toDouble(),
      (scene.height * info.cell).toDouble(),
    ),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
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
