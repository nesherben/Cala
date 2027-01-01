import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../domain/feast.dart';
import '../domain/landscape.dart';
import '../domain/scene_mapping.dart';
import '../domain/sky_kind.dart';
import '../scene/palettes.dart';
import '../scene/scene_colors.dart';
import '../scene/scene_params.dart';

/// Cómo es el fondo que dibuja `CalaWallpaper.kt`: si se mueve y, si es uno a gusto de cada
/// cual, su escena; con [own] a `null`, la de la ciudad de la aplicación, con el paisaje de
/// [linked] si se ha elegido otro.
typedef WallpaperLook = ({
  bool moving,
  SceneParams? own,
  WallpaperDesign? linked,
});

/// Lo elegido, en un archivo que también lee el lado nativo.
class WallpaperLookStore {
  WallpaperLookStore(this._folder);

  static const none = (moving: false, own: null, linked: null);

  final Future<Directory> Function() _folder;

  Future<WallpaperLook> read() async {
    try {
      final file = File('${(await _folder()).path}/wallpaper.json');
      final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final own = j['own'] as Map<String, dynamic>?;
      return (
        moving: j['moving'] as bool,
        own: own == null ? null : sceneFromJson(own),
        linked: designFromJson(j['linked'] as Map<String, dynamic>?),
      );
    } catch (_) {
      // Sin elegir, dañado o de otra versión: el quieto de siempre.
      return none;
    }
  }

  /// [png] es la imagen de un fondo propio, para cuando no se pueda mover.
  Future<void> write(WallpaperLook look, [Uint8List? png]) async {
    final path = (await _folder()).path;
    Future<void> save(String name, List<int> bytes) async {
      final draft = File('$path/$name.tmp');
      await draft.writeAsBytes(bytes, flush: true);
      await draft.rename('$path/$name');
    }

    final own = look.own, linked = look.linked;
    if (png != null) await save('wallpaper_own.png', png);
    await save(
      'wallpaper.json',
      utf8.encode(
        jsonEncode({
          'moving': look.moving,
          if (linked != null) 'linked': designToJson(linked),
          if (own != null) ...{
            'own': sceneToJson(own),
            // Android tiñe con ellos el resto del sistema.
            'colors': SceneColors(
              ScenePalette.forState(SceneState()..advance(own, snap: true)),
            ).argb,
          },
        }),
      ),
    );
  }
}

Map<String, Object?> designToJson(WallpaperDesign d) => {
  'land': d.land?.name,
  'people': d.people,
  'season': d.season?.name,
  // Sin la clave, los adornos de cada día; con `null`, ninguno.
  if (d.decor case (final feast,)) 'decor': feast?.name,
};

WallpaperDesign? designFromJson(Map<String, dynamic>? j) => j == null
    ? null
    : (
        land: LandscapeChoice.values.asNameMap()[j['land']],
        people: j['people'] as int?,
        season: Season.values.asNameMap()[j['season']],
        decor: j.containsKey('decor')
            ? (Feast.values.asNameMap()[j['decor']],)
            : null,
      );

Map<String, Object?> sceneToJson(SceneParams p) => {
  'hour': p.hour,
  'sunrise': p.sunrise,
  'sunset': p.sunset,
  'sky': p.sky.name,
  'cloud': p.cloud,
  'wind': p.windKmh,
  'windFrom': p.windFrom,
  'gust': p.gustKmh,
  'moon': p.moonPhase,
  'celsius': p.celsius,
  'feels': p.feelsLike,
  'humidity': p.humidity,
  'rainChance': p.rainProbability,
  'rain': p.rainMm,
  'uv': p.uv,
  'aqi': p.aqi,
  'pollen': p.pollen,
  'wave': p.wave,
  'feast': p.feast?.name,
  'feastDay': p.feastDay,
  'land': {
    'kind': p.land.kind.name,
    'coast': p.land.coast,
    'size': p.land.size,
    'height': p.land.height,
    'style': p.land.style.name,
    'season': p.land.season.name,
    'shore': p.land.shore,
    'green': p.land.green,
    'town': p.land.town?.name,
  },
};

SceneParams sceneFromJson(Map<String, dynamic> j) {
  double? at(String key) => (j[key] as num?)?.toDouble();
  final land = j['land'] as Map<String, dynamic>, feast = j['feast'] as String?;
  return SceneParams(
    hour: at('hour')!,
    sunrise: at('sunrise')!,
    sunset: at('sunset')!,
    sky: SkyKind.values.byName(j['sky'] as String),
    cloud: at('cloud')!,
    windKmh: at('wind')!,
    windFrom: at('windFrom'),
    gustKmh: at('gust'),
    moonPhase: at('moon'),
    celsius: at('celsius'),
    feelsLike: at('feels'),
    humidity: at('humidity'),
    rainProbability: at('rainChance'),
    rainMm: at('rain'),
    uv: at('uv'),
    aqi: at('aqi'),
    pollen: j['pollen'] as int?,
    wave: at('wave'),
    feast: feast == null ? null : Feast.values.byName(feast),
    feastDay: j['feastDay'] as int,
    land: Landscape(
      LandKind.values.byName(land['kind'] as String),
      coast: land['coast'] as bool,
      size: land['size'] as int,
      height: land['height'] as int,
      style: LandStyle.values.byName(land['style'] as String),
      season: Season.values.byName(land['season'] as String),
      shore: land['shore'] as int,
      green: land['green'] as int,
      // Los guardados antes de la 1.23 no lo llevan.
      town: Town.values.asNameMap()[land['town']],
    ),
  );
}
