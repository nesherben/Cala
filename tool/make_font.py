"""Crea la fuente de Cala: Pixelify Sans con otras cifras, otras C, G y Z y otro %.

En la original, el 5, el 2 y el 8 casi no se distinguen en letra pequeña, y la C
parece una O; la Z parece un 2 y la G, un 6. Las cifras son las mismas de 5x7 de la temperatura grande.
Uso (con fonttools instalado): python tool/make_font.py
"""
from pathlib import Path
import re

from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parent.parent
DART = (ROOT / 'lib/scene/bitmaps.dart').read_text(encoding='utf-8')
rows = re.findall(r"'([01]{5})'", DART.split('digitBitmaps')[1])[:70]
glyphs = {str(d): rows[d * 7:d * 7 + 7] for d in range(10)}
glyphs['1'] = [r[1:4] for r in glyphs['1']]
glyphs['C'] = '01110 10001 10000 10000 10000 10001 01110'.split()
glyphs['G'] = '01110 10001 10000 10111 10001 10001 01110'.split()
glyphs['Z'] = '11111 00001 00010 00100 01000 10000 11111'.split()
glyphs['%'] = '11001 11001 00010 00100 01000 10011 10011'.split()

LEFT, TOP, DOT = 60, 631, 92


def draw(bitmap, extra):
    """Un rectángulo por tramo; [extra] engorda el trazo y tapa las juntas."""
    pen = TTGlyphPen(None)
    for j, row in enumerate(bitmap):
        for run in re.finditer('1+', row):
            x0, x1 = LEFT + run.start() * DOT - extra, LEFT + run.end() * DOT + extra
            y1, y0 = TOP - j * DOT + 4, TOP - (j + 1) * DOT - 4
            pen.moveTo((x0, y0))
            pen.lineTo((x0, y1))
            pen.lineTo((x1, y1))
            pen.lineTo((x1, y0))
            pen.closePath()
    return pen.glyph()


for name, weight, extra in (('Regular', 400, 0), ('SemiBold', 600, 16)):
    font = instantiateVariableFont(
        TTFont(ROOT / 'tool/fonts/PixelifySans.ttf'), {'wght': weight})
    cmap = font.getBestCmap()
    for char, bitmap in glyphs.items():
        glyph = cmap[ord(char)]
        font['glyf'][glyph] = draw(bitmap, extra)
        font['hmtx'][glyph] = (len(bitmap[0]) * DOT + LEFT * 2, LEFT - extra)
    for record in font['name'].names:
        if record.nameID in (1, 16):
            record.string = 'Cala Pixel'
        elif record.nameID == 4:
            record.string = f'Cala Pixel {name}'
        elif record.nameID == 6:
            record.string = f'CalaPixel-{name}'
    font.save(ROOT / f'assets/fonts/CalaPixel-{name}.ttf')
