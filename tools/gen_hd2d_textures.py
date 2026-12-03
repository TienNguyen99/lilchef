"""Texture pixel cho thế giới 3D kiểu HD-2D (Endesga 32, 1 texel = 0.036 m, tile 32px = 1.152 m).
python -I tools/gen_hd2d_textures.py  -> assets/textures/hd2d/*.png
"""
import os, random
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "hd2d")
os.makedirs(OUT, exist_ok=True)
C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in dict(
    cream="ead4aa", peach="e8b796", tan="e4a672", wood="c28569", brown="b86f50", dark="733e39", deep="3e2731",
    yellow="feae34", pale="fee761", orange="f77622", grey="8b9bb4", slate="5a6988", navy="3a4466", ink="262b44",
    light="c0cbdc", white="ffffff", green="63c74d", mid="3e8948", forest="265c42", teal="193c3e", red="be4a2f",
    sky="2ce8f5", blue="0099db").items()}
R = random.Random(7)


def save(im, n):
    im.save(os.path.join(OUT, n + ".png"))


def plaster():
    im = Image.new("RGBA", (32, 32), C["cream"])
    for _ in range(40):
        im.putpixel((R.randrange(32), R.randrange(32)), C["peach"])
    for _ in range(6):
        x, y = R.randrange(31), R.randrange(31)
        im.putpixel((x, y), C["tan"])
    save(im, "plaster")


def beam():
    im = Image.new("RGBA", (8, 32), C["dark"])
    for y in range(32):
        im.putpixel((1, y), C["brown"])
        if y % 9 == 3:
            im.putpixel((5, y), C["deep"])
    save(im, "beam")


def thatch():
    im = Image.new("RGBA", (32, 32), C["tan"])
    for y in range(32):
        row = y % 8
        for x in range(32):
            if row == 7:
                c = C["dark"] if (x + y) % 3 else C["wood"]
            elif row == 6:
                c = C["wood"]
            elif (x * 7 + y * 3 + (y // 8) * 5) % 5 == 0:
                c = C["yellow"]
            elif (x * 3 + y) % 11 == 0:
                c = C["pale"]
            else:
                c = C["tan"]
            im.putpixel((x, y), c)
    save(im, "thatch")


def stone():
    im = Image.new("RGBA", (32, 32), C["slate"])
    y = 0
    while y < 32:
        h = R.choice([6, 7, 8])
        x = -R.randrange(8)
        while x < 32:
            w = R.choice([8, 10, 12])
            for yy in range(y + 1, min(32, y + h)):
                for xx in range(max(0, x + 1), min(32, x + w)):
                    top = yy == y + 1
                    im.putpixel((xx, yy), C["light"] if top else (C["grey"] if yy < y + h - 2 else C["slate"]))
            x += w
        y += h
    save(im, "stone")


def door():   # 26 x 44 px = 0.94 x 1.58 m
    w, h = 26, 44
    im = Image.new("RGBA", (w, h), C["deep"])
    for y in range(2, h):
        for x in range(2, w - 2):
            im.putpixel((x, y), C["brown"] if (x - 2) % 5 else C["dark"])
    for x in range(2, w - 2):
        im.putpixel((x, 12), C["dark"])
        im.putpixel((x, 32), C["dark"])
    im.putpixel((w - 7, 24), C["yellow"])
    im.putpixel((w - 7, 25), C["orange"])
    save(im, "door")


def window():  # 22 x 18 px
    w, h = 22, 18
    im = Image.new("RGBA", (w, h), C["dark"])
    for y in range(2, h - 3):
        for x in range(2, w - 2):
            c = C["navy"] if (x + y) % 7 else C["slate"]
            if x == w // 2 or y == (h - 3) // 2 + 1:
                c = C["dark"]
            im.putpixel((x, y), c)
    for x in range(0, w):
        im.putpixel((x, h - 3), C["brown"])
        im.putpixel((x, h - 2), C["dark"])
    # chậu hoa dưới cửa sổ
    for x in range(3, w - 3, 3):
        im.putpixel((x, h - 1), C["red"])
    save(im, "window")


def grass_blade():   # 12 x 16 px, vài lá cỏ
    w, h = 12, 16
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for bx, top, lean in [(2, 3, 1), (5, 0, -1), (8, 4, 1), (10, 7, -1), (4, 6, 0)]:
        for y in range(top, h):
            t = (y - top) / max(1, h - top)
            x = int(round(bx + lean * (1 - t) * 1.5))
            c = C["green"] if y < top + 4 else (C["mid"] if y < h - 4 else C["forest"])
            if 0 <= x < w:
                im.putpixel((x, y), c)
    save(im, "grass_blade")


def sand():
    im = Image.new("RGBA", (32, 32), C["peach"])
    for _ in range(60):
        im.putpixel((R.randrange(32), R.randrange(32)), C["cream"])
    for _ in range(25):
        im.putpixel((R.randrange(32), R.randrange(32)), C["tan"])
    save(im, "sand")


for f in (plaster, beam, thatch, stone, door, window, grass_blade, sand):
    f()
print("ok", sorted(os.listdir(OUT)))
