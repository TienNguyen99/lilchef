# Ghép sheet quái 4x4 theo khung sói lửa từ zip nhân vật PixelLab (một hướng east + chạy 4 khung).
# Hàng 0 đứng thở + chỗ phát sáng nhấp nháy · hàng 1 chạy · hàng 2 đòn tấn công (animation 'attack' nếu có,
# không thì lấy đà từ khung chạy) · ô 12 trúng đòn.
# python tools/build_beast_sheet.py <thư mục art_src/beasts/x> <png ra> <glow: red|yellow|orange|purple> [khung đòn, vd 1,3,5,6]
import sys, zipfile, io
from PIL import Image
src, out, glow_kind = sys.argv[1], sys.argv[2], sys.argv[3]
z = zipfile.ZipFile(src + '/c.zip')
rd = lambda n: Image.open(io.BytesIO(z.read(n))).convert('RGBA')
names = z.namelist()
idle = rd([n for n in names if n.endswith('rotations/east.png')][0])
run = [rd(n) for n in sorted(n for n in names if '/animations/running/east/' in n)][:4]
atk = [rd(n) for n in sorted(n for n in names if '/animations/attack/east/' in n)]
C = idle.width
pick = [int(v) for v in (sys.argv[4] if len(sys.argv) > 4 else '1,3,5,6').split(',')]
def fit(im):   # khung đòn PixelLab có canvas rộng hơn nhưng cùng tâm: cắt giữa về C
    o = Image.new('RGBA', (C, C)); o.paste(im, ((C - im.width) // 2, (C - im.height) // 2), im); return o
def is_glow(r, g, b):
    if glow_kind == 'red': return r > 150 and g < 80 and b < 80
    if glow_kind == 'yellow': return r > 170 and g > 150 and b < 120
    if glow_kind == 'orange': return r > 170 and 40 < g < 150 and b < 80
    if glow_kind == 'purple': return b > 150 and r > 120 and g < 200 and b > g
def glow(im, k):
    im = im.copy(); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and k and is_glow(r, g, b): px[x, y] = (min(255, r + 50), min(255, g + 50), min(255, b + 40), a)
    return im
def shift(im, dx, dy):
    o = Image.new('RGBA', im.size); o.paste(im, (dx, dy), im); return o
sheet = Image.new('RGBA', (C * 4, C * 4))
for i, (dy, k) in enumerate([(0, 0), (0, 1), (1, 1), (1, 0)]): sheet.paste(glow(shift(idle, 0, dy), k), (i * C, 0))
for i in range(4): sheet.paste(run[i % len(run)], (i * C, C))
if atk:
    for i, f in enumerate(pick): sheet.paste(glow(fit(atk[f]), 1), (i * C, 2 * C))
else:
    for i, (dx, dy, f) in enumerate([(-1, 1, 0), (-3, 2, 0), (-4, 2, 3), (3, 0, 1)]): sheet.paste(glow(shift(run[f % len(run)], dx, dy), 1), (i * C, 2 * C))
sheet.paste(shift(idle, -2, 0), (0, 3 * C))
sheet.save(out); print(out, sheet.size)
