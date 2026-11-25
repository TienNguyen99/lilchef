"""Sinh khung HUD pixel art (9-slice) cho Lilchef.

Chạy:  python tools/gen_ui.py
Kết quả: assets/ui/px/*.png, vẽ ở 1x rồi phóng x3 (lọc Nearest). UISkin (scripts/ui/ui_skin.gd) dùng
texture_margin = MARGIN * 3. Các khung "slot", "tip", "fill" vẽ bằng màu xám để tô màu bằng modulate
(phẩm chất, nhóm kỹ thuật): nền tối nên gần như không đổi màu, chỉ viền ăn màu.
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "ui", "px")
os.makedirs(OUT, exist_ok=True)
S = 3

K = (24, 16, 28, 255)
WOOD_D = (92, 54, 34, 255)
WOOD = (150, 92, 52, 255)
WOOD_L = (206, 142, 82, 255)
NAIL = (250, 222, 160, 255)
FILL = (34, 24, 32, 238)
FILL_D = (22, 16, 22, 240)


def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            im.putpixel((x, y), c)


def frame(im, inset, light, dark, cut=0):
    """Viền 1px: cạnh trên/trái màu light, dưới/phải màu dark. cut = bo góc (bỏ pixel góc)."""
    w, h = im.size
    a, b = inset, w - 1 - inset
    t, u = inset, h - 1 - inset
    for x in range(a + cut, b - cut + 1):
        im.putpixel((x, t), light)
        im.putpixel((x, u), dark)
    for y in range(t + cut, u - cut + 1):
        im.putpixel((a, y), light)
        im.putpixel((b, y), dark)


def save(im, name, scale=S):
    im.resize((im.width * scale, im.height * scale), Image.NEAREST).save(os.path.join(OUT, name + ".png"))


# Khung gỗ của bảng HUD lớn (16x16, margin 5)
im = canvas(16, 16)
rect(im, 1, 1, 14, 14, WOOD)
frame(im, 0, K, K, cut=1)
frame(im, 1, WOOD_L, WOOD_D)
frame(im, 2, WOOD_L, WOOD_D)
rect(im, 4, 4, 11, 11, FILL)
frame(im, 3, K, K)
for x, y in [(2, 2), (13, 2), (2, 13), (13, 13)]:
    im.putpixel((x, y), NAIL)
save(im, "panel")

# Ô slot (12x12, margin 4): viền xám để tô màu
im = canvas(12, 12)
rect(im, 1, 1, 10, 10, FILL_D)
frame(im, 0, K, K, cut=1)
frame(im, 1, (235, 235, 235, 255), (150, 150, 150, 255))
frame(im, 2, (40, 36, 44, 255), (70, 64, 76, 255))
save(im, "slot")

# Tooltip (16x16, margin 5): viền đôi xám + góc khía, tô màu theo phẩm chất
im = canvas(16, 16)
rect(im, 1, 1, 14, 14, (16, 12, 18, 245))
frame(im, 0, K, K, cut=1)
frame(im, 1, (240, 240, 240, 255), (170, 170, 170, 255), cut=1)
frame(im, 2, (110, 110, 110, 255), (80, 80, 80, 255))
frame(im, 3, K, K)
for x, y in [(1, 1), (14, 1), (1, 14), (14, 14)]:
    im.putpixel((x, y), (255, 255, 255, 255))
save(im, "tip")

# Nút gỗ (12x12, margin 4): thường / rê chuột / nhấn
for name, top, body, low, drop in [("button", WOOD_L, WOOD, WOOD_D, 2), ("button_hover", (236, 176, 108, 255), WOOD_L, WOOD, 2),
                                   ("button_pressed", WOOD, WOOD_D, (70, 40, 26, 255), 0)]:
    im = canvas(12, 12)
    rect(im, 1, 1, 10, 10, body)
    frame(im, 0, K, K, cut=1)
    frame(im, 1, top, low)
    for k in range(drop):
        for x in range(2, 10):
            im.putpixel((x, 10 - k), low)
    save(im, name)

# Thanh: nền + phần đầy (8x6, margin 3); phần đầy màu xám sáng để tô màu
im = canvas(8, 6)
rect(im, 1, 1, 6, 4, FILL_D)
frame(im, 0, K, K, cut=1)
save(im, "bar_bg")
im = canvas(8, 6)
rect(im, 1, 1, 6, 4, (205, 205, 205, 255))
for x in range(1, 7):
    im.putpixel((x, 1), (255, 255, 255, 255))
    im.putpixel((x, 4), (140, 140, 140, 255))
save(im, "bar_fill")
print("ok")

# ---------------------------------------------------------------- Khung thanh máu boss
GOLD = (236, 184, 72, 255)
GOLD_D = (150, 98, 34, 255)
RED_D = (96, 22, 30, 255)
RED = (140, 34, 40, 255)
STEEL = (196, 204, 214, 255)
STEEL_D = (120, 128, 142, 255)

# Khung gỗ viền vàng (20x20, margin 6)
im = canvas(20, 20)
rect(im, 1, 1, 18, 18, WOOD)
frame(im, 0, K, K, cut=1)
frame(im, 1, WOOD_L, WOOD_D)
frame(im, 2, WOOD, WOOD_D)
frame(im, 3, GOLD, GOLD_D)
frame(im, 4, K, K)
rect(im, 5, 5, 14, 14, FILL)
for x, y in [(2, 2), (17, 2), (2, 17), (17, 17)]:
    im.putpixel((x, y), NAIL)
save(im, "boss_frame")

# Bảng tên đỏ viền vàng (12x12, margin 4)
im = canvas(12, 12)
rect(im, 1, 1, 10, 10, RED_D)
frame(im, 0, K, K, cut=1)
frame(im, 1, GOLD, GOLD_D)
frame(im, 2, RED, (70, 14, 22, 255))
save(im, "boss_plaque")

# Rãnh thanh máu lõm (8x8, margin 3): bóng tối trên, ánh sáng dưới
im = canvas(8, 8)
rect(im, 1, 1, 6, 6, (30, 20, 28, 255))
frame(im, 0, K, K, cut=1)
for x in range(1, 7):
    im.putpixel((x, 1), (14, 9, 14, 255))
    im.putpixel((x, 6), (62, 44, 54, 255))
save(im, "boss_trough")

# Phần đầy có khối (8x8, margin 3): xám để tô màu, viền 1px trong suốt để nằm gọn trong rãnh
im = canvas(8, 8)
for y, c in [(1, 255), (2, 236), (3, 210), (4, 205), (5, 172), (6, 128)]:
    for x in range(1, 7):
        im.putpixel((x, y), (c, c, c, 255))
save(im, "boss_fill")

# Vạch mốc phase: đinh vàng hình thoi + thân tối (5x14)
im = canvas(5, 14)
for y, row in enumerate([".KKK.", "KGGGK", "KGNGK", "KGDGK", ".KKK."] + [".KDK."] * 9):
    for x, ch in enumerate(row):
        c = {"K": K, "G": GOLD, "N": NAIL, "D": GOLD_D}.get(ch)
        if c:
            im.putpixel((x, y), c)
save(im, "phase_mark")


def sprite(rows, pal, name):
    im = canvas(len(rows[0]), len(rows))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in pal:
                im.putpixel((x, y), pal[ch])
    save(im, name)


# Hai đầu khung: dao phay (trái) và muôi gỗ (phải)
sprite([
    "..KKKKKKK.",
    ".KWSSSSSSK",
    ".KWSSSSSDK",
    ".KSSKKSSDK",
    ".KSSKKSSDK",
    ".KSSSSSSDK",
    ".KSSSSSSDK",
    ".KSSSSSSDK",
    ".KSSSSSSDK",
    ".KDDDDDDDK",
    "..KKKKKKK.",
    "...KGGGK..",
    "....KHK...",
    "....KHK...",
    "....KNK...",
    "....KHK...",
    "....KHK...",
    "....KNK...",
    "....KHK...",
    "....KKK...",
], {"K": K, "W": (250, 250, 255, 255), "S": STEEL, "D": STEEL_D, "G": GOLD, "H": WOOD_D, "N": NAIL}, "boss_cap_l")
sprite([
    "..KKKKKK..",
    ".KWLLLLLK.",
    "KLWLLLLLDK",
    "KLLLLLLLDK",
    "KLLLLLLLDK",
    "KLLLLLLDDK",
    ".KLLLLDDK.",
    "..KKLDKK..",
    "....KLDK..",
    "....KLDK..",
    "...KRRRRK.",
    "...KRRRRK.",
    "....KLDK..",
    "....KLDK..",
    "....KLDK..",
    "....KLDK..",
    "....KLDK..",
    "....KLDK..",
    "....KLDK..",
    "....KKKK..",
], {"K": K, "W": NAIL, "L": WOOD_L, "D": WOOD_D, "R": RED}, "boss_cap_r")
print("boss ok")
