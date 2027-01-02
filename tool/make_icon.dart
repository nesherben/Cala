// Dibuja el icono, sus capas y la vista previa del widget.
// Uso: dart run tool/make_icon.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cala/data/indexed_png.dart';
import 'package:cala/domain/diary.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/weather_icon.dart';
import 'package:cala/scene/bitmaps.dart';
import 'package:cala/scene/dither.dart';
import 'package:cala/scene/palettes.dart';
import 'package:cala/scene/pet_strip.dart';
import 'package:cala/scene/scene_colors.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/tone_buffer.dart';

/// Lienzo del icono adaptable: 54 píxeles para 108 dp. Se ven los 36 centrales.
const n = 54, horizon = 33;
const res = 'android/app/src/main/res';

/// Con la cola levantada a la izquierda, lejos del faro.
const cat = [
  '.....#...#......',
  '.....##.##......',
  '.....#####......',
  '##...#####......',
  '###..#####......',
  '.##...###.......',
  '.##..#####......',
  '.##..######.....',
  '.##..#######....',
  '.##.########....',
  '.############...',
  '..###########...',
  '..############..',
];

/// Las formas de todas las capas parten de aquí. El faro cabe entero en la
/// máscara circular, de radio 18.
const catX = 16, catY = 26, towerX = 37, towerY = 20;

/// Lupa de los accesos rápidos; los demás llevan el dibujo que tienen en la aplicación.
const _search = [
  '..####...',
  '.#....#..',
  '#......#.',
  '#......#.',
  '#......#.',
  '.#....#..',
  '..####.#.',
  '........#',
  '.........',
];

/// Lo que sale al mantener pulsado el icono: el dibujo claro sobre el color del arranque.
void _shortcuts() {
  const open = '<?xml version="1.0" encoding="utf-8"?>\n';
  const space = 'xmlns:android="http://schemas.android.com/apk/res/android"';
  Directory('$res/drawable-anydpi-v26').createSync(recursive: true);
  final ink = (ScenePalette.dusk.argb(4) & 0xFFFFFF)
      .toRadixString(16)
      .padLeft(6, '0');
  for (final (name, rows) in [
    ('search', _search),
    ('diary', diaryBitmap),
    ('widgets', widgetsBitmap),
    ('wallpaper', phoneBitmap),
  ]) {
    // Cada punto, 4 dp: el dibujo queda en los 36 dp del centro.
    final path = StringBuffer();
    for (final (y, row) in rows.indexed) {
      for (final run in RegExp('#+').allMatches(row)) {
        final w = (run.end - run.start) * 4;
        path.write('M${36 + run.start * 4},${36 + y * 4}h${w}v4h-${w}z');
      }
    }
    File('$res/drawable/shortcut_${name}_front.xml').writeAsStringSync('''
$open<vector $space
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#$ink"
        android:pathData="$path" />
</vector>
''');
    File('$res/drawable-anydpi-v26/shortcut_$name.xml').writeAsStringSync('''
$open<adaptive-icon $space>
    <background android:drawable="@color/launch" />
    <foreground android:drawable="@drawable/shortcut_${name}_front" />
</adaptive-icon>
''');
    // Android 7.1 no sabe recortarlos: ya redondo.
    File('$res/drawable/shortcut_$name.xml').writeAsStringSync('''
$open<layer-list $space>
    <item>
        <shape android:shape="oval">
            <size android:width="72dp" android:height="72dp" />
            <solid android:color="@color/launch" />
        </shape>
    </item>
    <item android:drawable="@drawable/shortcut_${name}_front" />
</layer-list>
''');
  }
}

void main() {
  _shortcuts();
  final back = ToneBuffer(n, n),
      front = ToneBuffer(n, n),
      all = ToneBuffer(n, n);
  front.tones.fillRange(0, n * n, -1);
  _paintBack(back);
  _paintFront(front);
  for (var i = 0; i < n * n; i++) {
    all.tones[i] = front.tones[i] < 0 ? back.tones[i] : front.tones[i];
  }
  // Una sola tinta para los iconos con tema de Android 13: ahí no hay colores.
  _save('$res/drawable-nodpi/ic_mono.png', _mono(), 8);
  Directory('docs/tienda').createSync(recursive: true);
  Directory('$res/mipmap-anydpi-v26').createSync(recursive: true);
  for (final icon in WeatherIcon.values) {
    final palette = _palette(icon), name = icon.resource;
    _save('$res/drawable-nodpi/${name}_back.png', _colors(back, palette), 8);
    _save('$res/drawable-nodpi/${name}_front.png', _colors(front, palette), 8);
    // Sin suavizar: al encogerlas, Android mezclaba los bordes de los píxeles.
    File('$res/mipmap-anydpi-v26/$name.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background>
        <bitmap android:src="@drawable/${name}_back" android:filter="false" />
    </background>
    <foreground>
        <bitmap android:src="@drawable/${name}_front" android:filter="false" />
    </foreground>
    <monochrome>
        <bitmap android:src="@drawable/ic_mono" android:filter="false" />
    </monochrome>
</adaptive-icon>
''');
    // Cada tamaño, con un recorte que lo divide exacto: así todos los píxeles miden igual.
    final whole = _colors(all, palette);
    void centered(String path, int side, int size) =>
        _saveSized(path, _crop(whole, (n - side) ~/ 2, side), side, size);
    for (final (folder, side, size) in const [
      ('mdpi', 48, 48),
      ('hdpi', 36, 72),
      ('xhdpi', 32, 96),
      ('xxhdpi', 36, 144),
      ('xxxhdpi', 32, 192),
    ]) {
      centered('$res/mipmap-$folder/$name.png', side, size);
    }
    if (icon == WeatherIcon.dusk) {
      centered('docs/tienda/icono_512.png', 32, 512);
    }
  }

  // Gráfico de funciones de la tienda: 1024×500, cada píxel de la escena son 2.
  final wide = SceneEngine(512, 250);
  final dusk = SceneState()
    ..advance(
      const SceneParams(
        hour: 18,
        sky: SkyKind.partly,
        cloud: 55,
        windKmh: 12,
        sunrise: 7.6,
        sunset: 18.6,
      ),
      snap: true,
    );
  wide.render(dusk, 4);
  _writePng(
    'docs/tienda/grafico_1024x500.png',
    wide.pixels,
    512,
    1024,
    500,
    opaque: true,
  );

  final engine = SceneEngine(200, 120);
  final state = SceneState()
    ..advance(
      const SceneParams(
        hour: 18,
        sky: SkyKind.partly,
        cloud: 45,
        windKmh: 12,
        sunrise: 7.6,
        sunset: 18.4,
      ),
      snap: true,
    );
  final palette = engine.render(
    state,
    4,
    temperature: const (
      value: 18,
      top: 19,
      left: 10,
      size: 35,
      from: null,
      progress: 1.0,
      unit: 'C',
    ),
  );
  // El gato con mimos, al atardecer: la cuarta imagen de su fila.
  const zoom = 3;
  final across = petSheet.$1;
  final strip = petStrip(state);
  final pet = Uint32List(petWidth * petWidth * zoom * zoom);
  for (var i = 0; i < pet.length; i++) {
    final x = i % (petWidth * zoom) ~/ zoom, y = i ~/ (petWidth * zoom) ~/ zoom;
    pet[i] =
        strip[(petHeight * PetMood.love.index + y + 16) * across +
            3 * petWidth +
            x];
  }
  File('$res/drawable-nodpi/pet_preview.png').writeAsBytesSync(
    encodeIndexedPng(
      pet,
      petWidth * zoom,
      petWidth * zoom,
      SceneColors(palette),
    ),
  );
  _journalPreview(state, palette);
  File('$res/drawable-nodpi/widget_preview.png').writeAsBytesSync(
    encodeIndexedPng(engine.pixels, 200, 120, SceneColors(palette)),
  );
}

Uint8List _rgbPng(int side, int Function(int x, int y) color) {
  final raw = BytesBuilder();
  for (var y = 0; y < side; y++) {
    raw.addByte(0);
    for (var x = 0; x < side; x++) {
      final c = color(x, y);
      raw.add([c >> 16 & 255, c >> 8 & 255, c & 255]);
    }
  }
  final header = ByteData(13)
    ..setUint32(0, side)
    ..setUint32(4, side)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  return (BytesBuilder()
        ..add(const [137, 80, 78, 71, 13, 10, 26, 10])
        ..add(pngChunk('IHDR', header.buffer.asUint8List()))
        ..add(pngChunk('IDAT', zlib.encode(raw.takeBytes())))
        ..add(pngChunk('IEND', const [])))
      .takeBytes();
}

/// Cifras de 3×5 para la muestra del diario.
const _tiny = [
  '###,#.#,#.#,#.#,###',
  '.#.,##.,.#.,.#.,###',
  '###,..#,###,#..,###',
  '###,..#,###,..#,###',
  '#.#,#.#,###,..#,..#',
  '###,#..,###,..#,###',
  '###,#..,###,#.#,###',
  '###,..#,..#,..#,..#',
  '###,#.#,###,#.#,###',
  '###,#.#,###,..#,###',
];

/// Un mes inventado, como lo dibuja `JournalWidget.kt`.
/// Lleva más de cinco colores: no vale [encodeIndexedPng].
void _journalPreview(SceneState state, ScenePalette palette) {
  const side = 120, zoom = 4;
  final pixels = Uint32List(side * side);
  void box(int x, int y, int w, int h, int color) {
    for (var j = y; j < y + h; j++) {
      pixels.fillRange(j * side + x, j * side + x + w, color);
    }
  }

  void map(List<String> rows, int x, int y, int argb) {
    for (final (j, row) in rows.indexed) {
      for (var i = 0; i < 9; i++) {
        if (row[i] == '#') box(x + i, y + j, 1, 1, argb);
      }
    }
  }

  /// Con las esquinas a escalones, como en `diary_tile.dart`.
  void tile(int x, int y, int size, int color) {
    box(x, y + 1, size, size - 2, color);
    box(x + 1, y, size - 2, size, color);
  }

  final argb = SceneColors(palette).argb;
  box(0, 0, side, side, argb[0]);
  // La cala de arriba, como en las pantallas de la aplicación.
  final cove = SceneEngine(side, 32)..render(state, 4);
  for (var i = 0; i < side * 32; i++) {
    final c = cove.pixels[i];
    pixels[i] = (c & 255) << 16 | (c >> 8 & 255) << 8 | (c >> 16 & 255);
  }
  const today = 24;
  final skies = [...skyBitmaps.values];
  Mood mood(int d) =>
      Mood.values[const [1, 0, 2, 1, 3, 0, 1, 4][(d * d + d ~/ 3) % 8]];
  for (var d = 1; d <= 31; d++) {
    final x = 15 + d % 7 * 13, y = 35 + d ~/ 7 * 13;
    if (d < today && d % 11 != 4) {
      tile(x, y, 11, mood(d).color);
    } else {
      tile(x, y, 11, d == today ? argb[4] : argb[1]);
      if (d >= today) tile(x + 1, y + 1, 9, argb[0]);
    }
  }
  for (final (i, m) in Mood.values.indexed) {
    tile(12 + i * 20, 102, 15, m.color);
    map(moodBitmaps[m]!, 15 + i * 20, 105, m.ink);
  }
  // Los números y el tiempo de cada día, más finos que lo demás.
  final fine = Uint32List(side * zoom * side * zoom);
  for (var i = 0; i < fine.length; i++) {
    fine[i] =
        pixels[i ~/ (side * zoom) ~/ zoom * side + i % (side * zoom) ~/ zoom];
  }
  void draw(List<String> rows, int x, int y, int dot, int color) {
    for (final (j, row) in rows.indexed) {
      for (var i = 0; i < row.length * dot; i++) {
        if (row[i ~/ dot] != '#') continue;
        for (var q = 0; q < dot; q++) {
          fine[(y + j * dot + q) * side * zoom + x + i] = color;
        }
      }
    }
  }

  for (var d = 1; d <= 31; d++) {
    final x = (15 + d % 7 * 13) * zoom, y = (35 + d ~/ 7 * 13) * zoom;
    final marked = d < today && d % 11 != 4;
    final ink = marked
        ? mood(d).ink
        : d == today
        ? argb[4]
        : argb[2];
    for (final (i, c) in '$d'.codeUnits.indexed) {
      draw(_tiny[c - 48].split(','), x + 7 + i * 8, y + 7, 2, ink);
    }
    if (marked) {
      draw(skies[(d * 5 + d ~/ 4) % skies.length], x + 20, y + 20, 2, ink);
    }
  }
  File(
    '$res/drawable-nodpi/journal_preview.png',
  ).writeAsBytesSync(_rgbPng(side * zoom, (x, y) => fine[y * side * zoom + x]));
}

/// Los colores de la escena a esa hora y con ese cielo. En un icono el disco ocupa
/// mucho: con mal tiempo se apaga, y de noche se oscurece el cielo que lo rodea.
ScenePalette _palette(WeatherIcon icon) {
  final night = ScenePalette.night;
  return switch (icon) {
    WeatherIcon.dawn => ScenePalette.dawn,
    WeatherIcon.day => _tune(ScenePalette.day, light: 0xffe68c),
    WeatherIcon.dusk => ScenePalette.dusk,
    WeatherIcon.night => _tune(night, dim: .4),
    WeatherIcon.cloudy => _tune(ScenePalette.cloudy, light: 0xdfe3e0),
    WeatherIcon.cloudyNight => _tune(
      ScenePalette.cloudy.mix(night, .45),
      dim: .45,
      light: 0xb9bfc9,
    ),
    WeatherIcon.fog => _tune(ScenePalette.fog, light: 0xe6e6e0),
    WeatherIcon.fogNight => _tune(
      ScenePalette.fog.mix(night, .3),
      dim: .3,
      light: 0xc3c5c9,
    ),
    WeatherIcon.rain => _tune(ScenePalette.rain, light: 0xc3d4dc),
    WeatherIcon.rainNight => _tune(
      ScenePalette.rain.mix(night, .4),
      dim: .45,
      light: 0x9fb3c6,
    ),
    WeatherIcon.snow => ScenePalette.snow,
    WeatherIcon.snowNight => _tune(
      ScenePalette.snow.mix(night, .4),
      dim: .35,
      light: 0xeaf1fb,
    ),
    WeatherIcon.storm => _tune(ScenePalette.storm, light: 0xe3d9a8),
    WeatherIcon.stormNight => _tune(
      ScenePalette.storm,
      dim: .45,
      light: 0xb8b08e,
    ),
  };
}

/// [dim] acerca los tres colores centrales al más oscuro; [light] cambia el claro.
/// Al oscurecer, el de la roca se queda a medio camino del cielo: si no, de noche
/// el tejado del faro y la loma se perdían en él.
ScenePalette _tune(ScenePalette p, {double dim = 0, int? light}) {
  int tone(int Function(int) channel, int i) {
    double at(int i) => channel(i) + (channel(0) - channel(i)) * dim;
    return (i == 1 && dim > 0 ? (at(1) + at(2)) / 2 : at(i)).round();
  }

  return ScenePalette.hex([
    p.argb(0) & 0xFFFFFF,
    for (var i = 1; i < 4; i++)
      tone(p.red, i) << 16 | tone(p.green, i) << 8 | tone(p.blue, i),
    light ?? p.argb(4) & 0xFFFFFF,
  ]);
}

void _paintBack(ToneBuffer b) {
  const sx = 23.0, sy = 27.0, r = 9.0;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final d = math.sqrt(math.pow(x + .5 - sx, 2) + math.pow(y + .5 - sy, 2));
      if (y < horizon) {
        final glow = (1 - (d - r) / 20).clamp(0.0, 1.0) * .3;
        final sky = .2 + math.pow(y / horizon, 1.5) * .38 + glow;
        // Sin pasar de .75: por encima salían puntos del color del sol a su lado.
        b.put(x, y, d < r ? 1 : math.min(.75, sky));
      } else {
        // Mar, sin reflejo: detrás del gato solo asomaban puntos sueltos.
        final g = (y - horizon) / (n - horizon);
        b.put(x, y, .42 - g * .3 + (y.isEven ? .06 : 0));
      }
    }
  }
}

/// Donde empieza la roca en esa columna. El llano sobresale un punto a cada lado del
/// zócalo del faro: si no, por la esquina asoma el cielo y parece que flota.
int _cliff(int x) => 34 - math.min(4, (x - 31) * 2);

void _paintFront(ToneBuffer b) {
  // Acantilado y faro, a la derecha. Tonos múltiplos de 1/4: colores lisos, sin
  // trama, para que se distingan del cielo.
  for (var x = 31; x < n; x++) {
    for (var y = _cliff(x); y < 44; y++) {
      b.put(x, y, .25);
    }
  }
  const fx = towerX;
  // Acaba en franja clara y zócalo: una oscura se fundía con la roca y el faro
  // parecía flotar. Sin lado en sombra: se confundía con el cielo y lo descentraba.
  for (var j = 0; j < 9; j++) {
    final wide = j > 5 ? 1 : 0, dark = (j ~/ 3).isOdd;
    b.rect(fx - 2 - wide, towerY + j, 5 + wide * 2, 1, dark ? .25 : 1);
  }
  b.rect(fx - 3, towerY + 9, 7, 1, 0);
  b.rect(fx - 3, towerY - 1, 7, 1, 0);
  b.rect(fx - 1, towerY - 4, 3, 3, 1);
  b.rect(fx - 2, towerY - 5, 5, 1, 0);
  b.rect(fx - 1, towerY - 6, 3, 1, 0);
  // Loma oscura y gato a contraluz del sol.
  for (var x = 0; x < n; x++) {
    final top = 38 + (math.pow((x - 22) / 15, 2) * 1.6).round();
    for (var y = top; y < n; y++) {
      b.put(x, y, 0);
    }
  }
  b.bitmap(cat, catX, catY, 0);
}

/// Los tonos negativos son transparentes.
Uint32List _colors(ToneBuffer b, ScenePalette palette) {
  final out = Uint32List(n * n), clear = Float32List.fromList(b.tones);
  final solid = ToneBuffer(n, n);
  for (var i = 0; i < clear.length; i++) {
    solid.tones[i] = math.max(0, clear[i]);
  }
  dither(solid, palette, out);
  for (var i = 0; i < out.length; i++) {
    if (clear[i] < 0) out[i] = 0;
  }
  return out;
}

Uint32List _mono() {
  final b = ToneBuffer(n, n)..tones.fillRange(0, n * n, -1);
  b.bitmap(cat, catX, catY, 0);
  // El mismo faro que en color, de una pieza: la franja y la luz son huecos por dentro.
  b.rect(towerX - 1, towerY - 6, 3, 1, 0);
  b.rect(towerX - 2, towerY - 5, 5, 5, 0);
  b.rect(towerX - 3, towerY - 1, 7, 1, 0);
  b.rect(towerX - 2, towerY, 5, 6, 0);
  b.rect(towerX - 3, towerY + 6, 7, 4, 0);
  b.rect(towerX - 1, towerY - 4, 3, 3, -1);
  b.rect(towerX - 1, towerY + 3, 3, 3, -1);
  // La roca, hasta la loma.
  for (var x = 32; x < n; x++) {
    b.rect(x, _cliff(x), 1, n - _cliff(x), 0);
  }
  for (var x = 0; x < n; x++) {
    final top = 39 + (math.pow((x - 22) / 15, 2) * 1.6).round();
    for (var y = top; y < n; y++) {
      b.put(x, y, 0);
    }
  }
  return Uint32List.fromList([for (final t in b.tones) t < 0 ? 0 : 0xFFFFFFFF]);
}

Uint32List _crop(Uint32List p, int from, int size) => Uint32List.fromList([
  for (var y = 0; y < size; y++)
    for (var x = 0; x < size; x++) p[(y + from) * n + x + from],
]);

void _save(String path, Uint32List p, int scale) =>
    _saveSized(path, p, n, n * scale);

void _saveSized(String path, Uint32List p, int from, int to) =>
    _writePng(path, p, from, to, to);

/// Con [opaque] va sin canal alfa: Play no lo admite en el gráfico.
void _writePng(
  String path,
  Uint32List p,
  int from,
  int to,
  int height, {
  bool opaque = false,
}) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0);
    for (var x = 0; x < to; x++) {
      final c = p[y * from ~/ to * from + x * from ~/ to];
      raw.add([
        c & 255,
        c >> 8 & 255,
        c >> 16 & 255,
        if (!opaque) c >> 24 & 255,
      ]);
    }
  }
  final header = ByteData(13)
    ..setUint32(0, to)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, opaque ? 2 : 6);
  File(path).writeAsBytesSync([
    137, 80, 78, 71, 13, 10, 26, 10, //
    ...pngChunk('IHDR', header.buffer.asUint8List()),
    ...pngChunk('IDAT', zlib.encode(raw.takeBytes())),
    ...pngChunk('IEND', const []),
  ]);
}
