"""Sinh sprite pixel art cho Lilchef (chạy lại khi muốn chỉnh hình).

Cần Pillow:  python -m pip install pillow
Chạy:        python tools/gen_sprites.py
Kết quả ghi vào assets/ (characters/mobs, items).
"""
import math
import os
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


# ---------------------------------------------------------- BLAST CHERRY
CH = (220, 30, 54, 255)
CH_L = (255, 110, 120, 255)
CH_D = (140, 14, 40, 255)
STEM = (70, 140, 60, 255)
LEAF = (110, 190, 80, 255)
FUSE = (255, 210, 80, 255)


# ---------------------------------------------------------- LIGHTNING CORN
CORN = (250, 210, 60, 255)
CORN_D = (210, 150, 30, 255)
HUSK = (90, 170, 70, 255)
HUSK_D = (50, 110, 50, 255)
ZAP = (150, 240, 255, 255)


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


# Chef (assets/characters/chef/, tools/pack_chef.py) và mọi quái (blast_cherry, lightning_corn, fire_chili,
# spore_shroom): vẽ bằng PixelLab, không sinh ở đây.
# Sheet 128x128 = 4x4 khung 32px: hàng 0 idle, 1 đi, 2 gồng đòn, 3 bị đánh.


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
    build_icons()
    build_misc()
    print("OK ->", os.path.abspath(OUT))
