"""So sánh bảng màu: lấy mẫu style2d (320x180) và quy về từng bảng màu (gần nhất theo Lab).
Dùng: python tools/palette_compare.py  ->  docs/art_tests/palette_compare.png"""
import sys
from PIL import Image, ImageDraw

sys.path.insert(0, 'tools')
from palettize import _lab  # noqa: E402

PALS = {
    'Endesga 32 (18 mau, dang dung)': ('181425 262b44 3a4466 5a6988 ffffff 193c3e 265c42 3e8948 63c74d fee761 '
                                       'feae34 f77622 e43b44 a22633 ead4aa e4a672 68386c b55088'),
    'Sweetie 16': '1a1c2c 5d275d b13e53 ef7d57 ffcd75 a7f070 38b764 257179 29366f 3b5dc9 41a6f6 73eff7 f4f4f4 94b0c2 566c86 333c57',
    'PICO-8': '000000 1d2b53 7e2553 008751 ab5236 5f574f c2c3c7 fff1e8 ff004d ffa300 ffec27 00e436 29adff 83769c ff77a8 ffccaa',
    'DawnBringer 16': '140c1c 442434 30346d 4e4a4e 854c30 346524 d04648 757161 597dce d27d2c 8595a1 6daa2c d2aa99 6dc2ca dad45e deeed6',
}

src = Image.open('docs/art_tests/style2d_sample.png').convert('RGB')
src = src.resize((src.width // 4, src.height // 4), Image.NEAREST)
cols = {c for c in src.getdata()}

tiles = []
for name, hx in PALS.items():
    pal = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in hx.split()]
    plab = [_lab(p) for p in pal]
    m = {}
    for c in cols:
        l = _lab(c)
        m[c] = pal[min(range(len(pal)), key=lambda i: sum((a - b) ** 2 for a, b in zip(l, plab[i])))]
    im = Image.new('RGB', src.size)
    im.putdata([m[c] for c in src.getdata()])
    S = 2
    t = Image.new('RGB', (im.width * S, im.height * S + 34), (24, 20, 37))
    t.paste(im.resize((im.width * S, im.height * S), Image.NEAREST), (0, 0))
    d = ImageDraw.Draw(t)
    d.text((6, im.height * S + 4), name, fill=(255, 255, 255))
    sw = 12
    for i, p in enumerate(pal):
        x = 6 + i * (sw + 2)
        d.rectangle([x, im.height * S + 18, x + sw, im.height * S + 30], fill=p)
    tiles.append(t)

tw, th = tiles[0].size
out = Image.new('RGB', (tw * 2 + 6, th * 2 + 6), (0, 0, 0))
for i, t in enumerate(tiles):
    out.paste(t, ((i % 2) * (tw + 6), (i // 2) * (th + 6)))
out.save('docs/art_tests/palette_compare.png')
print('ok')
