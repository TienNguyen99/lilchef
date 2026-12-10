# Ghép sheet thú 8 cột x 7 hàng từ zip nhân vật PixelLab (rotations + animations run / attack, 8 khung, 3 hướng).
# Hàng 0: đứng ngang 0-3 (thở + điểm sáng nhấp nháy), trúng đòn ngang 4-5, đứng trước 6, đứng sau 7
# Hàng 1 chạy ngang · 2 đánh ngang · 3 chạy trước · 4 đánh trước · 5 chạy sau · 6 đánh sau
# Ô vuông chung cho cả sheet: tâm ngang giữ đúng tâm canvas PixelLab (lật gương không lệch), đáy ô = chân thấp nhất.
# python tools/build_beast_sheet8.py <zip> <png ra> <glow: red|yellow|orange|purple>
import sys, zipfile, io
from PIL import Image
src, out, glow_kind = sys.argv[1], sys.argv[2], sys.argv[3]
z = zipfile.ZipFile(src)
names = z.namelist()
rd = lambda n: Image.open(io.BytesIO(z.read(n))).convert('RGBA')
def rot(d): return rd([n for n in names if n.endswith(f'rotations/{d}.png')][0])
def anim(a, d): return [rd(n) for n in sorted(n for n in names if f'/animations/{a}/{d}/' in n)][:8]
# mọi khung đặt lên canvas chung M x M cùng tâm
frames = {('idle', d): [rot(d)] for d in ('east', 'south', 'north')}
for a in ('run', 'attack'):
    for d in ('east', 'south', 'north'):
        frames[(a, d)] = anim(a, d)
M = max(im.width for fs in frames.values() for im in fs)
def center(im):
    o = Image.new('RGBA', (M, M)); o.paste(im, ((M - im.width) // 2, (M - im.height) // 2), im); return o
frames = {k: [center(im) for im in v] for k, v in frames.items()}
l = t = M; r = b = 0
for fs in frames.values():
    for im in fs:
        bb = im.getbbox()
        if bb: l, t, r, b = min(l, bb[0]), min(t, bb[1]), max(r, bb[2]), max(b, bb[3])
half = max(M // 2 - l, r - M // 2) + 1
C = max(2 * half, b - t + 1)
C += C % 2
def cut(im): return im.crop((M // 2 - C // 2, b - C, M // 2 + C // 2, b))
def is_glow(r, g, b):
    if glow_kind == 'red': return r > 150 and g < 80 and b < 80
    if glow_kind == 'yellow': return r > 170 and g > 150 and b < 120
    if glow_kind == 'orange': return r > 170 and 40 < g < 150 and b < 80
    if glow_kind == 'purple': return b > 150 and r > 120 and g < 200 and b > g
def glow(im):
    im = im.copy(); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r_, g_, b_, a_ = px[x, y]
            if a_ and is_glow(r_, g_, b_): px[x, y] = (min(255, r_ + 50), min(255, g_ + 50), min(255, b_ + 40), a_)
    return im
def shift(im, dx, dy):
    o = Image.new('RGBA', im.size); o.paste(im, (dx, dy), im); return o
sheet = Image.new('RGBA', (C * 8, C * 7))
put = lambda im, i: sheet.paste(im, ((i % 8) * C, (i // 8) * C), im)
side = cut(frames[('idle', 'east')][0])
for i, (dy, g) in enumerate([(0, 0), (0, 1), (1, 1), (1, 0)]): put(glow(shift(side, 0, dy)) if g else shift(side, 0, dy), i)
put(shift(side, -2, 0), 4); put(shift(side, -3, 1), 5)
put(cut(frames[('idle', 'south')][0]), 6); put(cut(frames[('idle', 'north')][0]), 7)
for row, k in enumerate([('run', 'east'), ('attack', 'east'), ('run', 'south'), ('attack', 'south'), ('run', 'north'), ('attack', 'north')], 1):
    fs = frames[k]
    for j in range(8): put(cut(fs[j % len(fs)]), row * 8 + j)
sheet.save(out); print(out, 'cell', C, sheet.size)
