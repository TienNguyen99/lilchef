"""Chạy 8 frame cho chef: sheet chef_<hướng>.png từ 6 cột -> 8 cột (ô 48px), hàng 1 (run) = 8 frame mới.
Các hàng khác giữ nguyên frame cũ. Chân frame chạy canh trùng chân idle.
Sửa luôn scenes/player/player.tscn: hframes 8, đánh lại mọi frame key (v -> hàng*8 + cột), run 8 frame.

    python -I tools/repack_chef_run8.py urls.json
urls.json: {"south": "https://.../south/{i}.png", ...}  (8 hướng, i = 0..7)
"""
import io, json, os, re, sys, urllib.request
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
CHEF = os.path.join(ROOT, "assets", "sprites", "chef")
CELL, OLD_COLS, NEW_COLS, ROWS = 48, 6, 8, 7


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "curl/8.0"})
    with urllib.request.urlopen(req) as r:
        return Image.open(io.BytesIO(r.read())).convert("RGBA")


_frames = {}


def repack(direction, tmpl):
    p = os.path.join(CHEF, f"chef_{direction}.png")
    old = Image.open(p).convert("RGBA")
    if old.width == NEW_COLS * CELL:
        old = old.crop((0, 0, OLD_COLS * CELL, old.height))   # chạy lại: bỏ cột thừa
    new = Image.new("RGBA", (NEW_COLS * CELL, ROWS * CELL))
    for r in range(ROWS):
        for c in range(OLD_COLS):
            new.paste(old.crop((c * CELL, r * CELL, (c + 1) * CELL, (r + 1) * CELL)), (c * CELL, r * CELL))
    idle = old.crop((0, 0, CELL, CELL))
    feet = idle.getbbox()[3]
    cx = (idle.getbbox()[0] + idle.getbbox()[2]) / 2.0
    if tmpl.startswith("mirror:"):   # hướng lật: dùng frame của hướng đối xứng
        frames = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in _frames[tmpl[7:]]]
    else:
        frames = [get(tmpl.replace("{i}", str(i))) for i in range(8)]
    _frames[direction] = frames
    # canh chung cho cả chu kỳ: chân thấp nhất của chuỗi trùng chân idle, tâm ngang theo frame 0
    low = max(f.getbbox()[3] for f in frames)
    b0 = frames[0].getbbox()
    dx = int(round(cx - (b0[0] + b0[2]) / 2.0))
    dy = feet - low
    new.paste(Image.new("RGBA", (NEW_COLS * CELL, CELL)), (0, CELL))
    for i, f in enumerate(frames):
        cell = Image.new("RGBA", (CELL, CELL))
        cell.alpha_composite(f, (dx, dy))
        new.paste(cell, (i * CELL, CELL))
    new.save(p)
    print("packed", direction)


def fix_tscn():
    p = os.path.join(ROOT, "scenes", "player", "player.tscn")
    s = open(p, encoding="utf-8").read()
    if "hframes = 8" in s:
        return
    s = s.replace("hframes = 6\nvframes = 7", "hframes = 8\nvframes = 7")

    def remap(m):
        vals = [int(v) for v in m.group(2).split(",") if v.strip()]
        return m.group(1) + ", ".join(str((v // OLD_COLS) * NEW_COLS + v % OLD_COLS) for v in vals) + "]"

    # chỉ các track Sprite3D:frame
    out, pos = [], 0
    for m in re.finditer(r'tracks/(\d+)/path = NodePath\("Sprite3D:frame"\)', s):
        k = s.find('"values": [', m.end())
        e = s.find("]", k)
        out.append(s[pos:k])
        out.append(remap(re.match(r'("values": \[)([^\]]*)', s[k:e + 1])))
        pos = e + 1
    out.append(s[pos:])
    s = "".join(out)
    # run: 8 frame, 0.06 s/frame
    s = s.replace('"times": PackedFloat32Array(0, 0.08, 0.16, 0.24, 0.32, 0.4),\n"transitions": PackedFloat32Array(1, 1, 1, 1, 1, 1),\n"update": 1,\n"values": [8, 9, 10, 11, 12, 13]',
                  '"times": PackedFloat32Array(0, 0.06, 0.12, 0.18, 0.24, 0.3, 0.36, 0.42),\n"transitions": PackedFloat32Array(1, 1, 1, 1, 1, 1, 1, 1),\n"update": 1,\n"values": [8, 9, 10, 11, 12, 13, 14, 15]')
    open(p, "w", encoding="utf-8").write(s)
    print("tscn fixed", "values\": [8, 9, 10, 11, 12, 13, 14, 15]" in s)


urls = json.load(open(sys.argv[1]))
for d, t in urls.items():
    repack(d, t)
fix_tscn()
