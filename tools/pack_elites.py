"""Tải ZIP object tinh anh từ PixelLab, ghép sheet 8x4 ô 56 px: hàng 0 idle, 1 walk, 2 wind (gồng), 3 hurt (4 khung).
    python -I tools/pack_elites.py
"""
import io, os, urllib.request, zipfile
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
CELL = 56
ELITES = {
    "blast_cherry": "9f8a7c1b-2339-4dec-8bd6-1a344fa2901f",
    "lightning_corn": "39d45d5f-4dd6-4881-8a54-351e8e47bff2",
    "fire_chili": "1f7395a0-b7d3-48e5-a614-0e972dad82e5",
    "spore_shroom": "488b8b85-c099-441f-aea2-51aed5cdc8f1",
}


def row_of(anim):
    if anim.startswith("idle"):
        return 0
    if anim.startswith("hit_reaction"):
        return 3
    if "walk" in anim:
        return 1
    return 2


for name, oid in ELITES.items():
    req = urllib.request.Request("https://api.pixellab.ai/mcp/objects/%s/download" % oid, headers={"User-Agent": "lilchef-tools"})
    z = zipfile.ZipFile(io.BytesIO(urllib.request.urlopen(req, timeout=60).read()))
    sheet = Image.new("RGBA", (CELL * 8, CELL * 4))
    rows = set()
    for f in sorted(z.namelist()):
        if not f.startswith("animations/") or not f.endswith(".png"):
            continue
        anim = f.split("/")[1]
        i = int(f.rsplit("frame_", 1)[1][:3])
        r = row_of(anim)
        rows.add(r)
        im = Image.open(z.open(f)).convert("RGBA")
        assert im.size == (CELL, CELL), (f, im.size)
        sheet.paste(im, (i * CELL, r * CELL))
    assert rows == {0, 1, 2, 3}, (name, rows)
    out = os.path.join(ROOT, "assets/characters/mobs/elite_%s.png" % name)
    sheet.save(out)
    print("saved", out)
