"""Vẽ lều bộ lạc nhìn từ trên xuống (góc camera cao) cho làng, 4 mùa: assets/world/village/sprites/<id>_<mùa>.png

Chạy:  python tools/gen_village.py      (rồi Godot --headless --import)
Vẽ tay bằng hình khối (không AI): mái nhìn từ trên, thấy một dải tường + cửa phía trước.
Một lượt chung: đổ bóng (sáng trên-trái) + viền nâu đậm 1px. Mật độ = chef (0.045 m/px), không phóng to.

  kitchen = lều da tròn, lỗ khói có cọc chéo, bếp lửa nồi đất trước cửa
  forge   = lều chữ A mái da, gian trước mở: đe đá + hố than hồng
  pantry  = chòi mái rơm hình nón, tường đất, giỏ + chum
  market  = mái vải sọc trên 4 cọc, thảm hàng phía dưới
Mùa: spring (hoa, cánh hoa), summer (cỏ xanh), autumn (lá rơi trên mái, cỏ úa), winter (tuyết phủ mái).
"""
import math
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "sprites", "village")
W = H = 96
OUTLINE = (46, 28, 22)
SEASONS = ("spring", "summer", "autumn", "winter")

GROUND = {"spring": (128, 178, 92), "summer": (104, 156, 68), "autumn": (176, 146, 78), "winter": (226, 232, 240)}
HIDE = (200, 162, 112)
HIDE_D = (156, 118, 78)
WOOD = (130, 86, 52)
WOOD_D = (92, 58, 36)
STRAW = (214, 178, 98)
STRAW_D = (170, 132, 66)
MUD = (168, 120, 82)
SNOW = (242, 246, 252)
SNOW_D = (200, 212, 228)


def h(x, y, k=0):
    return (x * 73856093 ^ y * 19349663 ^ k * 83492791) & 0xFFFF


class Pic:
    def __init__(self):
        self.c = [[None] * W for _ in range(H)]
        self.roof = [[False] * W for _ in range(H)]

    def put(self, x, y, col, roof=False):
        x, y = int(x), int(y)
        if 0 <= x < W and 0 <= y < H and col is not None:
            self.c[y][x] = col
            self.roof[y][x] = roof

    def ellipse(self, cx, cy, rx, ry, fn, roof=False):
        for y in range(H):
            for x in range(W):
                dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                d = dx * dx + dy * dy
                if d <= 1.0:
                    self.put(x, y, fn(x, y, math.sqrt(d), math.atan2(dy, dx)), roof)

    def poly(self, pts, fn, roof=False):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                if inside(pts, x + 0.5, y + 0.5):
                    self.put(x, y, fn(x, y), roof)

    def rect(self, x0, y0, x1, y1, fn, roof=False):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, fn(x, y), roof)

    def line(self, x0, y0, x1, y1, col, roof=False):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / n
            self.put(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col, roof)

    def save(self, name):
        src = self.c
        img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for y in range(H):
            for x in range(W):
                col = src[y][x]
                if col is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < W and 0 <= yy < H and src[yy][xx] is not None:
                            img.putpixel((x, y), OUTLINE + (255,))
                            break
                    continue
                up = y > 0 and x > 0 and src[y - 1][x - 1] is not None
                dn = y < H - 1 and x < W - 1 and src[y + 1][x + 1] is not None
                if not dn:
                    col = shade(col, 0.8)
                elif not up:
                    col = shade(col, 1.12)
                img.putpixel((x, y), tuple(col) + (255,))
        img.save(os.path.join(OUT, name + ".png"))
        print("wrote", name)


def inside(pts, x, y):
    ok = False
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
            ok = not ok
        j = i
    return ok


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


# ------------------------------------------------------------------ nền + mùa
def ground(p, season, cy=84, rx=42, ry=10):
    g = GROUND[season]
    p.ellipse(48, cy, rx, ry, lambda x, y, d, a: shade(g, 0.92) if h(x, y) % 7 == 0 else g)


def season_dress(p, season, base_y=84):
    if season == "winter":
        # tuyết phủ phần trên của mái (mặt hứng tuyết), mép dưới loang lổ
        for y in range(H):
            for x in range(W):
                if p.roof[y][x]:
                    # tìm mép trên của mái ở cột này để phủ dày từ trên xuống
                    top = next(yy for yy in range(H) if p.roof[yy][x])
                    depth = y - top
                    if depth < 9 + h(x, 0, 3) % 5:
                        p.c[y][x] = SNOW if depth < 6 else SNOW_D
        for x in range(10, 86, 3):
            if h(x, 1) % 3 == 0:
                p.put(x, base_y - 1, SNOW)
    elif season == "autumn":
        leaves = [(214, 112, 46), (190, 70, 40), (232, 170, 60)]
        for y in range(H):
            for x in range(W):
                if p.roof[y][x] and h(x, y, 5) % 23 == 0:
                    col = leaves[h(x, y, 6) % 3]
                    p.put(x, y, col, True)
                    p.put(x + 1, y, col, True)
        for x, y in ((14, 86), (78, 82), (22, 80)):
            p.ellipse(x, y, 3, 2, lambda *_: (214, 112, 46))        # bí ngô / đống lá
    elif season == "spring":
        for i in range(14):
            x = 10 + h(i, 2) % 76
            y = base_y - 6 + h(i, 3) % 12
            if p.c[y][x] == GROUND["spring"] or p.c[y][x] == shade(GROUND["spring"], 0.92):
                p.put(x, y, (250, 170, 200) if i % 2 else (255, 250, 236))
        for y in range(H):
            for x in range(W):
                if p.roof[y][x] and h(x, y, 8) % 61 == 0:
                    p.put(x, y, (250, 186, 210), True)              # cánh hoa đậu trên mái
    else:
        for i in range(10):
            x = 10 + h(i, 4) % 76
            y = base_y - 4 + h(i, 5) % 8
            if p.c[y][x] is not None and not p.roof[y][x]:
                p.put(x, y, (70, 120, 46))
                p.put(x, y - 1, (90, 146, 58))                       # khóm cỏ


def campfire(p, cx, cy):
    p.ellipse(cx, cy, 6, 3, lambda x, y, d, a: (132, 128, 124) if d > 0.6 else (60, 40, 30))
    p.poly([(cx - 3, cy), (cx + 3, cy), (cx, cy - 8)], lambda x, y: (255, 150, 50))
    p.poly([(cx - 1.5, cy), (cx + 1.5, cy), (cx, cy - 5)], lambda x, y: (255, 232, 120))


# ------------------------------------------------------------------ lều
def kitchen(season):
    p = Pic()
    ground(p, season)
    # tường da phía trước
    p.ellipse(48, 74, 33, 8, lambda *_: HIDE_D)
    p.rect(15, 60, 81, 74, lambda x, y: HIDE_D if (x // 6) % 2 else shade(HIDE_D, 1.06))
    p.rect(43, 63, 53, 77, lambda x, y: (52, 34, 26))                       # cửa tối
    p.poly([(53, 63), (58, 63), (53, 76)], lambda x, y: HIDE)               # vạt cửa vén lên
    # mái tròn nhìn từ trên, đường may toả từ lỗ khói
    def roof(x, y, d, a):
        seam = abs(((a + math.pi) / (math.pi / 6)) % 1.0 - 0.5) < 0.06 and d > 0.25
        if seam:
            return HIDE_D
        return shade(HIDE, 1.0 - d * 0.12)
    p.ellipse(48, 46, 37, 25, roof, True)
    p.ellipse(48, 46, 37, 25, lambda x, y, d, a: (174, 132, 88) if d > 0.92 else None, True)   # viền mái
    p.ellipse(48, 42, 6, 4, lambda *_: (60, 40, 30), True)                  # lỗ khói
    for x0, x1 in ((44, 38), (52, 58), (48, 49)):
        p.line(48, 42, x1, 30, WOOD)                                         # cọc chéo nhô lên
    for i, (x, y, r) in enumerate(((54, 24, 3), (58, 17, 4), (55, 10, 3))):
        p.ellipse(x, y, r, r * 0.8, lambda *_: (220, 220, 224))              # khói
    campfire(p, 76, 86)
    p.ellipse(76, 80, 3.5, 2.5, lambda *_: (150, 84, 52))                   # nồi đất
    season_dress(p, season)
    p.save("kitchen_" + season)


def forge(season):
    p = Pic()
    ground(p, season)
    # gian trước mở: tối, có đe đá + hố than
    p.rect(16, 60, 80, 78, lambda x, y: (58, 42, 34))
    p.ellipse(34, 74, 7, 3, lambda x, y, d, a: (255, 140, 50) if d < 0.5 else (200, 70, 40))   # hố than
    p.rect(52, 68, 64, 72, lambda x, y: (128, 128, 136))                    # đe đá
    p.rect(55, 73, 61, 78, lambda x, y: (96, 96, 104))
    for x in (17, 79):
        p.rect(x - 1, 58, x, 80, lambda *_: WOOD_D)                          # cột trước
    # mái chữ A: mặt sau (trên đỉnh, tối) + mặt trước (lớn, sáng), đường khâu dọc
    p.poly([(24, 34), (72, 34), (66, 22), (30, 22)], lambda x, y: HIDE_D, True)
    p.poly([(12, 62), (84, 62), (74, 34), (22, 34)],
           lambda x, y: HIDE_D if x % 9 == 0 else shade(HIDE, 0.94 + (y - 34) * 0.004), True)
    p.line(22, 34, 74, 34, WOOD_D, True)                                     # sống mái
    for x in (22, 74):
        p.line(x - 4, 26, x + 4, 40, WOOD)
        p.line(x + 4, 26, x - 4, 40, WOOD)                                   # cọc chéo hai đầu
    p.rect(82, 66, 86, 82, lambda x, y: WOOD if y % 4 else WOOD_D)           # giá dụng cụ
    season_dress(p, season)
    p.save("forge_" + season)


def pantry(season):
    p = Pic()
    ground(p, season)
    p.ellipse(48, 74, 28, 7, lambda *_: MUD)
    p.rect(20, 60, 76, 74, lambda x, y: shade(MUD, 0.94) if h(x, y, 9) % 5 == 0 else MUD)
    p.rect(44, 63, 52, 76, lambda x, y: (52, 34, 26))
    # mái rơm hình nón: nét rơm toả ra, mép tua rua
    def thatch(x, y, d, a):
        stroke = h(int((a + 4) * 20), int(d * 9), 2) % 3 == 0
        col = STRAW_D if stroke else STRAW
        return shade(col, 1.06 - d * 0.14)
    p.ellipse(48, 46, 38, 24, thatch, True)
    for x in range(12, 85, 3):
        p.put(x, 46 + int(24 * math.sqrt(max(0, 1 - ((x - 48) / 38) ** 2))) + (x % 2), STRAW_D, True)
    p.ellipse(48, 30, 4, 3, lambda *_: STRAW_D, True)                        # chóp buộc
    for x, col in ((24, (150, 84, 52)), (70, (182, 140, 80)), (78, (150, 84, 52))):
        p.ellipse(x, 80, 4, 3.5, lambda *_: col)                             # chum + giỏ
    season_dress(p, season)
    p.save("pantry_" + season)


def market(season):
    p = Pic()
    ground(p, season)
    p.rect(18, 70, 78, 86, lambda x, y: (176, 64, 52) if (x + y) % 8 < 4 else (150, 48, 40))  # thảm
    for x, col in ((28, (232, 120, 50)), (44, (120, 170, 70)), (60, (200, 60, 60)), (72, (236, 200, 90))):
        p.ellipse(x, 78, 4, 3, lambda *_: col)                               # rổ hàng
    for x in (16, 80):
        p.rect(x, 56, x + 1, 86, lambda *_: WOOD)                            # cọc trước
    # mái vải sọc nhìn từ trên, mép trước hình vỏ sò
    stripe = [(232, 214, 176), (92, 150, 140)]
    p.poly([(12, 58), (84, 58), (78, 26), (18, 26)], lambda x, y: stripe[(x // 6) % 2], True)
    for x in range(12, 85):
        if (x // 6) % 2 == 0 or x % 6 in (1, 2, 3, 4):
            yy = 58 + (2 if x % 6 in (2, 3) else 1)
            p.put(x, yy, stripe[(x // 6) % 2], True)
    for x in (24, 40, 56, 72):
        p.line(x, 60, x, 64, (230, 200, 120))                                # tua lông chim
    season_dress(p, season)
    p.save("market_" + season)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for s in SEASONS:
        for f in (kitchen, forge, pantry, market):
            f(s)
