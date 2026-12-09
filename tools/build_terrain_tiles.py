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
    return len(ms)


os.makedirs(OUT, exist_ok=True)
for nm in ["grass", "cobble", "sand_shore"]:
    print(nm, build(nm))
for nm in ["tile_dirt_32", "tile_water_32x4", "tile_grass_32", "tile_sand_32"]:
    Image.open(os.path.join(SRC, nm + ".png")).convert("RGBA").save(os.path.join(OUT, nm.replace("tile_", "").replace("_32x4", "_anim").replace("_32", "") + ".png"))
print("ok")
