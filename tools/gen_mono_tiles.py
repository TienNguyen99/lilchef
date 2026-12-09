"""Tile địa hình đơn sắc 32x32, lặp liền (mỗi loại 1 tông, tối đa 3 sắc độ). 0 gen PixelLab.
Ra assets/world/textures/mono/<kind>.png; terrain_village.tres trỏ vào đây."""
import random
from PIL import Image
N = 32
H = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
OUT = "assets/world/textures/mono/"

def blank(c):
    return Image.new("RGB", (N, N), H(c))

def specks(im, c, n, seed, size=1):
    r = random.Random(seed); px = im.load()
    for _ in range(n):
        x, y = r.randrange(N), r.randrange(N)
        for dx in range(size):
            px[(x + dx) % N, y] = H(c)

def grass():
    # Style 01: cỏ tươi, cụm tròn 2-3 tone (bóng dưới, sáng trên), không vụn
    im = blank("63c74d"); px = im.load(); r = random.Random(1)
    for _ in range(7):
        cx, cy, rad = r.randrange(N), r.randrange(N), r.choice((2, 3, 3))
        for dy in range(-rad - 1, rad + 2):
            for dx in range(-rad, rad + 1):
                d = dx * dx + dy * dy
                x, y = (cx + dx) % N, (cy + dy) % N
                if d <= rad * rad and dy >= rad - 1: px[x, y] = H("3e8948")
                elif d <= rad * rad and dy <= -rad + 1: px[x, y] = H("99e550") if False else px[x, y]
    for _ in range(10):
        x, y = r.randrange(N), r.randrange(N)
        px[x, y] = H("3e8948"); px[(x + 1) % N, (y - 1) % N] = H("3e8948")
    return im

def dirt():
    im = blank("e4a672"); specks(im, "b86f50", 14, 2); specks(im, "ead4aa", 8, 3, 2); return im

def sand():
    im = blank("ead4aa"); specks(im, "e4a672", 14, 4); return im

def stones(base, crack, hi, seed, cells=7):
    r = random.Random(seed)
    pts = [(r.uniform(0, N), r.uniform(0, N)) for _ in range(cells)]
    im = blank(base); px = im.load()
    def owner(x, y):
        best = None
        for i, (a, b) in enumerate(pts):
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    d = (x - a - ox) ** 2 + (y - b - oy) ** 2
                    if best is None or d < best[0]: best = (d, i)
        return best[1]
    o = [[owner(x + .5, y + .5) for x in range(N)] for y in range(N)]
    for y in range(N):
        for x in range(N):
            if o[y][x] != o[y][(x + 1) % N] or o[y][x] != o[(y + 1) % N][x]:
                px[x, y] = H(crack)
            elif o[y][x] != o[(y - 1) % N][x]:
                px[x, y] = H(hi)
    return im

def pebbles():
    im = blank("8b9bb4"); specks(im, "5a6988", 30, 6); specks(im, "5a6988", 8, 7, 2); return im

TILES = {"grass": grass(), "dirt": dirt(), "sand": sand(),
         "flagstone": stones("5a6988", "3a4466", "8b9bb4", 5),
         "pebbles": pebbles(), "floor": stones("b86f50", "733e39", "e4a672", 8, 5)}
for k, im in TILES.items():
    im.save(OUT + k + ".png")
sheet = Image.new("RGB", (N * 6 * 2 + 50, N * 2 * 2), (24, 20, 37))
for i, im in enumerate(TILES.values()):
    t = Image.new("RGB", (N * 2, N * 2))
    for a in (0, N):
        for b in (0, N): t.paste(im, (a, b))
    sheet.paste(t.resize((N * 4, N * 4), Image.NEAREST) if False else t, (i * (N * 2 + 10), 0))
sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save("docs/art_tests/mono_tiles.png")
print("ok")
