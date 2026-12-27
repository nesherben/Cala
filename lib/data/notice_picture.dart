import 'dart:typed_data';

import '../domain/city_time.dart';
import '../domain/forecast.dart';
import '../domain/landscape.dart';
import '../domain/scene_mapping.dart';
import '../scene/cat_play.dart';
import '../scene/palettes.dart';
import '../scene/pet_strip.dart';
import '../scene/scene_colors.dart';
import '../scene/scene_engine.dart';
import '../scene/scene_params.dart';
import '../scene/snapshot.dart';
import 'indexed_png.dart';

/// El dibujo de un aviso: la escena de lo que viene, Cala de cerca con ese tiempo y el color
/// que lo acompaña.
typedef NoticePicture = ({Uint8List scene, Uint8List cat, int color});

/// Puntos de la escena: el doble de ancha que alta, como la imagen de una notificación.
const _wide = 220, _high = 110;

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
  final engine = SceneEngine(_wide, _high)
    ..render(state, snapshotMoment(state), play: CatPlay());
  // Del primer dibujo de su widget, el cuadrado de abajo, que es donde está.
  final strip = petStrip(state, moods: const [PetMood.rest]);
  final cat = Uint32List(petWidth * petWidth);
  for (var y = 0; y < petWidth; y++) {
    final from = (y + petHeight - petWidth) * petSheet.$1;
    cat.setRange(y * petWidth, (y + 1) * petWidth, strip, from);
  }
  return (
    scene: encodeIndexedPng(engine.pixels, _wide, _high, colors),
    cat: encodeIndexedPng(cat, petWidth, petWidth, colors),
    color: colors.argb[2],
  );
}
