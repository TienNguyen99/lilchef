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
