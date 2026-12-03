"""Quy mọi pixel về một bảng màu cố định của Lilchef (assets/palette/lilchef.hex).
Alpha thành 0/255. Dùng: python tools/palettize.py <png...>   (ghi đè)  |  --preview out.png <png...>"""
import sys, math
from PIL import Image

PAL = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in open('assets/palette/lilchef.hex').read().split()]


def _lab(c):
    def f(u):
        u /= 255.0
        return ((u + 0.055) / 1.055) ** 2.4 if u > 0.04045 else u / 12.92
    r, g, b = (f(x) for x in c)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089
    g3 = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return (116 * g3(y) - 16, 500 * (g3(x) - g3(y)), 200 * (g3(y) - g3(z)))


PLAB = [_lab(c) for c in PAL]
_cache = {}


def near(c):
    if c not in _cache:
        l = _lab(c)
        _cache[c] = PAL[min(range(len(PAL)), key=lambda i: sum((a - b) ** 2 for a, b in zip(l, PLAB[i])))]
    return _cache[c]


## Mỗi hình tối đa bấy nhiêu màu (gộp sắc độ nhiễu trước khi quy về bảng màu)
MAX_COLORS = 10


def palettize(im, max_colors=MAX_COLORS):
    im = im.convert('RGBA')
    if max_colors:
        a = im.getchannel('A')
        q = im.convert('RGB').quantize(max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
        im = q.convert('RGBA')
        im.putalpha(a)
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (0, 0, 0, 0) if a < 128 else near((r, g, b)) + (255,)
    return im


if __name__ == '__main__':
    args = sys.argv[1:]
    if args and args[0] == '--preview':
        out, files = args[1], args[2:]
        cell = 100
        sheet = Image.new('RGBA', (len(files) * cell, 2 * cell), (60, 66, 80, 255))
        for i, f in enumerate(files):
            a = Image.open(f).convert('RGBA')
            s = (cell - 8) / max(a.size)
            sz = (int(a.width * s), int(a.height * s))
            sheet.alpha_composite(a.resize(sz, Image.NEAREST), (i * cell + 4, 4))
            sheet.alpha_composite(palettize(a.copy()).resize(sz, Image.NEAREST), (i * cell + 4, cell + 4))
        sheet.save(out)
    else:
        for f in args:
            palettize(Image.open(f)).save(f)
