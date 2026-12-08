"""Đóng gói sprite chef 8 hướng từ PixelLab vào bố cục 6x7 (ô 48px) mà player.tscn dùng.

Đầu vào: thư mục chứa <hướng>.png — mỗi file là sheet 'join idle hop attack1 run --as rows' của
pixelart_workbench (ô vuông, khung nhỏ hơn được đặt giữa-đáy).
Hàng đầu ra: 0 idle(4) · 1 run=run(6) (hop vẽ to hơn idle nên bỏ) · 2-4 attack1..3 = attack1(6) · 5 roll = run(6) · 6 hurt = idle(2).
Mọi hàng được canh để chân (đáy bbox thấp nhất) trùng chân của idle, nên hop nảy lên đúng 1-2px.
Đầu ra: assets/characters/chef/chef_<hướng>.png (288x336). Sprite3D offset = (0, 24).

    python tools/pack_chef.py <thư mục vào>
"""
import os
import sys

from PIL import Image

OUT_CELL = 48
SRC_ROWS = {"idle": 0, "hop": 1, "attack": 2, "run": 3}
LAYOUT = [("idle", 4), ("run", 6), ("attack", 6), ("attack", 6), ("attack", 6), ("run", 6), ("idle", 2)]
DIRS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "chef")


def row_frames(sheet, row, cell):
    out = []
    for c in range(sheet.width // cell):
        f = sheet.crop((c * cell, row * cell, (c + 1) * cell, (row + 1) * cell))
        if f.getbbox() is None:
            break
        out.append(f)
    return out


def feet(frames):
    """(đáy thấp nhất, tâm x trung bình) của cả hàng."""
    boxes = [f.getbbox() for f in frames]
    return max(b[3] for b in boxes), sum((b[0] + b[2]) / 2 for b in boxes) / len(boxes)


def main(src):
    os.makedirs(OUT, exist_ok=True)
    for d in DIRS:
        sheet = Image.open(os.path.join(src, d + ".png")).convert("RGBA")
        cell = sheet.height // len(SRC_ROWS)
        rows = {k: row_frames(sheet, r, cell) for k, r in SRC_ROWS.items()}
        ref_bottom, ref_cx = feet(rows["idle"])
        # idle đặt giữa-đáy ô 48 như padding của workbench
        base_dx = (OUT_CELL - cell) // 2
        base_dy = OUT_CELL - cell
        out = Image.new("RGBA", (6 * OUT_CELL, 7 * OUT_CELL))
        for r, (key, want) in enumerate(LAYOUT):
            fr = rows[key]
            bottom, cx = feet(fr)
            dx = base_dx + round(ref_cx - cx)
            dy = base_dy + (ref_bottom - bottom)
            for i in range(want):
                f = fr[min(len(fr) - 1, int(i * len(fr) / want))]
                if key == "idle" and r == 6:      # hurt: lấy khung idle đầu và giữa
                    f = fr[0 if i == 0 else len(fr) // 2]
                b = f.getbbox()
                x = min(max(b[0] + dx, 0), OUT_CELL - (b[2] - b[0]))
                y = min(max(b[1] + dy, 0), OUT_CELL - (b[3] - b[1]))
                part = f.crop(b)
                out.paste(part, (i * OUT_CELL + x, r * OUT_CELL + y), part)
        out.save(os.path.join(OUT, "chef_%s.png" % d))
        print(d, {k: len(v) for k, v in rows.items()}, "cell", cell)


if __name__ == "__main__":
    main(sys.argv[1])
