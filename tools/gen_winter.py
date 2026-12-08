"""Sinh bản mùa đông (<tên>_winter.png) cho sprite trang trí làng: lá xanh ngả lạnh + tuyết đọng trên mặt hứng tuyết,
hoa tắt đi, mảng cỏ dưới chân thành tuyết. Không vẽ lại bằng AI: biến đổi từ sprite gốc.

Chạy:  python tools/gen_winter.py      (rồi Godot --headless --import)
Game tự dùng <tên>_winter.png khi đang mùa đông trong làng (PixelSwap.seasonal()).
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
# (đường dẫn, kiểu): "foliage" = bụi/lá (lá ngả lạnh + tuyết phủ đỉnh), "ground" = chỉ mảng cỏ dưới chân thành tuyết
TARGETS = [
    ("assets/world/props/bush_a.png", "foliage"),
    ("assets/world/props/bush_b.png", "foliage"),
    ("assets/world/village/sprites/pine_a.png", "foliage"),
    ("assets/world/village/sprites/pine_b.png", "foliage"),
    ("assets/world/village/sprites/tribal_lamp.png", "ground"),
    ("assets/world/village/sprites/torch.png", "ground"),
]
SNOW = (236, 242, 250)
SNOW_D = (198, 212, 230)


def lum(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def is_green(c):
    r, g, b = c[:3]
    return g > r * 1.05 and g > b * 1.05 and g > 50


def is_outline(c):
    return lum(c) < 58


def is_flower(c):
    r, g, b = c[:3]
    mx, mn = max(r, g, b), min(r, g, b)
    return not is_green(c) and mx > 150 and (mx - mn) > 50 or (r > 225 and g > 225 and b > 215)


def winter_leaf(c):
    l = lum(c) / 255.0
    return (int(38 + 70 * l), int(72 + 92 * l), int(70 + 84 * l))   # xanh thường xanh, hơi lạnh


def convert(path, kind):
    im = Image.open(os.path.join(ROOT, path)).convert("RGBA")
    w, h = im.size
    px = im.load()
    src = [[px[x, y] for x in range(w)] for y in range(h)]
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            c = src[y][x]
            if c[3] == 0:
                op[x, y] = c
                continue
            if is_outline(c):
                op[x, y] = c
            elif is_green(c) or (kind == "ground" and y > h * 0.75 and c[1] >= c[0] * 0.95 and c[1] > c[2] * 1.25):
                op[x, y] = (SNOW if kind == "ground" else winter_leaf(c)) + (c[3],)
            elif kind == "foliage" and is_flower(c):
                op[x, y] = winter_leaf((90, 130, 80)) + (c[3],)      # hoa tàn: thành lá
            else:
                op[x, y] = c
    if kind == "foliage":
        # tuyết đọng: ô có màu ngay dưới viền / khoảng trống phía trên, phủ dày 3 ô, chỉ ở 2/3 trên của sprite
        top_limit = int(h * 0.72)
        for x in range(w):
            for y in range(1, top_limit):
                c = src[y][x]
                above = src[y - 1][x]
                if c[3] and not is_outline(c) and (above[3] == 0 or is_outline(above)):
                    for k in range(3):
                        yy = y + k
                        if yy < h and src[yy][x][3] and not is_outline(src[yy][x]):
                            op[x, yy] = (SNOW if k < 2 else SNOW_D) + (255,)
    dst = os.path.join(ROOT, path[:-4] + "_winter.png")
    out.save(dst)
    print("wrote", dst)


if __name__ == "__main__":
    for p, k in TARGETS:
        convert(p, k)
