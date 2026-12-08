"""Đóng gói chef mũ trùm (PixelLab 5f2c4719, pixminimax idle_v2/run_v2) vào bố cục 8x7 ô 48px của player.

Hàng: 0 idle(4) · 1 run(8) · 2-4 attack(6) = idle (code nghiêng/giãn) · 5 roll = run · 6 hurt = idle(2).
Chân mọi khung canh theo chân idle. Đầu ra assets/characters/chef/chef_<hướng>.png (384x336).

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


if __name__ == "__main__" and "--eyes" not in sys.argv:
    main(sys.argv[1])


# ---------- vị trí mắt tính sẵn (game chỉ đọc, không quét pixel lúc chạy) ----------
def face_anchor(img, ox, oy):
    """Vùng đen liền lớn nhất phần trên ô, bỏ pixel sát nền trong suốt. Trả [cx, cy, size]."""
    def op(x, y):
        return 0 <= x < C and 0 <= y < C and img.getpixel((ox + x, oy + y))[3] > 127

    def face(x, y):
        c = img.getpixel((ox + x, oy + y))
        if c[3] < 128 or (c[0] + c[1] + c[2]) / 255 >= 0.42:
            return False
        return all(op(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))

    seen, best = set(), [0, 0, 0]
    for y in range(6, 32):
        for x in range(6, 42):
            if (x, y) in seen or not face(x, y):
                continue
            st, n, sx, sy = [(x, y)], 0, 0, 0
            seen.add((x, y))
            while st:
                qx, qy = st.pop()
                n, sx, sy = n + 1, sx + qx, sy + qy
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    r = (qx + dx, qy + dy)
                    if 6 <= r[0] < 42 and 6 <= r[1] < 32 and r not in seen and face(*r):
                        seen.add(r)
                        st.append(r)
            if n > best[2]:
                best = [sx // n, sy // n, n]
    return best


def write_eyes():
    import json
    data = {}
    for d in DIRS:
        im = Image.open(os.path.join(OUT, f"chef_{d}.png")).convert("RGBA")
        data[d] = [face_anchor(im, c * C, r * C) for r in range(im.height // C) for c in range(im.width // C)]
    with open(os.path.join(OUT, "chef_eyes.json"), "w") as f:
        json.dump(data, f)
    print("eyes ->", os.path.join(OUT, "chef_eyes.json"))


if __name__ == "__main__" and len(sys.argv) > 2 and sys.argv[2] == "--eyes":
    write_eyes()
