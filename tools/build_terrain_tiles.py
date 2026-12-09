"""Ghép bộ autotile Gemini (art_src/gemini/autotile_*_32.png: khối 3x3 viền + khối 2x2 góc trong) thành bộ 47 tile
tự nối mép (blob, Godot "Match Corners and Sides") -> assets/world/tiles/<tên>_blob.png (8 x 6 ô 32 px) + <tên>_blob.json
(mỗi ô: mặt nạ 8 hướng có cùng địa hình). Mỗi phần tư 16 px chọn theo 3 ô hàng xóm phía đó (cách RPG Maker A2):
cả 3 có = ruột, thiếu chéo = góc trong, chỉ ngang = mép trên/dưới, chỉ dọc = mép trái/phải, không có = góc ngoài.
Nền trơn (đất, nước 4 khung) chép sang assets/world/tiles/ luôn. Không vẽ thêm, không phóng to.
    python -I tools/build_terrain_tiles.py
"""
import json, os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "art_src/gemini")
OUT = os.path.join(ROOT, "assets/world/tiles")
T, Q = 32, 16
# bit hàng xóm (x, y): y xuống dưới
DIRS = {"top_left_corner": (-1, -1), "top_side": (0, -1), "top_right_corner": (1, -1), "left_side": (-1, 0),
        "right_side": (1, 0), "bottom_left_corner": (-1, 1), "bottom_side": (0, 1), "bottom_right_corner": (1, 1)}
# phần tư (khối 3x3 = lưới 6x6 phần tư; khối góc trong = lưới 4x4 phần tư lệch 96 px)
PIECES = {  # quadrant: (góc ngoài, mép ngang, mép dọc, ruột, góc trong)
    (-1, -1): ((0, 0), (2, 0), (0, 2), (2, 2), (0, 0)),
    (1, -1): ((5, 0), (3, 0), (5, 2), (3, 2), (3, 0)),
    (-1, 1): ((0, 5), (2, 5), (0, 3), (2, 3), (0, 3)),
    (1, 1): ((5, 5), (3, 5), (5, 3), (3, 3), (3, 3)),
}


def masks():
    """47 mặt nạ hợp lệ: góc chỉ tính khi hai cạnh kề đều có."""
    out = []
    for m in range(256):
        on = {k: bool(m >> i & 1) for i, k in enumerate(DIRS)}
        ok = True
        for c, (a, b) in {"top_left_corner": ("top_side", "left_side"), "top_right_corner": ("top_side", "right_side"),
                          "bottom_left_corner": ("bottom_side", "left_side"),
                          "bottom_right_corner": ("bottom_side", "right_side")}.items():
            if on[c] and not (on[a] and on[b]):
                ok = False
        if ok:
            out.append(on)
    return out


def build(name):
    src = Image.open(os.path.join(SRC, f"autotile_{name}_32.png")).convert("RGBA")
    blob = src.crop((0, 0, 96, 96))
    inner = src.crop((96, 0, 160, 64))
    q = lambda im, ij: im.crop((ij[0] * Q, ij[1] * Q, ij[0] * Q + Q, ij[1] * Q + Q))
    ms = masks()
    atlas = Image.new("RGBA", (8 * T, 6 * T), (0, 0, 0, 0))
    meta = []
    for n, on in enumerate(ms):
        tile = Image.new("RGBA", (T, T), (0, 0, 0, 0))
        for (dx, dy), (outer, hor, ver, mid, inn) in PIECES.items():
            h = on["left_side" if dx < 0 else "right_side"]
            v = on["top_side" if dy < 0 else "bottom_side"]
            d = on[("top_" if dy < 0 else "bottom_") + ("left" if dx < 0 else "right") + "_corner"]
            if h and v:
                piece = q(blob, mid) if d else q(inner, inn)
            elif h:
                piece = q(blob, hor)
            elif v:
                piece = q(blob, ver)
            else:
                piece = q(blob, outer)
            tile.paste(piece, ((dx + 1) // 2 * Q, (dy + 1) // 2 * Q))
        x, y = n % 8, n // 8
        atlas.paste(tile, (x * T, y * T))
        meta.append({"x": x, "y": y, "on": [k for k in DIRS if on[k]]})
    atlas.save(os.path.join(OUT, f"{name}_blob.png"))
    json.dump(meta, open(os.path.join(OUT, f"{name}_blob.json"), "w"))
    return atlas, meta


def build_water(shape_atlas, meta):
    """Nước có mép: hình lấy từ bộ cát bờ (chỗ có cát = có nước), ruột = tile nước 4 khung,
    viền ngoài 1 px bọt sáng + 1 px nước nhạt. Atlas: mỗi hàng 1 ô, 4 cột = 4 khung."""
    frames = Image.open(os.path.join(SRC, "tile_water_32x4.png")).convert("RGBA")
    FOAM, LIGHT = (192, 203, 220, 255), (0, 153, 219, 255)
    atlas = Image.new("RGBA", (4 * T, len(meta) * T), (0, 0, 0, 0))
    for row, m in enumerate(meta):
        shape = shape_atlas.crop((m["x"] * T, m["y"] * T, m["x"] * T + T, m["y"] * T + T))
        sa = shape.load()
        filled = lambda x, y: True if not (0 <= x < T and 0 <= y < T) else sa[x, y][3] > 0
        def ring(x, y):   # 1 = sát chỗ trống, 2 = cách chỗ trống 1 px
            for dist in (1, 2):
                for dx in range(-dist, dist + 1):
                    for dy in range(-dist, dist + 1):
                        if max(abs(dx), abs(dy)) == dist and not filled(x + dx, y + dy):
                            return dist
            return 0
        rings = [[ring(x, y) if sa[x, y][3] > 0 else -1 for y in range(T)] for x in range(T)]
        for f in range(4):
            w = frames.crop((f * T, 0, f * T + T, T)).load()
            tile = Image.new("RGBA", (T, T), (0, 0, 0, 0))
            tp = tile.load()
            for x in range(T):
                for y in range(T):
                    r = rings[x][y]
                    if r < 0:
                        continue
                    tp[x, y] = FOAM if r == 1 else (LIGHT if r == 2 else w[x, y])
            atlas.paste(tile, (f * T, row * T))
        m2 = dict(m)
        m2["x"], m2["y"] = 0, row
        meta[row] = m2
    atlas.save(os.path.join(OUT, "water_blob.png"))
    json.dump(meta, open(os.path.join(OUT, "water_blob.json"), "w"))


os.makedirs(OUT, exist_ok=True)
for nm in ["grass", "cobble", "sand_shore"]:
    a, m = build(nm)
    print(nm, len(m))
    if nm == "sand_shore":
        build_water(a, [dict(x) for x in m])
for nm in ["tile_dirt_32", "tile_water_32x4", "tile_grass_32", "tile_sand_32"]:
    Image.open(os.path.join(SRC, nm + ".png")).convert("RGBA").save(os.path.join(OUT, nm.replace("tile_", "").replace("_32x4", "_anim").replace("_32", "") + ".png"))
print("ok")
