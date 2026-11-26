"""Đóng gói sprite chef 8 hướng từ PixelLab vào bố cục 6x7 mà player.tscn dùng.

Đầu vào: thư mục chứa <hướng>.png — mỗi file là sheet 'join ... --as rows' của pixelart_workbench
(hàng: idle, run, attack1, attack2, attack3, roll, hurt; ô 32x32, canh trái).
Đầu ra: assets/sprites/chef/chef_<hướng>.png (192x224). Số khung mỗi hàng được lấy mẫu lại
về [4, 6, 6, 6, 6, 6, 2] để khớp các track frame của AnimationPlayer.

    python tools/pack_chef.py <thư mục vào>
"""
import os
import sys

from PIL import Image

CELL = 32
TARGET = [4, 6, 6, 6, 6, 6, 2]
DIRS = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites", "chef")


def frames_of_row(sheet: Image.Image, row: int) -> list:
    out = []
    for c in range(sheet.width // CELL):
        f = sheet.crop((c * CELL, row * CELL, (c + 1) * CELL, (row + 1) * CELL))
        if f.getbbox() is None:
            break
        out.append(f)
    return out


def main(src: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    for d in DIRS:
        sheet = Image.open(os.path.join(src, d + ".png")).convert("RGBA")
        out = Image.new("RGBA", (6 * CELL, 7 * CELL))
        for r, want in enumerate(TARGET):
            fr = frames_of_row(sheet, r) or frames_of_row(sheet, 0)
            for i in range(want):
                f = fr[min(len(fr) - 1, int(i * len(fr) / want))]
                out.paste(f, (i * CELL, r * CELL))
        out.save(os.path.join(OUT, "chef_%s.png" % d))
        print(d, [len(frames_of_row(sheet, r)) for r in range(7)])


if __name__ == "__main__":
    main(sys.argv[1])
