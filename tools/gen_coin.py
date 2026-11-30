"""Sprite sheet đồng vàng lấp lánh: assets/icons/px/coin_shine.png (12 khung 32x32 ngang).
Gốc: assets/icons/px/coin_base.png (PixelLab). Khung 0-7: vệt sáng chéo quét qua mặt xu;
khung 8-11: tia sao nhỏ loé ở góc trên phải rồi tắt.  Chạy: python tools/gen_coin.py
"""
import os
from PIL import Image

D = os.path.join(os.path.dirname(__file__), "..", "assets", "icons", "px")
base = Image.open(os.path.join(D, "coin_base.png")).convert("RGBA")
W, H = base.size
N = 12
sheet = Image.new("RGBA", (W * N, H))


def lighten(c, k):
    r, g, b, a = c
    return (int(r + (255 - r) * k), int(g + (255 - g) * k), int(b + (240 - b) * k), a)


for f in range(N):
    im = base.copy()
    px = im.load()
    if f < 8:
        p = -14 + f * 8   # vị trí vệt theo x+y
        for y in range(H):
            for x in range(W):
                c = px[x, y]
                if c[3] < 200 or sum(c[:3]) < 120:   # bỏ nền + viền đen
                    continue
                d = abs((x + y) - p - 16)
                if d <= 1:
                    px[x, y] = lighten(c, 0.85)
                elif d <= 3:
                    px[x, y] = lighten(c, 0.4)
    else:
        # tia sao 4 cánh ở góc trên phải
        s = [1, 3, 2, 1][f - 8]
        cx, cy = 24, 7
        for i in range(-s, s + 1):
            for (x, y) in ((cx + i, cy), (cx, cy + i)):
                if 0 <= x < W and 0 <= y < H:
                    px[x, y] = (255, 255, 240, 255) if abs(i) < s else (255, 240, 170, 255)
    sheet.paste(im, (f * W, 0))
sheet.save(os.path.join(D, "coin_shine.png"))
print("wrote coin_shine.png", sheet.size)
