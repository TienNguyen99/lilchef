"""Sinh sprite pixel art cho Lilchef (chạy lại khi muốn chỉnh hình).

Cần Pillow:  python -m pip install pillow
Chạy:        python tools/gen_sprites.py
Kết quả ghi vào assets/sprites/.
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
os.makedirs(OUT, exist_ok=True)

OUTLINE = (24, 16, 28, 255)


def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), c)


def rect(img, x0, y0, x1, y1, c):
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            px(img, x, y, c)


def disc(img, cx, cy, r, c):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 0.5:
                px(img, x, y, c)


def ellipse(img, cx, cy, rx, ry, c):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                px(img, x, y, c)


def line(img, x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / max(n, 1)
        px(img, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)


def outline(frame):
    """Viền tối 1px quanh mọi pixel có màu — kiểu pixel art cổ điển."""
    src = frame.copy()
    w, h = src.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 0 \
                        and src.getpixel((nx, ny)) != OUTLINE:
                    frame.putpixel((x, y), OUTLINE)
                    break
    return frame


def sheet(frames_rows, fw, fh):
    cols = max(len(r) for r in frames_rows)
    img = Image.new("RGBA", (cols * fw, len(frames_rows) * fh), (0, 0, 0, 0))
    for ry, row in enumerate(frames_rows):
        for cx, fr in enumerate(row):
            img.paste(fr, (cx * fw, ry * fh))
    return img


# ---------------------------------------------------------------- CHEF
SKIN = (246, 200, 160, 255)
SKIN_D = (214, 156, 118, 255)
HAIR = (120, 62, 40, 255)
WHITE = (244, 242, 236, 255)
WHITE_D = (196, 196, 206, 255)
RED = (214, 52, 60, 255)
RED_D = (150, 30, 44, 255)
PANTS = (52, 50, 78, 255)
SHOE = (90, 52, 38, 255)
STEEL = (210, 222, 236, 255)
STEEL_D = (130, 144, 168, 255)
WOOD = (130, 80, 48, 255)


def chef(bob=0, leg=0.0, arm_ang=-30, knife=True, lean=0, squash=0, roll=None, hurt=False):
    f = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    if roll is not None:
        # Cuộn tròn khi lăn né
        cx, cy = 16, 24
        disc(f, cx, cy, 6, WHITE)
        a = roll
        for i in range(3):
            ang = a + i * 2.1
            disc(f, cx + math.cos(ang) * 3, cy + math.sin(ang) * 3, 2, [RED, SKIN, WHITE_D][i])
        return outline(f)
    y = bob + squash
    x = lean
    # chân
    l1 = round(math.sin(leg) * 2)
    l2 = -l1
    rect(f, 13 + l1 + x, 25, 14 + l1 + x, 29, PANTS)
    rect(f, 17 + l2 + x, 25, 18 + l2 + x, 29, PANTS)
    rect(f, 13 + l1 + x, 30, 15 + l1 + x, 31, SHOE)
    rect(f, 17 + l2 + x, 30, 19 + l2 + x, 31, SHOE)
    # thân áo bếp
    rect(f, 11 + x, 17 + y, 20 + x, 25, WHITE)
    rect(f, 11 + x, 23 + y, 20 + x, 25, WHITE_D)
    px(f, 16 + x, 20 + y, WHITE_D)
    px(f, 16 + x, 22 + y, WHITE_D)
    # khăn quàng đỏ
    rect(f, 12 + x, 16 + y, 19 + x, 17 + y, RED)
    rect(f, 11 + x, 18 + y, 12 + x, 20 + y, RED_D)
    # đầu
    rect(f, 12 + x, 10 + y, 19 + x, 15 + y, SKIN)
    rect(f, 12 + x, 15 + y, 19 + x, 15 + y, SKIN_D)
    rect(f, 11 + x, 10 + y, 12 + x, 13 + y, HAIR)
    eye = (90, 40, 40, 255) if hurt else (30, 24, 40, 255)
    if hurt:
        line(f, 16 + x, 12 + y, 17 + x, 13 + y, eye)
        line(f, 17 + x, 12 + y, 16 + x, 13 + y, eye)
    else:
        rect(f, 17 + x, 12 + y, 17 + x, 13 + y, eye)
    px(f, 18 + x, 14 + y, (230, 120, 120, 255))
    # mũ đầu bếp (toque)
    rect(f, 11 + x, 8 + y, 20 + x, 9 + y, WHITE_D)
    disc(f, 13 + x, 5 + y, 2.6, WHITE)
    disc(f, 18 + x, 5 + y, 2.6, WHITE)
    disc(f, 15.5 + x, 3.5 + y, 3, WHITE)
    rect(f, 12 + x, 5 + y, 19 + x, 8 + y, WHITE)
    # tay + dao phay
    sx, sy = 19 + x, 19 + y
    a = math.radians(arm_ang)
    hx, hy = sx + math.cos(a) * 4, sy + math.sin(a) * 4
    line(f, sx, sy, hx, hy, WHITE)
    px(f, round(hx), round(hy), SKIN)
    if knife:
        kx, ky = hx + math.cos(a) * 9, hy + math.sin(a) * 9
        line(f, hx, hy, hx + math.cos(a) * 2, hy + math.sin(a) * 2, WOOD)
        bx, by = hx + math.cos(a) * 2, hy + math.sin(a) * 2
        nx, ny = -math.sin(a), math.cos(a)
        for t in range(0, 3):
            line(f, bx + nx * t, by + ny * t, kx + nx * t, ky + ny * t, STEEL if t < 2 else STEEL_D)
    return outline(f)


def build_chef():
    idle = [chef(bob=b, arm_ang=40) for b in (0, 0, 1, 1)]
    run = [chef(bob=(i % 2), leg=i * math.pi / 3, arm_ang=60 + 15 * math.sin(i), lean=1) for i in range(6)]
    # combo 3 nhát: vung lên -> chém xuống
    atk1 = [chef(arm_ang=a, lean=l) for a, l in ((-110, -1), (-60, 0), (10, 1), (60, 2), (70, 1), (60, 0))]
    atk2 = [chef(arm_ang=a, lean=l) for a, l in ((80, 1), (40, 1), (-20, 2), (-80, 2), (-90, 1), (-60, 0))]
    atk3 = [chef(arm_ang=a, lean=l, squash=s) for a, l, s in
            ((-150, -2, 1), (-170, -2, 2), (-90, 0, 0), (0, 2, 0), (80, 3, 1), (90, 2, 1))]
    roll = [chef(roll=i * math.pi / 3) for i in range(6)]
    hurt = [chef(hurt=True, lean=-2, arm_ang=120), chef(hurt=True, lean=-1, arm_ang=110)]
    img = sheet([idle, run, atk1, atk2, atk3, roll, hurt], 32, 32)
    img.save(os.path.join(OUT, "chef.png"))


# ---------------------------------------------------------- BLAST CHERRY
CH = (220, 30, 54, 255)
CH_L = (255, 110, 120, 255)
CH_D = (140, 14, 40, 255)
STEM = (70, 140, 60, 255)
LEAF = (110, 190, 80, 255)
FUSE = (255, 210, 80, 255)


def cherry(bob=0, swell=0.0, glow=0.0, hurt=False, angry=True):
    f = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    r = 6 + swell
    y = 22 - bob
    c = tuple(int(CH[i] + (255 - CH[i]) * glow) for i in range(3)) + (255,)
    cl = tuple(int(CH_L[i] + (255 - CH_L[i]) * glow) for i in range(3)) + (255,)
    # cuống (cũng là ngòi nổ!)
    line(f, 11, y - r + 1, 16, 7 - bob, STEM)
    line(f, 21, y - r + 2, 16, 7 - bob, STEM)
    ellipse(f, 19, 6 - bob, 3, 1.5, LEAF)
    disc(f, 21, y + 1, r, CH_D)
    disc(f, 21, y, r - 0.5, c)
    disc(f, 11, y + 1, r, CH_D)
    disc(f, 11, y, r - 0.5, c)
    disc(f, 9, y - 3, 1.5, cl)
    disc(f, 19, y - 3, 1.5, cl)
    if glow > 0.3:
        disc(f, 16, 5 - bob, 1.5 + glow, FUSE)
        px(f, 16, 3 - bob, (255, 255, 220, 255))
    # mắt cáu kỉnh
    if hurt:
        line(f, 9, y - 1, 11, y + 1, OUTLINE)
        line(f, 11, y - 1, 9, y + 1, OUTLINE)
        line(f, 21, y - 1, 23, y + 1, OUTLINE)
        line(f, 23, y - 1, 21, y + 1, OUTLINE)
    else:
        for ex in (10, 21):
            rect(f, ex, y - 1, ex + 2, y + 1, WHITE)
            rect(f, ex + 1, y, ex + 2, y + 1, OUTLINE)
            if angry:
                line(f, ex - 1, y - 3, ex + 2, y - 2, OUTLINE)
        line(f, 14, y + 4, 18, y + 4, OUTLINE)
    return outline(f)


def build_cherry():
    idle = [cherry(bob=b) for b in (0, 1, 1, 0)]
    hop = [cherry(bob=b) for b in (0, 2, 4, 2)]
    fuse = [cherry(swell=s, glow=g) for s, g in ((0.5, 0.2), (1, 0.45), (1.5, 0.7), (2, 0.95))]
    hurt = [cherry(hurt=True), cherry(hurt=True, bob=1)]
    sheet([idle, hop, fuse, hurt], 32, 32).save(os.path.join(OUT, "blast_cherry.png"))


# ---------------------------------------------------------- LIGHTNING CORN
CORN = (250, 210, 60, 255)
CORN_D = (210, 150, 30, 255)
HUSK = (90, 170, 70, 255)
HUSK_D = (50, 110, 50, 255)
ZAP = (150, 240, 255, 255)


def corn(bob=0, charge=0.0, fire=False, hurt=False):
    f = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    y = -bob
    ellipse(f, 16, 15 + y, 6, 11, CORN_D)
    # hạt bắp, sáng lên khi tích điện
    for ky in range(6 + y, 26 + y, 2):
        for kx in range(11, 22, 2):
            if ((kx - 16) / 6) ** 2 + ((ky - 15 - y) / 11) ** 2 <= 0.8:
                k = CORN
                if charge > 0 and ((kx + ky) % 4 == 0 or charge > 0.6):
                    t = min(1.0, charge)
                    k = tuple(int(CORN[i] + (ZAP[i] - CORN[i]) * t) for i in range(3)) + (255,)
                rect(f, kx, ky, kx + 1, ky, k)
    # vỏ lá
    for side in (-1, 1):
        for i in range(10):
            xx = 16 + side * (4 + i * 0.5)
            line(f, 16 + side * 2, 29, xx, 29 - i * 1.6 + y * 0.5, HUSK if i % 3 else HUSK_D)
    # râu bắp (tia lửa điện khi bắn)
    tip = ZAP if (charge > 0.5 or fire) else (230, 200, 140, 255)
    line(f, 16, 4 + y, 13, 0 + y, tip)
    line(f, 16, 4 + y, 19, 1 + y, tip)
    # mặt
    if hurt:
        line(f, 12, 13 + y, 14, 15 + y, OUTLINE)
        line(f, 14, 13 + y, 12, 15 + y, OUTLINE)
        line(f, 18, 13 + y, 20, 15 + y, OUTLINE)
        line(f, 20, 13 + y, 18, 15 + y, OUTLINE)
    else:
        rect(f, 12, 13 + y, 14, 15 + y, WHITE)
        rect(f, 18, 13 + y, 20, 15 + y, WHITE)
        rect(f, 13, 14 + y, 14, 15 + y, OUTLINE)
        rect(f, 19, 14 + y, 20, 15 + y, OUTLINE)
        if fire:
            ellipse(f, 16, 19 + y, 2, 2, OUTLINE)
        else:
            line(f, 14, 19 + y, 18, 19 + y, OUTLINE)
    if fire or charge > 0.7:
        for (ax, ay, bx, by) in ((4, 8, 8, 12), (8, 12, 5, 15), (28, 9, 24, 13), (24, 13, 27, 17)):
            line(f, ax, ay + y, bx, by + y, ZAP)
    return outline(f)


def build_corn():
    idle = [corn(bob=b) for b in (0, 1, 1, 0)]
    charge = [corn(charge=c) for c in (0.25, 0.5, 0.75, 1.0)]
    fire = [corn(fire=True, charge=1.0), corn(fire=True, bob=1, charge=0.6)]
    hurt = [corn(hurt=True), corn(hurt=True, bob=1)]
    sheet([idle, charge, fire, hurt], 32, 32).save(os.path.join(OUT, "lightning_corn.png"))


# ---------------------------------------------------------- ICONS 16x16
def icon_cherry():
    f = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    line(f, 5, 9, 8, 2, STEM)
    line(f, 11, 9, 8, 2, STEM)
    ellipse(f, 10, 2, 2, 1, LEAF)
    disc(f, 5, 11, 3, CH)
    disc(f, 11, 11, 3, CH)
    px(f, 4, 10, CH_L)
    px(f, 10, 10, CH_L)
    return outline(f)


def icon_corn():
    f = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    ellipse(f, 8, 7, 3, 6, CORN)
    for ky in range(3, 12, 2):
        line(f, 6, ky, 10, ky, CORN_D)
    line(f, 8, 14, 3, 6, HUSK)
    line(f, 8, 14, 13, 6, HUSK)
    line(f, 8, 1, 6, 0, ZAP)
    return outline(f)


def icon_tart():
    """Bánh tart anh đào nổ — món đã nấu."""
    f = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    ellipse(f, 8, 11, 7, 3, (200, 140, 70, 255))
    ellipse(f, 8, 10, 6, 2, (240, 190, 110, 255))
    for cx in (5, 8, 11):
        disc(f, cx, 8, 2, CH)
        px(f, cx - 1, 7, CH_L)
    px(f, 8, 4, FUSE)
    px(f, 9, 3, (255, 255, 200, 255))
    return outline(f)


def icon_popcorn():
    """Bỏng ngô sấm sét — món đã nấu."""
    f = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rect(f, 4, 8, 11, 14, (220, 60, 70, 255))
    for x in (5, 8, 11):
        rect(f, x - 1, 8, x - 1, 14, WHITE)
    for (cx, cy) in ((5, 6), (8, 5), (11, 6), (6, 3), (10, 3)):
        disc(f, cx, cy, 1.6, (255, 240, 200, 255))
    line(f, 12, 1, 14, 3, ZAP)
    line(f, 14, 3, 12, 5, ZAP)
    return outline(f)


def icon_stew():
    """Lẩu sấm nổ — món kết hợp."""
    f = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    ellipse(f, 8, 11, 7, 4, (80, 70, 90, 255))
    ellipse(f, 8, 9, 6, 2, (240, 120, 60, 255))
    disc(f, 6, 9, 1.5, CH)
    rect(f, 9, 8, 11, 9, CORN)
    line(f, 4, 4, 6, 2, (220, 220, 220, 200))
    line(f, 10, 4, 12, 2, (220, 220, 220, 200))
    return outline(f)


def build_icons():
    icons = [icon_cherry(), icon_corn(), icon_tart(), icon_popcorn(), icon_stew()]
    names = ["blast_cherry", "lightning_corn", "cherry_tart", "thunder_popcorn", "storm_stew"]
    for im, n in zip(icons, names):
        im.save(os.path.join(OUT, f"icon_{n}.png"))


def build_misc():
    # bóng tròn dưới chân (dùng cho Decal)
    s = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - 15.5, y - 15.5) / 15.5
            if d < 1:
                s.putpixel((x, y), (0, 0, 0, int(200 * (1 - d) ** 0.7)))
    s.save(os.path.join(OUT, "blob_shadow.png"))
    # trái tim máu (HUD)
    h = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    disc(h, 5, 6, 3.5, RED)
    disc(h, 10, 6, 3.5, RED)
    for yy in range(7, 15):
        w = 8 - (yy - 7)
        rect(h, 8 - w + 0, yy, 7 + w, yy, RED)
    px(h, 4, 4, (255, 170, 170, 255))
    outline(h).save(os.path.join(OUT, "heart.png"))
    he = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    disc(he, 5, 6, 3.5, (60, 40, 50, 255))
    disc(he, 10, 6, 3.5, (60, 40, 50, 255))
    for yy in range(7, 15):
        w = 8 - (yy - 7)
        rect(he, 8 - w, yy, 7 + w, yy, (60, 40, 50, 255))
    outline(he).save(os.path.join(OUT, "heart_empty.png"))
    # nồi nấu
    p = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    for i, (lx, ly) in enumerate(((8, 31), (16, 31), (24, 31))):
        line(p, 16, 14, lx, ly, WOOD)
    ellipse(p, 16, 20, 10, 6, (60, 60, 72, 255))
    ellipse(p, 16, 17, 9, 3, (90, 90, 104, 255))
    ellipse(p, 16, 17, 7, 2, (230, 120, 50, 255))
    rect(p, 5, 18, 6, 19, (60, 60, 72, 255))
    rect(p, 26, 18, 27, 19, (60, 60, 72, 255))
    outline(p).save(os.path.join(OUT, "cooking_pot.png"))


# ------------------------------------------------------------- FIRE CHILI
# Vẽ theo .claude/skills/pixel-art (ramp lệch sắc, sáng trên-trái, cel shading, viền chọn lọc).
import pixel as P

CHI_R = P.ramp((214, 40, 34))          # thân ớt
HOT_R = P.ramp((255, 140, 40))         # thân khi tích lửa
STEM_R = P.ramp((84, 160, 60))
FLAME_R = P.ramp((255, 196, 64))


def _tube(f, pts, rmp):
    """Thân cong: hợp các đĩa dọc đường cong; mỗi pixel tô theo đĩa 'sâu' nhất -> khối liền, không đường nối."""
    light = (-0.6, -0.8)
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    for y in range(int(min(ys) - 8), int(max(ys) + 8)):
        for x in range(int(min(xs) - 8), int(max(xs) + 8)):
            best = None
            for (cx, cy, r) in pts:
                nx, ny = (x + 0.5 - cx) / r, (y + 0.5 - cy) / r
                d = nx * nx + ny * ny
                if d <= 1.0 and (best is None or d < best[0]):
                    best = (d, nx, ny)
            if best is None:
                continue
            d, nx, ny = best
            nz = (1.0 - d) ** 0.5
            lum = nx * light[0] * 0.8 + ny * light[1] * 0.35 + nz * 0.55
            c = rmp[4] if lum > 0.85 else rmp[3] if lum > 0.6 else rmp[2] if lum > 0.2 else rmp[1] if lum > -0.25 else rmp[0]
            P.put(f, x, y, c)


def chili(bob=0, lean=0, puff=0.0, hurt=False):
    """Ớt cong: đầu tròn to, đuôi nhọn cong sang trái; puff = phồng má tích lửa (0..1)."""
    f = P.blank(32, 32)
    y0 = 10 - bob
    pts = []
    for t in range(14):
        k = t / 13
        cx = 16 + lean + math.sin(k * 2.6) * 3.5 - k * 3
        cy = y0 + k * 17
        r = 6.2 - k * 4.9 + puff * (1 - k) * 1.3
        pts.append((cx, cy, max(r, 0.9)))
    rmp = CHI_R if puff < 0.55 else [CHI_R[i] if puff < 0.8 else HOT_R[i] for i in range(5)]
    _tube(f, pts, rmp)
    P.clean(f)
    # cuống: mũ lá + cọng
    for x in range(12, 21):
        P.put(f, x + lean, y0 - 5, STEM_R[2] if x < 17 else STEM_R[1])
    for x in range(13, 20):
        P.put(f, x + lean, y0 - 6, STEM_R[3])
    P.put(f, 16 + lean, y0 - 7, STEM_R[2])
    P.put(f, 17 + lean, y0 - 8, STEM_R[2])
    P.put(f, 18 + lean, y0 - 9, STEM_R[1])
    # mặt
    ex = 13 + lean
    ey = y0
    if hurt:
        for dx in (0, 5):
            P.put(f, ex + dx, ey, P.OUTLINE); P.put(f, ex + dx + 1, ey + 1, P.OUTLINE)
            P.put(f, ex + dx + 1, ey, P.OUTLINE); P.put(f, ex + dx, ey + 1, P.OUTLINE)
    else:
        for dx in (0, 5):
            for yy in range(2):
                for xx in range(2):
                    P.put(f, ex + dx + xx, ey + yy, (246, 240, 232, 255))
            P.put(f, ex + dx + 1, ey + 1, P.OUTLINE)
            P.put(f, ex + dx + 1, ey, P.OUTLINE if puff > 0.3 else (246, 240, 232, 255))
        # lông mày giận
        P.put(f, ex - 1, ey - 2, P.OUTLINE); P.put(f, ex, ey - 2, P.OUTLINE); P.put(f, ex + 1, ey - 1, P.OUTLINE)
        P.put(f, ex + 7, ey - 2, P.OUTLINE); P.put(f, ex + 6, ey - 2, P.OUTLINE); P.put(f, ex + 5, ey - 1, P.OUTLINE)
        if puff > 0.3:
            for yy in range(2 + int(puff)):
                for xx in range(2 + int(puff * 1.5)):
                    P.put(f, 15 + lean + xx, ey + 3 + yy, P.OUTLINE)
            if puff > 0.7:
                P.put(f, 16 + lean, ey + 4, FLAME_R[3])
        else:
            for xx in range(4):
                P.put(f, 14 + lean + xx, ey + 4 - (1 if xx in (0, 3) else 0), P.OUTLINE)
    if puff > 0.5:   # tia lửa nhỏ bay quanh đầu
        for (fx, fy) in ((8, 4), (24, 6), (22, 1)):
            P.put(f, fx + lean, fy - bob, FLAME_R[3])
            P.put(f, fx + lean, fy - bob - 1, FLAME_R[4])
            P.put(f, fx + lean + 1, fy - bob, FLAME_R[2])
    return P.selout(f)


def build_chili():
    idle = [chili(bob=b) for b in (0, 1, 1, 0)]
    walk = [chili(bob=b, lean=l) for b, l in ((0, -1), (2, 0), (1, 1), (2, 0))]
    wind = [chili(puff=p) for p in (0.3, 0.55, 0.8, 1.0)]
    hurt = [chili(hurt=True), chili(hurt=True, bob=1)]
    sheet([idle, walk, wind, hurt], 32, 32).save(os.path.join(OUT, "fire_chili.png"))
    return idle + wind


# ------------------------------------------------------------- SPORE SHROOM
CAP_R = P.ramp((150, 64, 186))
STALK_R = P.ramp((232, 216, 188))
SPOT_R = P.ramp((200, 250, 120))


def shroom(bob=0, squash=0.0, glow=0.0, hurt=False):
    """Nấm mũ tím chấm độc; squash = nén trước khi phun, glow = chấm phát sáng."""
    f = P.blank(32, 32)
    y = -bob + int(squash * 2)
    # chân (vẽ trước, mũ đè lên)
    P.shade_ellipse(f, 16, 24 + y * 0.5, 4.6, 5.6 - squash * 1.4, STALK_R)
    # mũ
    rx = 11.5 + squash * 1.6
    ry = 7.0 - squash
    P.shade_ellipse(f, 16, 12.5 + y, rx, ry, CAP_R)
    P.clean(f)
    # mép dưới mũ (phiến nấm): dải tối mỏng
    for x in range(int(16 - rx + 2), int(16 + rx - 1)):
        yy = int(12.5 + y + ry * 0.62)
        if f.getpixel((x, yy))[3]:
            P.put(f, x, yy + 1, CAP_R[0])
    # chấm: mỗi chấm một khối nhỏ + 1 px sáng trên-trái
    sp = SPOT_R if glow < 0.5 else [SPOT_R[min(4, i + 1)] for i in range(5)]
    for (sx, sy, r) in ((9, 13, 1.7), (16, 8, 2.0), (22, 12, 1.7), (19, 16, 1.1), (12, 17, 1.0)):
        rr = r + glow * 0.5
        P.shade_disc(f, sx, sy + y, rr, sp, rim=False)
    # mặt trên chân
    yy = int(22 + y * 0.5)
    if hurt:
        for ex in (13, 17):
            P.put(f, ex, yy, P.OUTLINE); P.put(f, ex + 1, yy + 1, P.OUTLINE)
            P.put(f, ex + 1, yy, P.OUTLINE); P.put(f, ex, yy + 1, P.OUTLINE)
    else:
        for ex in (13, 17):
            P.put(f, ex, yy, P.OUTLINE); P.put(f, ex, yy + 1, P.OUTLINE)
            P.put(f, ex + 1, yy, P.OUTLINE); P.put(f, ex + 1, yy + 1, P.OUTLINE)
            P.put(f, ex, yy, (250, 246, 236, 255))
        P.put(f, 15, yy + 3, P.OUTLINE); P.put(f, 16, yy + 3, P.OUTLINE)
    if glow > 0.5:   # bào tử bay
        for (gx, gy) in ((5, 4), (26, 3), (15, 1), (28, 9)):
            P.put(f, gx, gy + y, SPOT_R[4])
            P.put(f, gx + 1, gy + y, SPOT_R[2])
    return P.selout(f)


def build_shroom():
    idle = [shroom(bob=b) for b in (0, 1, 1, 0)]
    walk = [shroom(bob=b, squash=s) for b, s in ((0, 0.3), (1, 0.0), (2, 0.0), (1, 0.0))]
    wind = [shroom(squash=s, glow=g) for s, g in ((0.4, 0.2), (0.8, 0.5), (1.0, 0.8), (0.2, 1.0))]
    hurt = [shroom(hurt=True), shroom(hurt=True, bob=1)]
    sheet([idle, walk, wind, hurt], 32, 32).save(os.path.join(OUT, "spore_shroom.png"))
    return idle + wind


# --------------------------------------------------------- ORB STAR (EXP)
def build_star():
    """Ngôi sao 4 cánh pixel 15x15, trắng (tô màu bằng vertex color): lõi sáng, cánh dài nhọn."""
    G = [
        ".......1.......",
        ".......1.......",
        "......121......",
        "......121......",
        "......232......",
        ".....12321.....",
        "....1233321....",
        "11223333333221.",
        "....1233321....",
        ".....12321.....",
        "......232......",
        "......121......",
        "......121......",
        ".......1.......",
        ".......1.......",
    ]
    G[7] = "112233333332211"
    pal = {"1": (255, 255, 255, 110), "2": (255, 255, 255, 200), "3": (255, 255, 255, 255)}
    f = Image.new("RGBA", (15, 15), (0, 0, 0, 0))
    for y, row in enumerate(G):
        for x, ch in enumerate(row):
            if ch in pal:
                f.putpixel((x, y), pal[ch])
    f.save(os.path.join(OUT, "orb_star.png"))


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1:   # chỉ sinh vài sprite: python tools/gen_sprites.py chili shroom
        for n in sys.argv[1:]:
            globals()["build_" + n]()
        raise SystemExit
    build_chef()
    build_cherry()
    build_corn()
    build_chili()
    build_shroom()
    build_icons()
    build_misc()
    print("OK ->", os.path.abspath(OUT))
