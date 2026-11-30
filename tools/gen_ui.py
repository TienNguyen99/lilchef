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
WOOD_D = (38, 50, 70, 255)     # khung thép xanh xám (không dùng gam gỗ)
WOOD = (70, 92, 122, 255)
WOOD_L = (128, 160, 196, 255)
NAIL = (205, 232, 252, 255)
FILL = (18, 23, 36, 238)
FILL_D = (12, 15, 25, 240)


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
GOLD = (176, 214, 240, 255)
GOLD_D = (78, 108, 148, 255)
RED_D = (30, 60, 96, 255)
RED = (46, 96, 150, 255)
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


# ------------------------------------------------------------------ KHUNG HOA VĂN
# Bảng lớn có hoa văn (40x40, margin 12): khung gỗ, góc bọc vàng chạm hoa văn + đá hồng ngọc,
# cạnh có dải vàng chấm đều (tile), nền tối chạm lưới hình thoi nhẹ (tile, chu kỳ 8px).
ORN_GOLD = (176, 214, 240, 255)
ORN_GOLD_L = (236, 248, 255, 255)
ORN_GOLD_D = (78, 108, 148, 255)
RUBY = (70, 190, 230, 255)
RUBY_L = (170, 236, 255, 255)
LATTICE = (26, 33, 50, 238)


def ornate_panel():
    n = 40
    im = canvas(n, n)
    rect(im, 1, 1, n - 2, n - 2, WOOD)
    frame(im, 0, K, K, cut=1)
    frame(im, 1, WOOD_L, WOOD_D)
    frame(im, 2, WOOD, WOOD_D)
    # dải vàng chạy quanh (inset 4) + chấm sáng mỗi 4px
    frame(im, 4, ORN_GOLD_L, ORN_GOLD_D)
    frame(im, 5, ORN_GOLD, ORN_GOLD)
    for i in range(12, n - 12):
        if i % 4 == 0:
            for (x, y) in ((i, 5), (i, n - 6), (5, i), (n - 6, i)):
                im.putpixel((x, y), ORN_GOLD_L)
            for (x, y) in ((i, 3), (i, n - 4), (3, i), (n - 4, i)):
                im.putpixel((x, y), ORN_GOLD_D)
    frame(im, 6, K, K)
    # nền: lưới hình thoi chu kỳ 8
    for y in range(7, n - 7):
        for x in range(7, n - 7):
            dx, dy = (x - 12) % 8, (y - 12) % 8
            on = abs(dx - 4) + abs(dy - 4) == 4
            im.putpixel((x, y), LATTICE if on else FILL)
    # góc: miếng bọc vàng hình L chạm cuộn + hồng ngọc
    corner = [
        "KKKKKKKKKK..",
        "KYYYYYYYGK..",
        "KYGLLGYYGK..",
        "KYLRRLYGK...",
        "KYLRWLGGK...",
        "KYGLLGGK....",
        "KYYGGGK.....",
        "KYGGKK......",
        "KGGK........",
        "KKK.........",
        "............",
        "............",
    ]
    pal = {"K": K, "Y": ORN_GOLD, "G": ORN_GOLD_D, "L": ORN_GOLD_L, "R": RUBY, "W": RUBY_L}
    for fx, fy in ((False, False), (True, False), (False, True), (True, True)):
        for y, row in enumerate(corner):
            for x, ch in enumerate(row):
                if ch not in pal:
                    continue
                px_ = n - 1 - x if fx else x
                py_ = n - 1 - y if fy else y
                im.putpixel((px_, py_), pal[ch])
    save(im, "panel_ornate")


def title_plaque():
    """Bảng tên kiểu dải lụa: thân đỏ thẫm viền vàng, hai đầu đuôi én (48x16, margin 10/5)."""
    w, h = 48, 16
    im = canvas(w, h)
    for y in range(2, h - 2):
        for x in range(4, w - 4):
            im.putpixel((x, y), (120, 34, 46, 255))
    for x in range(4, w - 4):
        im.putpixel((x, 2), ORN_GOLD_L)
        im.putpixel((x, 3), ORN_GOLD)
        im.putpixel((x, h - 4), ORN_GOLD)
        im.putpixel((x, h - 3), ORN_GOLD_D)
        im.putpixel((x, 1), K)
        im.putpixel((x, h - 2), K)
        if x % 4 == 0:
            im.putpixel((x, 4), (160, 56, 66, 255))
            im.putpixel((x, h - 5), (90, 24, 34, 255))
    # đuôi én hai bên
    tail = [
        "....KK",
        "...KYK",
        "..KYRK",
        ".KYRRK",
        "KYRRRK",
        ".KYRRK",
        "..KYRK",
        "KKYRRK",
        "KYRRRK",
        ".KYRRK",
        "..KYRK",
        "...KYK",
        "....KK",
    ]
    pal = {"K": K, "Y": ORN_GOLD, "R": (96, 26, 38, 255)}
    for side in (0, 1):
        for y, row in enumerate(tail):
            for x, ch in enumerate(row):
                if ch in pal:
                    xx = x if side == 0 else w - 1 - x
                    im.putpixel((xx, y + 1), pal[ch])
    # hoa văn kim cương ở hai đầu thân
    for cx in (8, w - 9):
        for (dx, dy) in ((0, -2), (-1, -1), (1, -1), (-2, 0), (2, 0), (-1, 1), (1, 1), (0, 2)):
            im.putpixel((cx + dx, h // 2 + dy), ORN_GOLD_L)
        im.putpixel((cx, h // 2), RUBY)
    save(im, "title_plaque")


ornate_panel()
title_plaque()

# ---------------------------------------------------------------- Sổ Menu (sách)
LEATHER = (110, 36, 34, 255)
LEATHER_D = (66, 20, 24, 255)
LEATHER_L = (150, 58, 48, 255)
PAPER = (238, 222, 186, 255)
PAPER_D = (214, 192, 150, 255)
PAPER_DD = (176, 148, 108, 255)
INK = (92, 62, 44, 255)


def book_cover():
    """Bìa da đỏ sẫm: viền chỉ khâu vàng, góc bọc kim loại vàng (9-slice, margin 10)."""
    n = 32
    im = canvas(n, n)
    rect(im, 1, 1, n - 2, n - 2, LEATHER)
    frame(im, 0, K, K, cut=1)
    frame(im, 1, LEATHER_L, LEATHER_D)
    # vân da: chấm tối rải theo lưới lệch
    for y in range(4, n - 4):
        for x in range(4, n - 4):
            if (x * 7 + y * 13) % 11 == 0:
                im.putpixel((x, y), LEATHER_D)
    # chỉ khâu vàng đứt nét ở inset 3
    for i in range(4, n - 4):
        if i % 3 != 0:
            for (x, y) in ((i, 3), (i, n - 4), (3, i), (n - 4, i)):
                im.putpixel((x, y), ORN_GOLD_D)
    corner = [
        "KKKKKKK.",
        "KLYYYGK.",
        "KYLYGK..",
        "KYYGK...",
        "KYGK....",
        "KGK.....",
        "KK......",
        "........",
    ]
    pal = {"K": K, "Y": ORN_GOLD, "G": ORN_GOLD_D, "L": ORN_GOLD_L}
    for fx, fy in ((False, False), (True, False), (False, True), (True, True)):
        for y, row in enumerate(corner):
            for x, ch in enumerate(row):
                if ch in pal:
                    im.putpixel((n - 1 - x if fx else x, n - 1 - y if fy else y), pal[ch])
    save(im, "book_cover")


def book_page(right):
    """Trang giấy: mép ngoài xếp lớp (độ dày sách), phía gáy tối dần (9-slice, margin 8)."""
    n = 32
    im = canvas(n, n)
    rect(im, 0, 0, n - 1, n - 1, PAPER)
    # đốm giấy cũ
    for y in range(n):
        for x in range(n):
            if (x * 5 + y * 9) % 23 == 0:
                im.putpixel((x, y), PAPER_D)
    outer = range(n - 3, n) if right else range(0, 3)
    for i, x in enumerate(outer):
        shade = [PAPER_D, PAPER_DD, INK][i if right else 2 - i]
        for y in range(n):
            im.putpixel((x, y), shade)
    for y in (0, n - 1):
        for x in range(n):
            im.putpixel((x, y), PAPER_DD)
    # bóng gáy: 4 cột tối dần về phía gáy
    gut = [INK, PAPER_DD, PAPER_D, PAPER_D]      # đậm nhất sát gáy
    for i, c in enumerate(gut):
        x = i if right else n - 1 - i
        for y in range(1, n - 1):
            im.putpixel((x, y), c)
    save(im, "book_page_r" if right else "book_page_l")


book_cover()
book_page(False)
book_page(True)
