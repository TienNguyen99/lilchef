"""Tải các candidate của một object PixelLab (review) và lưu theo tên.
python -I tools/fetch_px_batch.py <object_id> <out_dir> name0 name1 ...   (tên "-" = bỏ qua)
--sheet <png> : chỉ ghép tất cả candidate (0..N-1) thành một ảnh để xem nhanh.
"""
import sys, urllib.request, io
from PIL import Image

BASE = "https://backblaze.pixellab.ai/file/pixellab-characters/objects/e3c892c9-e8cc-49cc-bc42-eba0990dcc43/{}/rotations/frame_{}.png"


def get(oid, i):
    req = urllib.request.Request(BASE.format(oid, i), headers={"User-Agent": "curl/8.0"})
    with urllib.request.urlopen(req) as r:
        return Image.open(io.BytesIO(r.read())).convert("RGBA")


def main():
    a = sys.argv[1:]
    if a and a[0] == "--sheet":
        out, oid, n = a[1], a[2], int(a[3])
        ims = [get(oid, i) for i in range(n)]
        w = ims[0].width
        cols = min(n, 8)
        rows = (n + cols - 1) // cols
        s = Image.new("RGBA", (cols * (w + 4), rows * (w + 4)), (99, 199, 77, 255))
        for i, im in enumerate(ims):
            s.alpha_composite(im, ((i % cols) * (w + 4), (i // cols) * (w + 4)))
        k = max(1, 600 // s.width)
        s.resize((s.width * k, s.height * k), Image.NEAREST).save(out)
        return
    oid, out_dir, names = a[0], a[1], a[2:]
    for i, n in enumerate(names):
        if n != "-":
            get(oid, i).save(f"{out_dir}/{n}.png")
            print("saved", n)


main()
