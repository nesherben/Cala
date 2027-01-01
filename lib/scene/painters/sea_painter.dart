import 'dart:math' as math;

import '../../domain/feast.dart';
import '../../domain/landscape.dart';
import '../noise.dart';
import '../scene_params.dart';
import '../scenery.dart';
import '../tone_buffer.dart';
import 'land_painter.dart';
import 'orb_painter.dart';

/// Capa 6: mar con vetas, el reflejo de lo que hay encima y el brillo del astro en
/// láminas. Lee del búfer lo ya pintado sobre el horizonte.
void paintSea(
  ToneBuffer b,
  SceneState s,
  Noise noise,
  Glow? glow,
  double seconds,
  ToneBuffer land,
) {
  // Dos capas de ondas que se cruzan y cambian de forma: el agua riela sin que parezca
  // un río. Más deprisa con viento.
  final tide = seconds + s.run(seconds) * .04;
  final east = tide * 1.5, west = 77 - tide * 2.1, turn = tide * .9;
  final w = b.width, h = b.height, hy = b.horizon, k = b.unit;
  final tones = b.tones, depth = h - hy, middle = w / 2;
  final deep = lerp(.36, .18, s.night),
      swell = (.3 + s.wind / 60 * .24 + s.surf * .3) * (b.land.coast ? 1 : .72);
  final mirror = lerp(.52, .38, [s.rain, s.wind / 60, s.surf].reduce(math.max));
  final crest = .17 - s.surf * .05;
  for (var y = hy; y < h; y++) {
    final d = (y - hy) / depth, row = y * w;
    // Más cerca, las ondas son más anchas.
    final sx = (1.5 - d * .8) / k;
    // Lo recorrido desde el horizonte, y no `y` por la medida de esta fila: así la veta
    // no se queda quieta a media agua ni se estira hacia abajo.
    final v = (y - hy) * (11 - d * 3) / k;
    final from = math.max(0, hy - 1 - ((y - hy) * 1.25).floor()) * w;
    final wave = 1 + d * 5 * k;
    // Lo que no cambia en la fila, fuera: son la mitad de los puntos de cada imagen.
    final (above: a0, below: a1, part: a2) = noise.row(v + turn);
    final (above: c0, below: c1, part: c2) = noise.row(v * 1.3 + 31 - turn);
    final shine = mirror * (1 - d * .45), rise = .9 + d, fall = d * d * .14;
    for (var x = 0; x < w; x++) {
      final across = (x - middle) * sx;
      final a = noise.softIn(across + 400 + east, a0, a1, a2);
      final c = noise.softIn(across * 1.7 + 700 + west, c0, c1, c2);
      final n = a * .6 + c * .4 - .5;
      // Redondeado; lo negativo va a parar al borde.
      final near = x + n * wave * 4 + .5;
      final rx = near < 0
          ? 0
          : near >= w
          ? w - 1
          : near.toInt();
      var tone = deep + (tones[from + rx] - deep) * shine;
      tone += n * swell * rise;
      // Crestas finas.
      if (n > crest) tone += .16;
      tone -= fall;
      tones[row + x] = tone < .02
          ? .02
          : tone > .92
          ? .92
          : tone;
    }
  }
  if (glow == null) return;
  // El reflejo: unos destellos sueltos bajo el astro, que se pierden a media agua.
  // De noche la luna es la única luz: su estela brilla más y llega más cerca.
  final moon = glow.moon;
  final behind = _hidden(land, glow);
  final half = (moon ? 10 : 9) * k, long = depth * (moon ? .8 : .62);
  for (var y = hy; y < hy + long; y++) {
    final d = (y - hy) / long;
    final sway = math.sin(y * .9 / k - tide * .9) * k;
    final x0 = math.max(0, (glow.x + sway - half).floor());
    final x1 = math.min(w, glow.x + sway + half);
    for (var x = x0; x < x1; x++) {
      final off = (x - glow.x - sway).abs() / half;
      final n = noise.soft(x * 3 / k + west + y * 53, y * 29 + turn * 1.6);
      if (n <
          (moon ? .44 : .5) +
              d * .2 +
              off * off * .3 +
              (1 - glow.strength) * .4 +
              behind * .6) {
        continue;
      }
      // El del sol, un tono más que el agua, sin llegar a su blanco.
      final p = y * w + x;
      tones[p] = moon
          ? math.min(.97, tones[p] + lerp(.85, .4, d) * glow.strength)
          : math.min(.86, tones[p] + lerp(.4, .2, d));
    }
  }
}

/// Cuánto tapa la tierra al astro, de 0 a 1: escondido no deja estela en el agua.
double _hidden(ToneBuffer land, Glow glow) {
  final r = 9 * land.unit;
  var over = 0, all = 0;
  for (var j = -r; j <= r; j += r / 3) {
    for (var i = -r; i <= r; i += r / 3) {
      final x = (glow.x + i).floor(), y = (glow.y + j).floor();
      if (x < 0 || x >= land.width || y < 0) continue;
      all++;
      // Por debajo del horizonte también cuenta como tapado.
      if (y >= land.horizon || land.tones[y * land.width + x] >= 0) over++;
    }
  }
  return all == 0 ? 0 : smoothstep(.35, .9, over / all);
}

/// Capa 7: rocas quietas, la espuma que va y viene en la orilla, y el embarcadero.
void paintShore(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final k = b.unit, hy = b.horizon;
  final rock = lerp(.17, .06, s.night), lit = lerp(.52, .24, s.night);
  final foam = lerp(.96, .62, s.night);
  final rocky = const {
    LandKind.cove,
    LandKind.north,
    LandKind.atlantic,
  }.contains(b.land.kind);
  if (b.land.kind == LandKind.city || b.land.kind == LandKind.canals) {
    _paintWall(b, s, noise, seconds);
  } else if (!rocky) {
    _paintReedbed(b, s, noise);
  }
  for (var x = (b.span * .465).floor(); rocky && x < b.width; x++) {
    final grow = smoothstep(.465, .56, x / b.span);
    final low = noise.soft(x * 3.4 / k, 220);
    final bottom = hy + (1.5 + low * 11 * grow) * k;
    for (var y = hy; y < bottom; y++) {
      final n = noise.soft(x * 7 / k, y * 6 / k + 90);
      b.put(x, y, n > .6 ? lit : rock);
    }
    // La ola llega a cada tramo a su tiempo, deja la espuma y se retira.
    final lap = math.sin(seconds * 1.3 + x * .06 / k);
    final surge =
        noise.soft(x * 2.6 / k, 10 + seconds * .5) + lap * .1 + s.surf * .18;
    final edge = bottom + math.max(0, lap) * (1.6 + s.surf * 2.4) * k;
    if (surge > .4) b.put(x, edge, foam);
    if (surge > .56) b.put(x, edge + 1 + k, foam);
    if (surge > .66) b.put(x - 1, edge + 3 * k, lerp(foam, .4, .4));
  }
  // Embarcadero de madera: tablas claras sobre pilotes y, en la punta, dos norayes.
  final x0 = (b.span * .39).roundToDouble(), x1 = b.span * .5;
  final y = (hy + 2 * k).roundToDouble();
  final deck = math.max(1.0, (1.8 * k).roundToDouble());
  final pile = math.max(1.0, (1.4 * k).roundToDouble());
  for (var x = x0 + k; x < x1; x += 7 * k) {
    b.rect(x, y + deck, pile, 5 * k, .06);
    for (var j = 0; j < 4 * k; j += 2) {
      b.put(x + math.sin(j * 1.1) * 1.2, y + deck + 6 * k + j, .14);
    }
  }
  b
    ..rect(x0, y, x1 - x0, deck, lerp(.8, .34, s.night))
    ..rect(x0, y + deck, x1 - x0, 1, .06)
    ..rect(x0, y - 2.4 * k, pile, 2.4 * k, .06)
    ..rect(x0 + 7 * k, y - 2.4 * k, pile, 2.4 * k, .06);
}

/// El muro del muelle, con argollas y la marca del agua.
void _paintWall(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final k = b.unit, hy = b.horizon;
  final stone = lerp(.4, .2, s.night), foam = lerp(.9, .56, s.night);
  for (var x = (b.span * .465).floor(); x < b.width; x++) {
    final deep =
        ((b.land.shore > 0 ? 2.2 : 5) +
            math.sin(seconds * 1.1 + x * .05 / k) * .7) *
        k;
    for (var y = 0.0; y < deep; y++) {
      final row = (y / (2 * k)).floor();
      final joint = (x / k + row * 3).floor() % 7 == 0;
      b.put(x, hy + y, joint || y > deep - k ? .1 : stone - row * .05);
    }
    if (noise.soft(x * 2.6 / k, 10 + seconds * .5) > .56) {
      b.put(x, hy + deep, foam);
    }
  }
  if (b.land.shore < 0) _paintDryShore(b, s, noise, 5);
}

/// Orilla de lago o de río: hierba que se mete en el agua y algún canto.
void _paintReedbed(ToneBuffer b, SceneState s, Noise noise) {
  final k = b.unit, hy = b.horizon;
  final sand = const {
    LandKind.desert,
    LandKind.tropic,
    LandKind.ice,
  }.contains(b.land.kind);
  final grass = sand ? lerp(.56, .26, s.night) : lerp(.24, .1, s.night);
  final stone = lerp(.62, .3, s.night), full = b.land.shore > 0;
  for (var x = (b.span * .44).floor(); x < b.width; x++) {
    final grow = smoothstep(.44, .53, x / b.span);
    final low = noise.soft(x * 3 / k, 220),
        tip = noise.at((x * 9 / k).floor(), 3);
    final deep =
        (1 + low * 6 * grow * (full ? .15 : 1) + tip * (full ? .5 : 1.6)) * k;
    for (var y = 0.0; y < deep; y++) {
      final pebble = noise.soft(x * 8 / k, y * 8 / k + 90) > .68;
      b.put(x, hy + y, pebble ? stone : grass);
    }
  }
  if (b.land.shore < 0) _paintDryShore(b, s, noise, 3);
  if (full) _paintFullShore(b, s, noise);
}

/// Tras una semana sin lluvia: bajo la hierba asoma una franja de tierra clara, que se
/// deshace en el agua, y unas piedras. El nivel del agua no se mueve.
void _paintDryShore(ToneBuffer b, SceneState s, Noise noise, double from) {
  final k = b.unit, hy = b.horizon;
  final earth = lerp(.86, .44, s.night), damp = lerp(.58, .27, s.night);
  for (var x = (b.span * .5).floor(); x < b.width; x++) {
    final grow = smoothstep(.5, .62, x / b.span);
    final low = noise.soft(x * 1.7 / k, 410);
    final start = (from + (from < 5 ? noise.soft(x * 3 / k, 220) * 3 : 0)) * k;
    // Lenguas de tierra: unas entran en el agua y otras casi no asoman.
    final tongue = smoothstep(.3, .72, noise.soft(x * .9 / k, 520));
    final wide = (6 + 5 * low + 15 * tongue) * grow * k;
    for (var y = 0.0; y < wide; y++) {
      final edge = y / wide, at = (hy + start + y).round();
      if (at >= b.height) break;
      final n = noise.soft(x * 5 / k, y * 9 / k + 50) - .5;
      final soil = lerp(earth, damp, smoothstep(.25, .8, edge)) + n * .22;
      final water = b.tones[at * b.width + x];
      b.put(x, at, lerp(soil, water, smoothstep(.6, 1, edge)));
    }
  }
  for (final (at, down, size) in const [
    (.6, 25.0, 4.0),
    (.635, 27.0, 2.6),
    (.82, 27.0, 4.6),
  ]) {
    _paintStone(b, s, at * b.span, hy + down * k, size * k);
  }
}

/// Un canto redondo a medio salir del agua, con la luz arriba y su sombra debajo.
void _paintStone(ToneBuffer b, SceneState s, double x, double y, double r) {
  final lit = lerp(.98, .5, s.night), dark = lerp(.16, .05, s.night);
  for (var i = -r; i <= r; i++) {
    final h = math.sqrt(math.max(0, 1 - i * i / (r * r))) * r * 1.1;
    for (var j = 0.0; j < h; j++) {
      final t = (1 - j / math.max(1, h)) * .8 + (i / r + 1) * .22;
      b.put(x + i, y - j, lerp(lit, dark, smoothstep(.25, .95, t)));
    }
    if (i.abs() < r * .7) b.put(x + i, y + 1, dark);
  }
}

/// Tras mucha lluvia: el agua llega al pie y de la hierba solo salen las puntas.
void _paintFullShore(ToneBuffer b, SceneState s, Noise noise) {
  final k = b.unit, hy = b.horizon;
  final stem = lerp(.16, .06, s.night);
  for (var at = .54; at < 1; at += .034) {
    final luck = noise.at((at * 1000).round(), 77);
    if (luck < .3) continue;
    final x = (at + luck * .02) * b.span, y = hy + (4 + luck * 8) * k;
    for (final (i, up) in const [(-1.6, 3.2), (0.0, 5.0), (1.8, 3.8)]) {
      final top = up * (.7 + luck * .6) * k;
      b.line(
        x + i * k,
        y,
        x + i * 1.5 * k,
        y - top,
        stem,
        thick: math.max(1, .7 * k),
      );
      // Su reflejo, a medias.
      for (var j = 1.0; j < top * .6; j += 2) {
        b.put(x + i * k, y + j, stem + .1);
      }
    }
  }
}

/// Si es el día de los barcos dragón.
bool dragonAfloat(SceneState s) => s.dress > .5 && s.has(Decor.dragonBoat);

/// La barca amarrada, que cabecea.
void paintDinghy(ToneBuffer b, SceneState s, double seconds) {
  final k = b.unit;
  // El barco dragón pasa por su sitio.
  if (k < .5 || dragonAfloat(s)) return;
  final bob = math.sin(seconds * 1.2) > .3 ? 1 : 0;
  final rx = b.span * .47, ry = b.horizon + (b.height - b.horizon) * .2 + bob;
  b
    ..rect(rx - 7 * k, ry, 15 * k, 1.4 * k, lerp(.95, .5, s.night))
    ..rect(rx - 5.5 * k, ry + 1.4 * k, 12 * k, 2 * k, .1)
    ..rect(rx - 4 * k, ry + 5 * k, 9 * k, 1, .16);
}

/// Capa 8: el velero, que se mece.
void paintBoat(ToneBuffer b, SceneState s, double seconds, Glow? glow) {
  final k = b.unit, hy = b.horizon, depth = b.height - hy;
  // En los formatos apaisados, a la derecha de los números del widget.
  final at = switch (b.width / b.height) {
    _ when b.round => .2,
    > 2.6 => .56,
    > 1.5 => b.width < 120 ? .33 : .4,
    _ => .2,
  };
  final x = b.width * (at + math.sin(seconds * .05) * .06);
  final bob = math.sin(seconds * 1.6) > 0 ? 1.0 : 0.0;
  final y = hy + depth * (b.round ? .34 : .27) + bob,
      lean = math.sin(seconds * .8) * 1.2 * k;
  final sail = lerp(1, .82, s.night), shade = lerp(.72, .46, s.night);
  // El foque queda a la izquierda del mástil y la mayor, a la derecha.
  final side = glow == null
      ? 0.0
      : sideLight(b, glow.x, lightPower(glow), x) * lerp(.14, .1, s.night);
  final mast = y - 31 * k;
  // Mayor y foque, curvados por el viento y con costuras.
  for (var j = 0.0; j < 26 * k; j++) {
    final t = j / (26 * k), top = mast + 2 * k + j;
    final shift = lean * (1 - t), belly = math.sin(t * math.pi) * 1.6 * k;
    final main = t * 13 * k + belly, jib = math.max(0, t - .18) * 11 * k;
    final seam = (j / k).round() % 7 == 6;
    for (var i = 0.0; i < main; i++) {
      b.put(
        x + shift + 1.5 + i,
        top,
        (seam || i > main * .8 ? shade : sail) + math.min(0, side),
      );
    }
    for (var i = 0.0; i < jib; i++) {
      b.put(
        x + shift - 1.5 - i,
        top,
        (i < jib * .4 ? sail : shade) - math.max(0, side),
      );
    }
  }
  b.line(x + lean, mast, x, y, .08, thick: math.max(1, k));
  b.rect(x + lean + 1, mast - k, 4 * k, 2 * k, .5);
  // Casco con franja y regala.
  for (var j = 0.0; j < 5 * k; j++) {
    final half = (15 - j / k * 1.4) * k;
    b.rect(
      x - half,
      y + j,
      half * 2.05,
      1,
      j < 1.2 * k ? lerp(.97, .55, s.night) : (j < 2.6 * k ? .3 : .07),
    );
  }
  for (var j = 0.0; j < 17 * k; j += 1) {
    final wave = math.sin(j * 1.3 + seconds * 3);
    if (wave < -.1) continue;
    final half = (12 - j / k * .5) * k;
    b.rect(x - half + wave * 3 * k, y + 6 * k + j, half * 1.5, 1, shade);
  }
  if (s.night > .5) b.put(x + lean, mast - 1, 1);
}

/// Haz giratorio del faro, de noche, con niebla o con lluvia.
void paintBeam(ToneBuffer b, SceneState s, Noise noise, double seconds) {
  final lamp = [
    smoothstep(.3, .7, s.night),
    s.fog * .8,
    s.rain * .6,
  ].reduce(math.max);
  if (lamp <= .1 || b.land.kind != LandKind.cove) return;
  final fx = lighthouseX(b), ly = lampY(b, noise), k = b.unit;
  final dir = math.sin(seconds * .7), reach = b.width * .8 * dir.abs();
  for (var x = 4 * k; x < reach; x++) {
    final px = fx - x * dir.sign, half = 1.4 * k + x * .085 * dir.abs();
    final fall = 1 - x / (b.width * .8);
    for (var y = -half; y <= half; y++) {
      final py = ly + y - x * .05;
      if (py < b.horizon) {
        b.add(px, py, lamp * .34 * fall * (1.15 - (y / half).abs() * .6));
      }
    }
  }
  // Resplandor de la linterna.
  for (var y = -9 * k; y <= 9 * k; y++) {
    for (var x = -9 * k; x <= 9 * k; x++) {
      final d = math.sqrt(x * x + y * y) / (9 * k);
      if (d < 1) b.add(fx + x, ly + y, lamp * .3 * (1 - d));
    }
  }
}

/// Niebla en bancos sobre todo lo anterior.
void paintFog(ToneBuffer b, SceneState s, Noise noise) {
  if (s.fog <= .02) return;
  final hy = b.horizon, h = b.height, w = b.width, k = b.unit;
  for (var y = (hy * .3).toInt(); y < h; y++) {
    final a =
        smoothstep(hy * .3, hy * .95, y.toDouble()) *
        (1 - smoothstep(hy + 8, h.toDouble(), y.toDouble()) * .6) *
        s.fog;
    for (var x = 0; x < w; x++) {
      final p = y * w + x;
      final n = noise.soft(x * .5 / k, y * 1.9 / k);
      b.tones[p] = lerp(b.tones[p], .74, (a * (.3 + n)).clamp(0.0, .92));
    }
  }
}

/// Gotas que caen y anillos en el agua, o copos.
void paintPrecipitation(
  ToneBuffer b,
  SceneState s,
  List<Drop> drops,
  double seconds,
) {
  final w = b.width, h = b.height, hy = b.horizon, k = b.unit;
  final many = math.min(1.0, w * h / 80000 + .3);
  if (s.rain > .05) {
    final slant = -s.blow * (s.wind / 40).clamp(.14, 1.0);
    final count = (drops.length * s.rain * many).round();
    for (var q = 0; q < count; q++) {
      final d = drops[q];
      // Anillo: nace, crece y se borra, cada vez en otro sitio.
      if (q % 3 == 0) {
        final life = seconds * 1.3 + d.c * 9, age = life % 1;
        final spot = SceneRandom((life.floor() + 2) * 97 + q * 31 + 5)..next();
        final far = spot.next(), rx = (1 + age * (3 + far * 8)) * k;
        final cx = spot.next() * w, cy = hy + 5 + far * (h - hy) * .86;
        for (var a = 0.0; a < math.pi * 2; a += .8 / rx) {
          if (age > .6 && (a * 5).floor().isOdd) continue;
          b.put(
            cx + math.cos(a) * rx,
            cy + math.sin(a) * rx * .34,
            lerp(.95, .6, age),
          );
        }
        if (age < .25) b.rect(cx, cy - 2 * k, 1, 2 * k, 1);
      }
      final fast = (150 + d.c * 110) * k, length = (5 + d.c * 9) * k;
      final y = (d.b * h + seconds * fast) % (h + 20) - 14;
      final x = (d.a * w * 1.5 - y * slant + w * 3) % (w * 1.5);
      for (var j = 0.0; j < length; j++) {
        b.put(x - j * slant, y + j, d.c > .45 ? .97 : .66);
      }
    }
  }
  if (s.snow > .05) {
    final count = (drops.length * s.snow * many).round();
    for (var q = 0; q < count; q++) {
      final d = drops[q];
      final y = (d.b * h + seconds * (16 + d.c * 24) * k) % h;
      final sway = math.sin(seconds + d.c * 9) * 7 * k + s.drift(seconds) * .2;
      final x = (d.a * w + sway) % w;
      final size = d.c > .72 ? 2.4 * k : 1.0;
      b.rect(x, y, size, size, 1);
      if (d.c > .92 && k > .7) {
        b
          ..put(x - 1, y + 1, .8)
          ..put(x + 2.4, y + 1, .8)
          ..put(x + 1, y - 1, .8)
          ..put(x + 1, y + 2.4, .8);
      }
    }
  }
}
