"""Quất đuôi miễn phí: xoay pixel vùng đuôi quanh gốc + đảo màu lửa. Dùng: python tools/beast_tail_swish.py <sprite.png> <sheet_out.png>
Vùng đuôi/gốc (is_tail, PX/PY) chỉnh theo từng con; đang khớp fire_wolf_A hướng SE."""
import math, sys
from PIL import Image
src = Image.open(sys.argv[1]).convert('RGBA'); out = sys.argv[2]
W, H = src.size
PX, PY = 16, 21            # gốc đuôi
def is_tail(x, y): return 9 <= x <= 21 and 9 <= y <= 20
base = src.copy(); bp = base.load(); sp = src.load()
tail = [(x, y, sp[x, y]) for y in range(H) for x in range(W) if is_tail(x, y) and sp[x, y][3]]
for x, y, _ in tail: bp[x, y] = (0, 0, 0, 0)
FLAME = {(236, 77, 18): (245, 213, 52), (245, 213, 52): (236, 77, 18)}
frames = []
for i, ang in enumerate([0, 8, 15, 8, 0, -8, -14, -8]):
    f = base.copy(); fp = f.load(); a = math.radians(ang)
    # quay ngược: mỗi pixel đích lấy từ pixel nguồn (không thủng lỗ)
    for y in range(H):
        for x in range(W):
            dx, dy = x - PX, y - PY
            sx = round(PX + dx * math.cos(a) + dy * math.sin(a))
            sy = round(PY - dx * math.sin(a) + dy * math.cos(a))
            if 0 <= sx < W and 0 <= sy < H and is_tail(sx, sy) and sp[sx, sy][3]:
                c = sp[sx, sy]
                if i % 2 and sy < 14 and c[:3] in FLAME: c = FLAME[c[:3]] + (255,)   # lửa bập bùng
                if not fp[x, y][3] or y < PY - 1: fp[x, y] = c
    frames.append(f)
sheet = Image.new('RGBA', (W * len(frames), H))
for i, f in enumerate(frames): sheet.paste(f, (i * W, 0))
sheet.save(out)
