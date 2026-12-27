import 'dart:typed_data';

import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/landscape.dart';
import '../domain/scene_mapping.dart';
import '../scene/cat_play.dart';
import '../scene/palettes.dart';
import '../scene/scene_colors.dart';
import '../scene/scene_engine.dart';
import '../scene/scene_params.dart';
import '../scene/snapshot.dart';
import 'indexed_png.dart';

/// El dibujo de un aviso: la escena de lo que viene y sus colores: el que la acompaña, el de la
/// letra y el del fondo de la letra.
typedef NoticePicture = ({
  Uint8List scene,
  Uint8List small,
  int color,
  int ink,
  int back,
});

/// Puntos de la escena: el doble de ancha que alta, como la imagen de una notificación.
const _wide = 220, _high = 110;

/// Y del trozo que se ve con la notificación plegada.
const _smallWide = 48, _smallHigh = 29;

/// La escena de la ciudad a la hora [at]; `null` si la previsión no llega hasta ahí.
NoticePicture? noticePicture(
  Forecast f,
  DateTime at, {
  bool festive = true,
  LandscapeChoice landscape = LandscapeChoice.auto,
}) {
  final city = CityTime(f.place.timezone), date = city.dateOf(at);
  final day = f.days.where((d) => d.date.isAtSameMomentAs(date)).firstOrNull;
  if (day == null) return null;
  final slot = city
      .slots(date, f.hours)
      .where((s) => s.point != null && !s.timeUtc.isAfter(at))
      .lastOrNull;
  if (slot == null) return null;
  final state = SceneState()
    ..advance(
      sceneFor(
        city,
        f.place,
        day,
        slot,
        feast: festive ? feastAt(city, f.place, day) : null,
        land: landscapeOf(f, landscape, date),
      ),
      snap: true,
    );
  final colors = SceneColors(ScenePalette.forState(state));
  Uint8List scene(int wide, int high) {
    final engine = SceneEngine(wide, high)
      ..render(state, snapshotMoment(state), play: CatPlay());
    return encodeIndexedPng(engine.pixels, wide, high, colors);
  }

  return (
    scene: scene(_wide, _high),
    small: scene(_smallWide, _smallHigh),
    color: colors.argb[2],
    ink: colors.argb[4],
    back: colors.argb[0],
  );
}
