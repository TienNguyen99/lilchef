"""Vẽ vũ khí pixel art 32x32 (dụng cụ bếp mang dáng vũ khí): assets/icons/px/weapon_<id>.png

Chạy:  python tools/gen_weapons.py      (rồi Godot --headless --import)
Mỗi vũ khí ghép từ vài hình (dải dọc theo trục chéo, hình tròn, chữ nhật) trên lưới 32x32,
sau đó một lượt chung: đổ bóng (sáng trên-trái, tối dưới-phải) + viền nâu đậm 1px.
Không phóng to: icon UI vẽ ở 32px, Godot hiển thị bằng lọc Nearest.

Dáng:
  cleaver     = đại đao (lưỡi to bản trên cán dài, tua đỏ)
  sushi       = katana (lưỡi cong, chuôi quấn, tsuba vàng)
  shaker      = hũ gia vị giả kim (bình tròn, bột gia vị phát sáng, nút bần)
  spear       = xiên nướng (nấm, ớt, thịt xiên trên que)
  pan         = chảo gang      ladle = muôi canh     blowtorch = đèn khò
  pepper_mill = cối tiêu       whisk = phới lồng     rolling_pin = cán bột
"""
import math
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "icons", "px")
N = 32
OUTLINE = (46, 28, 22)

STEEL = (196, 204, 214)
STEEL_D = (120, 128, 144)
STEEL_L = (240, 244, 248)
WOOD = (150, 96, 56)
WOOD_D = (100, 60, 36)
GOLD = (236, 184, 72)
RED = (210, 64, 52)
IRON = (70, 70, 80)
IRON_L = (120, 122, 134)


class Canvas:
    def __init__(self):
        self.px = [[None] * N for _ in range(N)]

    def put(self, x, y, c):
        if 0 <= x < N and 0 <= y < N and c is not None:
            self.px[y][x] = c

    # trục chéo: u chạy từ góc dưới trái lên góc trên phải, v vuông góc (dương = phía dưới phải)
    @staticmethod
    def uv(x, y):
        cx, cy = x + 0.5, y + 0.5
        u = (cx - 1.0 + (N - 1.0 - cy)) / math.sqrt(2)
        v = (cx - 1.0 - (N - 1.0 - cy)) / math.sqrt(2)
        return u, v

    def band(self, u0, u1, w_fn, col_fn, off_fn=lambda u: 0.0):
        """Dải dọc trục chéo từ u0 tới u1; w_fn(u) = (mép trên, mép dưới) theo v."""
        for y in range(N):
            for x in range(N):
                u, v = self.uv(x, y)
                if u0 <= u <= u1:
                    v -= off_fn(u)
                    a, b = w_fn(u)
                    if -a <= v <= b:
                        self.put(x, y, col_fn(u, v, a, b))

    def disc(self, cx, cy, r, col_fn):
        for y in range(N):
            for x in range(N):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if d <= r:
                    self.put(x, y, col_fn(x, y, d))

    def rect(self, x0, y0, x1, y1, col_fn):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, col_fn(x, y))

    def finish(self, name, held=False):
        save_grid(self.px, N, "weapon_" + name)
        if held:
            # bản cầm tay 16px cho vũ khí dựng đứng (giữ đúng mật độ pixel của chef khi cầm):
            # thu nhỏ lưới màu (khối 2x2 lấy ô có màu), rồi viền + bóng lại ở 16px cho viền liền
            h = N // 2
            small = [[None] * h for _ in range(h)]
            for y in range(h):
                for x in range(h):
                    cells = [self.px[y * 2 + j][x * 2 + i] for j in (0, 1) for i in (0, 1)]
                    cells = [c for c in cells if c is not None]
                    if len(cells) >= 2:
                        small[y][x] = cells[0]
            save_grid(small, h, "weapon_" + name + "_held")


def save_grid(px, n, fname):
    if True:
        src = [row[:] for row in px]
        N = n
        img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        for y in range(N):
            for x in range(N):
                c = src[y][x]
                if c is None:
                    # viền: ô trống chạm hình (4 hướng)
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < N and 0 <= yy < N and src[yy][xx] is not None:
                            img.putpixel((x, y), OUTLINE + (255,))
                            break
                    continue
                # đổ bóng theo hướng sáng trên-trái
                up = y > 0 and x > 0 and src[y - 1][x - 1] is not None
                dn = y < N - 1 and x < N - 1 and src[y + 1][x + 1] is not None
                if not dn:
                    c = shade(c, 0.78)
                elif not up:
                    c = shade(c, 1.14)
                img.putpixel((x, y), tuple(c) + (255,))
        img.save(os.path.join(OUT, fname + ".png"))
        print("wrote " + fname)


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def wrap(u, a, b, light, dark):
    """Chuôi quấn dây: ô trám xen kẽ."""
    return light if int(u * 1.2) % 2 == 0 else dark


# ------------------------------------------------------------------ vũ khí
def katana():
    c = Canvas()
    curve = lambda u: 0.006 * max(0.0, u - 14) ** 2 * -1.0
    c.band(3, 13.5, lambda u: (1.4, 1.4), lambda u, v, a, b: wrap(u, a, b, (60, 50, 70), (180, 40, 48)))
    c.band(2.2, 3.2, lambda u: (1.6, 1.6), lambda *_: GOLD)                       # đốc chuôi
    c.band(13.5, 15.2, lambda u: (3.6, 3.6), lambda *_: GOLD)                     # tsuba
    def blade_w(u):
        t = (u - 15) / 27.0
        w = 1.9 * (1.0 - t * 0.35)
        return (w, w)
    def blade_c(u, v, a, b):
        if u > 40.5 and v > 0.2:
            return None if u > 41.5 else STEEL_L
        if v > b - 0.9:
            return STEEL_L          # lưỡi sắc sáng
        if v < -a + 0.9:
            return STEEL_D          # sống dao
        return STEEL
    c.band(15.2, 42, blade_w, blade_c, curve)
    c.finish("sushi")


def dadao():
    c = Canvas()
    c.band(2, 19, lambda u: (1.0, 1.0), lambda u, v, a, b: WOOD if v < 0.4 else WOOD_D)   # cán dài
    c.band(1.2, 2.4, lambda u: (1.5, 1.5), lambda *_: GOLD)
    c.band(18, 20.5, lambda u: (2.0, 2.0), lambda *_: GOLD)                                 # khâu đồng
    def blade_w(u):
        t = (u - 20.5) / 21.0
        bulge = 4.5 + 4.0 * math.sin(min(1.0, t) * math.pi * 0.85)
        return (2.2, bulge)
    def blade_c(u, v, a, b):
        if u > 40 and v > b - (u - 40) * 3:
            return None
        if v > b - 1.0:
            return STEEL_L
        if v < -a + 0.8:
            return STEEL_D
        if 0.5 < v < 1.6 and 23 < u < 26:
            return IRON                     # lỗ treo trên lưỡi
        return STEEL
    c.band(20.5, 42, blade_w, blade_c)
    # tua đỏ rủ xuống từ khâu đồng
    for i, (x, y) in enumerate([(14, 18), (14, 19), (13, 20), (14, 20), (13, 21), (12, 22), (13, 22)]):
        c.put(x, y, RED if i % 3 else shade(RED, 1.2))
    c.finish("cleaver")


def spice_jar():
    c = Canvas()
    glow = (255, 150, 60)
    def body(x, y, d):
        if y < 15:
            return (190, 220, 230)                         # thuỷ tinh trống phía trên
        if d > 8.0:
            return (170, 200, 214)
        k = (x * 7 + y * 13) % 11
        return (255, 214, 120) if k == 0 else (glow if k % 3 else (230, 90, 50))
    c.disc(16, 20, 9.0, body)
    c.rect(13, 7, 18, 11, lambda x, y: (190, 220, 230))     # cổ bình
    c.rect(12, 4, 19, 7, lambda x, y: WOOD if y > 4 else shade(WOOD, 1.2))   # nút bần
    c.rect(9, 21, 22, 23, lambda x, y: (238, 222, 186))     # nhãn giấy
    for x in (12, 15, 18):
        c.put(x, 22, RED)                                   # chữ trên nhãn
    c.put(10, 16, (250, 252, 255)); c.put(11, 15, (250, 252, 255))           # ánh thuỷ tinh
    c.rect(21, 2, 22, 3, lambda x, y: (255, 200, 110))      # hạt gia vị bay lên
    c.finish("shaker", held=True)


def skewer():
    c = Canvas()
    c.band(2, 38, lambda u: (0.75, 0.75), lambda u, v, a, b: (214, 176, 120))   # que tre
    c.band(37, 42, lambda u: (0.75 * (42 - u) / 5 + 0.2, 0.75 * (42 - u) / 5 + 0.2), lambda *_: STEEL_L)
    def chunk(u0, u1, w, col, dark):
        c.band(u0, u1, lambda u: (w, w), lambda u, v, a, b: col if v < 0.8 else dark)
    chunk(11, 16, 3.2, (176, 96, 60), (120, 60, 40))     # thịt
    chunk(18, 22, 2.8, (230, 70, 50), (160, 40, 36))     # ớt chuông
    chunk(24, 29, 3.4, (236, 220, 190), (190, 160, 130)) # nấm
    chunk(31, 35, 2.8, (120, 190, 70), (70, 130, 50))    # hành xanh
    c.finish("spear")


def pan():
    c = Canvas()
    c.band(2, 18, lambda u: (1.3, 1.3), lambda u, v, a, b: WOOD if u < 13 else IRON)
    def body(x, y, d):
        if d > 8.0:
            return IRON_L
        if d > 7.0:
            return IRON
        return (40, 40, 50) if (x + y) % 7 else (60, 60, 72)
    c.disc(21, 11, 9.0, body)
    c.disc(19, 9, 2.0, lambda *_: (255, 250, 235))    # trứng
    c.disc(19, 9, 0.9, lambda *_: (255, 200, 60))
    c.finish("pan")


def ladle():
    c = Canvas()
    c.band(2, 26, lambda u: (0.9, 0.9), lambda u, v, a, b: STEEL if v < 0.3 else STEEL_D)
    c.disc(23, 9, 6.5, lambda x, y, d: STEEL_D if d > 5.5 else ((230, 150, 70) if (x * 3 + y) % 5 else (255, 210, 120)))
    c.finish("ladle")


def blowtorch():
    c = Canvas()
    c.rect(8, 14, 15, 28, lambda x, y: RED if x > 9 else shade(RED, 1.25))     # bình gas
    c.rect(9, 12, 14, 13, lambda x, y: GOLD)
    c.rect(11, 9, 12, 11, lambda x, y: STEEL)
    c.rect(12, 8, 22, 9, lambda x, y: STEEL if y == 8 else STEEL_D)            # vòi
    c.rect(15, 14, 17, 16, lambda x, y: (40, 40, 50))                          # van
    flame = [(23, 7, (120, 200, 255)), (23, 8, (120, 200, 255)), (24, 7, (170, 230, 255)), (24, 8, (90, 160, 255)),
             (25, 7, (255, 255, 255)), (25, 8, (170, 230, 255)), (26, 7, (255, 220, 120)), (26, 8, (255, 160, 60)),
             (27, 7, (255, 160, 60)), (27, 6, (255, 220, 120)), (28, 6, (255, 140, 50)), (26, 9, (255, 140, 50))]
    for x, y, col in flame:
        c.put(x, y, col)
    c.finish("blowtorch", held=True)


def pepper_mill():
    c = Canvas()
    def mill(x, y):
        return WOOD if (x + y // 3) % 4 else shade(WOOD, 1.15)
    c.rect(12, 9, 19, 25, mill)
    c.rect(11, 12, 20, 14, lambda x, y: WOOD_D)
    c.rect(11, 22, 20, 26, lambda x, y: WOOD_D if y < 26 else STEEL_D)
    c.rect(14, 6, 17, 8, lambda x, y: GOLD)
    c.disc(15.5, 4.5, 1.6, lambda *_: GOLD)                                    # núm vặn
    c.rect(9, 28, 10, 29, lambda x, y: (40, 30, 30))                          # hạt tiêu rơi
    c.rect(21, 28, 22, 29, lambda x, y: (40, 30, 30))
    c.finish("pepper_mill", held=True)


def whisk():
    c = Canvas()
    c.band(2, 15, lambda u: (1.2, 1.2), lambda u, v, a, b: (60, 60, 70) if u < 13 else STEEL)
    for k, w in ((0, 5.0), (1, 3.0), (2, 1.0)):
        for y in range(N):
            for x in range(N):
                u, v = Canvas.uv(x, y)
                if 15 <= u <= 40:
                    t = (u - 15) / 25.0
                    half = w * math.sin(t * math.pi) * 1.25 + 0.3
                    if abs(abs(v) - half) < 0.55:
                        c.put(x, y, STEEL_L if k % 2 == 0 else STEEL)
    c.finish("whisk")


def rolling_pin():
    c = Canvas()
    c.band(3, 9, lambda u: (1.2, 1.2), lambda *_: WOOD_D)
    c.band(9, 33, lambda u: (3.2, 3.2), lambda u, v, a, b: shade(WOOD, 1.2) if v < -1.6 else (WOOD if v < 1.6 else WOOD_D))
    c.band(33, 40, lambda u: (1.2, 1.2), lambda *_: WOOD_D)
    for u_mark in (14, 21, 28):
        for y in range(N):
            for x in range(N):
                u, v = Canvas.uv(x, y)
                if abs(u - u_mark) < 0.5 and abs(v) < 3.2:
                    c.put(x, y, (236, 230, 220))   # bột mì dính
    c.finish("rolling_pin")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for f in (dadao, katana, spice_jar, skewer, pan, ladle, blowtorch, pepper_mill, whisk, rolling_pin):
        f()
