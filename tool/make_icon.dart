// Dibuja el icono, sus capas y la vista previa del widget.
// Uso: dart run tool/make_icon.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cala/data/indexed_png.dart';
import 'package:cala/domain/sky_kind.dart';
import 'package:cala/domain/weather_icon.dart';
import 'package:cala/scene/dither.dart';
import 'package:cala/scene/palettes.dart';
import 'package:cala/scene/scene_colors.dart';
import 'package:cala/scene/scene_engine.dart';
import 'package:cala/scene/scene_params.dart';
import 'package:cala/scene/tone_buffer.dart';

/// Lienzo del icono adaptable: 54 píxeles para 108 dp. Los lanzadores enseñan los
/// 36 centrales, casi siempre dentro de un círculo de radio 18.
const n = 54, horizon = 37;
const res = 'android/app/src/main/res';

/// Colores que no están en la paleta de la escena: así el sol no se confunde con
/// una nube. Se piden con tonos mayores que 1.
const sun = 2.0, sunEdge = 3.0, bolt = 4.0;
const accents = {2: 0xffd24a, 3: 0xf59a3a, 4: 0xffe45c};

const boat = [
  '....#...',
  '...##...',
  '..###.#.',
  '.####.##',
  '........',
  '########',
  '.######.',
];

void main() {
  Directory('docs/tienda').createSync(recursive: true);
  Directory('$res/mipmap-anydpi-v26').createSync(recursive: true);
  for (final icon in WeatherIcon.values) {
    final back = ToneBuffer(n, n), front = _empty();
    _paintBack(back, icon);
    _paintFront(front, icon);
    final all = ToneBuffer(n, n);
    for (var i = 0; i < n * n; i++) {
      all.tones[i] = front.tones[i] < 0 ? back.tones[i] : front.tones[i];
    }
    final palette = _palette(icon), name = icon.resource;
    _save('$res/drawable-nodpi/${name}_back.png', _colors(back, palette), 8);
    _save('$res/drawable-nodpi/${name}_front.png', _colors(front, palette), 8);
    // Una sola tinta para los iconos con tema de Android 13.
    _save('$res/drawable-nodpi/${name}_mono.png', _mono(icon), 8);
    File('$res/mipmap-anydpi-v26/$name.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/${name}_back" />
    <foreground android:drawable="@drawable/${name}_front" />
    <monochrome android:drawable="@drawable/${name}_mono" />
</adaptive-icon>
''');
    final center = _crop(_colors(all, palette), 9, 36);
    for (final (folder, size) in const [
      ('mdpi', 48),
      ('hdpi', 72),
      ('xhdpi', 96),
      ('xxhdpi', 144),
      ('xxxhdpi', 192),
    ]) {
      _saveSized('$res/mipmap-$folder/$name.png', center, 36, size);
    }
    if (icon == WeatherIcon.partly) {
      _saveSized('docs/tienda/icono_512.png', center, 36, 512);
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
    ),
  );
  File('$res/drawable-nodpi/widget_preview.png').writeAsBytesSync(
    encodeIndexedPng(engine.pixels, 200, 120, SceneColors(palette)),
  );
}

ToneBuffer _empty() => ToneBuffer(n, n)..tones.fillRange(0, n * n, -1);

ScenePalette _palette(WeatherIcon icon) => switch (icon) {
  WeatherIcon.clear || WeatherIcon.partly => ScenePalette.day,
  WeatherIcon.moon || WeatherIcon.partlyNight => ScenePalette.night,
  WeatherIcon.cloudy => ScenePalette.day.mix(ScenePalette.fog, .6),
  WeatherIcon.fog => ScenePalette.fog,
  WeatherIcon.rain => ScenePalette.rain,
  WeatherIcon.snow => ScenePalette.snow,
  WeatherIcon.storm => ScenePalette.storm,
};

/// Dónde está el astro, si se ve: centro y radio.
(double, double, double)? _orb(WeatherIcon icon) => switch (icon) {
  WeatherIcon.clear => (27, 23, 7.5),
  WeatherIcon.moon => (27, 23, 8.5),
  WeatherIcon.partly || WeatherIcon.partlyNight => (32, 20, 6.5),
  _ => null,
};

void _paintBack(ToneBuffer b, WeatherIcon icon) {
  final orb = _orb(icon);
  final (sx, sy, r) = orb ?? (27.0, 20.0, 0.0);
  final (top, low) = switch (icon) {
    WeatherIcon.clear || WeatherIcon.partly => (.27, .66),
    WeatherIcon.moon || WeatherIcon.partlyNight => (.05, .42),
    WeatherIcon.storm => (.08, .4),
    WeatherIcon.fog || WeatherIcon.snow => (.4, .66),
    _ => (.25, .55),
  };
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (y < horizon) {
        final d = math.sqrt(
          math.pow(x + .5 - sx, 2) + math.pow(y + .5 - sy, 2),
        );
        final glow = orb == null ? 0 : (1 - (d - r) / 11).clamp(0.0, 1.0) * .2;
        b.put(x, y, top + math.pow(y / horizon, 1.4) * (low - top) + glow);
      } else {
        // Mar, con el reflejo del astro roto en franjas.
        final g = (y - horizon) / (n - horizon);
        final stripe = (y * 7 % 5 - 2) * 1.2;
        final shine =
            orb != null && (x - sx - stripe).abs() < 3 + g * 7 && y.isOdd;
        b.put(
          x,
          y,
          y == horizon
              ? .5
              : shine
              ? 1
              : .26 - g * .2,
        );
      }
    }
  }
  if (icon == WeatherIcon.moon || icon == WeatherIcon.partlyNight) {
    for (final (x, y) in const [
      (15, 20), (20, 13), (40, 27), (38, 14), (13, 28), (23, 11), (17, 32), //
    ]) {
      b.put(x, y, 1);
    }
  }
}

void _paintFront(ToneBuffer b, WeatherIcon icon) {
  final night = icon == WeatherIcon.moon || icon == WeatherIcon.partlyNight;
  if (_orb(icon) case (final x, final y, final r)) {
    _paintOrb(b, x, y, r, moon: night, full: icon != WeatherIcon.moon);
  }
  b.bitmap(boat, 16, 34, 1);
  switch (icon) {
    case WeatherIcon.clear || WeatherIcon.moon:
      break;
    case WeatherIcon.partly:
      _paintCloud(b, 23, 32, 1, .75);
    case WeatherIcon.partlyNight:
      _paintCloud(b, 23, 32, .75, .5);
    case WeatherIcon.cloudy:
      _paintCloud(b, 32, 25, .75, .5);
      _paintCloud(b, 23, 32, 1, .75);
    case WeatherIcon.fog:
      _paintCloud(b, 27, 26, 1, .75);
      for (final (x, y, w) in const [(13, 28, 24), (18, 31, 23)]) {
        b.rect(x, y, w, 2, 1);
      }
    case WeatherIcon.rain:
      _paintCloud(b, 27, 27, .75, .5);
      for (final (x, y) in _drops) {
        b.rect(x + 1, y, 1, 2, 1);
        b.rect(x, y + 2, 1, 2, 1);
      }
    case WeatherIcon.snow:
      _paintCloud(b, 27, 26, 1, .75);
      for (final (x, y) in const [(17, 30), (26, 31), (36, 30), (31, 35)]) {
        b.rect(x, y - 1, 1, 3, 1);
        b.rect(x - 1, y, 3, 1, 1);
      }
    case WeatherIcon.storm:
      _paintCloud(b, 27, 26, .75, .5);
      b.bitmap(_lightning, 26, 25, bolt);
  }
}

const _drops = [(18, 29), (24, 29), (30, 29), (36, 29), (27, 34), (33, 34)];

const _lightning = [
  '....####',
  '...####.',
  '..####..',
  '.####...',
  '#######.',
  '..####..',
  '..###...',
  '.###....',
  '.##.....',
  '##......',
  '#.......',
];

void _paintOrb(
  ToneBuffer b,
  double cx,
  double cy,
  double r, {
  bool moon = false,
  bool full = false,
}) {
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final d = math.sqrt(math.pow(x + .5 - cx, 2) + math.pow(y + .5 - cy, 2));
      if (d >= r) continue;
      // Creciente si está sola; llena si asoma tras una nube, que la taparía.
      final bite = math.sqrt(
        math.pow(x + .5 - cx - r * .55, 2) + math.pow(y + .5 - cy + r * .3, 2),
      );
      if (moon && !full && bite < r * .85) continue;
      b.put(
        x,
        y,
        moon
            ? 1
            : d > r - 1.3
            ? sunEdge
            : sun,
      );
    }
  }
  if (moon) return;
  // Ocho rayos, separados del disco.
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4, long = i.isEven ? 4.5 : 3.8;
    for (var d = r + 1.8; d < r + 1.8 + long - 1; d += .5) {
      final x = (cx + math.cos(a) * d).floor(),
          y = (cy + math.sin(a) * d).floor();
      b.rect(i % 4 == 2 ? x - 1 : x, i % 4 == 0 ? y - 1 : y, 2, 2, sun);
    }
  }
}

/// Nube de tres bultos con contorno, para que se separe del cielo y del sol.
void _paintCloud(ToneBuffer b, int cx, int base, double light, double shade) {
  bool inside(int x, int y) {
    if (y >= base) return false;
    if (y >= base - 5 && x >= cx - 10 && x < cx + 11) {
      final corner = y == base - 1 && (x == cx - 10 || x == cx + 10);
      if (!corner && y >= base - 4) return true;
    }
    for (final (dx, dy, r) in const [
      (-6, -5, 4.6),
      (1, -8, 6.6),
      (7, -5, 4.3),
    ]) {
      final ox = x + .5 - cx - dx, oy = y + .5 - base - dy;
      if (ox * ox + oy * oy < r * r) return true;
    }
    return false;
  }

  for (var y = 1; y < n - 1; y++) {
    for (var x = 1; x < n - 1; x++) {
      if (inside(x, y)) {
        // La luz viene de arriba a la izquierda.
        final low = y >= base - 3 || !inside(x + 2, y + 1);
        b.put(x, y, low ? shade : light);
      } else if (inside(x - 1, y) ||
          inside(x + 1, y) ||
          inside(x, y - 1) ||
          inside(x, y + 1)) {
        b.put(x, y, 0);
      }
    }
  }
}

/// Los tonos negativos son transparentes; los mayores que 1, colores propios.
Uint32List _colors(ToneBuffer b, ScenePalette palette) {
  final out = Uint32List(n * n), solid = ToneBuffer(n, n);
  for (var i = 0; i < n * n; i++) {
    solid.tones[i] = b.tones[i].clamp(0, 1);
  }
  dither(solid, palette, out);
  for (var i = 0; i < n * n; i++) {
    final tone = b.tones[i];
    if (tone < 0) out[i] = 0;
    if (accents[tone > 1 ? tone.round() : 0] case final c?) {
      out[i] = 0xFF000000 | (c & 255) << 16 | c & 0xFF00 | c >> 16;
    }
  }
  return out;
}

/// La misma figura sin contornos ni sombras, que son los huecos.
Uint32List _mono(WeatherIcon icon) {
  final b = _empty();
  _paintFront(b, icon);
  return Uint32List.fromList([
    for (final t in b.tones) t <= 0 ? 0 : 0xFFFFFFFF,
  ]);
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
