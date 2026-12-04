"""Đóng gói chef mũ trùm (PixelLab 5f2c4719, pixminimax idle_v2/run_v2) vào bố cục 8x7 ô 48px của player.

Hàng: 0 idle(4) · 1 run(8) · 2-4 attack(6) = idle (code nghiêng/giãn) · 5 roll = run · 6 hurt = idle(2).
Chân mọi khung canh theo chân idle. Đầu ra assets/sprites/chef/chef_<hướng>.png (384x336).

    python tools/pack_chef_hood.py docs/chef_redraw/hood_v2/Idle/animations
"""
import glob
import os
import sys

from PIL import Image

C = 48
DIRS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
LAYOUT = [("idle", 4), ("run", 8), ("idle", 6), ("idle", 6), ("idle", 6), ("run", 6), ("idle", 2)]
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "chef")


def load(src, anim, d):
    return [Image.open(p).convert("RGBA") for p in sorted(glob.glob(os.path.join(src, anim, d, "*.png")))]


def main(src):
    for d in DIRS:
        rows = {"idle": load(src, "idle_v2", d), "run": load(src, "run_v2", d)}
        ib = [f.getbbox() for f in rows["idle"]]
        ref_bottom = max(b[3] for b in ib)
        ref_cx = sum((b[0] + b[2]) / 2 for b in ib) / len(ib)
        out = Image.new("RGBA", (8 * C, 7 * C))
        for r, (key, want) in enumerate(LAYOUT):
            fr = rows[key]
            for i in range(want):
                f = fr[int(i * len(fr) / want)] if not (r == 6) else fr[0 if i == 0 else len(fr) // 2]
                # đặt sao cho chân idle nằm ở đáy ô 48 (đáy ở y=43 như chef cũ), tâm x giữa ô
                dx = round(C / 2 - ref_cx)
                dy = 43 - ref_bottom  # chân trùng chef cũ (đáy bbox y=43)
                tmp = Image.new("RGBA", (C, C))
                tmp.paste(f, (dx, dy), f)
                out.alpha_composite(tmp, (i * C, r * C))
        out.save(os.path.join(OUT, f"chef_{d}.png"))
        print(d, [len(v) for v in rows.values()])


if __name__ == "__main__":
    main(sys.argv[1])
