"""Mẫu style mới (2D pixel top-down): ghép sprite có sẵn lên nền 320x180, khoá palette, phóng x4 để xem.
Chỉ là ảnh duyệt style, chưa đụng vào game. Dùng: python tools/style_sample_2d.py
Ra: docs/art_tests/style2d_sample.png (+ style2d_before_after.png)"""
import random
import sys
from PIL import Image, ImageDraw

random.seed(7)
W, H, SC = 320, 180, 4
SP = 'assets/sprites/'

# Bảng 18 màu, lấy từ lilchef.hex (Endesga 32)
HEX = ('181425 262b44 3a4466 5a6988 ffffff 193c3e 265c42 3e8948 63c74d fee761 feae34 '
       'f77622 e43b44 a22633 ead4aa e4a672 68386c b55088 733e39 3e2731').split()
PAL = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in HEX]
C = dict(zip(['ink', 'navy', 'slate', 'steel', 'white', 'deep', 'pine', 'grass', 'lime', 'lemon', 'gold',
              'orange', 'red', 'wine', 'cream', 'sand', 'plum', 'pink', 'rust', 'soil'], PAL))
DARK = '--dark' in sys.argv
# màu nền: sáng (mặc định) / tối (đất sẫm, cỏ đêm)
G = dict(C)
if DARK:
    G.update(grass=C['pine'], lime=C['grass'], pine=C['deep'], sand=C['soil'], cream=C['rust'],
             orange=C['ink'], wine=C['red'], deep=C['ink'])


def near(c):
    return min(PAL, key=lambda p: (p[0] - c[0]) ** 2 * 2 + (p[1] - c[1]) ** 2 * 4 + (p[2] - c[2]) ** 2 * 3)


def lock(im):
    """Quy mọi pixel về bảng màu, alpha 0/255."""
    im = im.convert('RGBA')
    px = im.load()
    cache = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                k = (r, g, b)
                if k not in cache:
                    cache[k] = near(k)
                px[x, y] = cache[k] + (255,)
    return im


def outline(im, col=C['ink']):
    """Viền 1 px quanh sprite (chỉ chỗ còn thiếu)."""
    im = im.copy()
    src = im.load()
    out = Image.new('RGBA', (im.width + 2, im.height + 2))
    out.paste(im, (1, 1))
    o = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if o[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                sx, sy = x + dx - 1, y + dy - 1
                if 0 <= sx < im.width and 0 <= sy < im.height and src[sx, sy][3]:
                    o[x, y] = col + (255,)
                    break
    return out


def frame(path, fw, fh, col=0, row=0):
    im = Image.open(SP + path).convert('RGBA').crop((col * fw, row * fh, col * fw + fw, row * fh + fh))
    return im.crop(im.getbbox())


# ---------- nền: cỏ + bãi đất trống ----------
bg = Image.new('RGBA', (W, H), G['grass'] + (255,))
p = bg.load()
cx, cy = W * 0.52, H * 0.55
noise = [[random.random() for _ in range(W // 4 + 2)] for _ in range(H // 4 + 2)]


def inside(x, y):
    n = noise[y // 4][x // 4] * 14
    return ((x - cx) / 118) ** 2 + ((y - cy) / 62) ** 2 < 1 - n / 100


for y in range(H):
    for x in range(W):
        if inside(x, y):
            p[x, y] = G['sand'] + (255,)
# mép cỏ: 1 px viền đậm phía bãi đất + 1 px sáng phía cỏ
edge = bg.copy().load()
for y in range(1, H - 1):
    for x in range(1, W - 1):
        if edge[x, y][:3] == G['sand'] and edge[x, y - 1][:3] == G['grass']:
            p[x, y] = G['pine'] + (255,)
        elif edge[x, y][:3] == G['grass'] and any(edge[x + dx, y + dy][:3] == G['sand'] for dx, dy in ((1, 0), (-1, 0), (0, 1))):
            p[x, y] = G['lime'] + (255,)
d = ImageDraw.Draw(bg)
# đốm cỏ chữ V, vệt cỏ tối
for _ in range(260):
    x, y = random.randrange(W), random.randrange(H)
    if inside(x, y) or inside(min(x + 3, W - 1), min(y + 3, H - 1)):
        continue
    if random.random() < 0.6:
        d.point([(x, y), (x + 2, y), (x + 1, y + 1)], G['lime'])
    else:
        d.point([(x, y), (x + 1, y), (x + 2, y)], G['pine'])
# sỏi, vết nứt trên đất
for _ in range(70):
    x, y = random.randrange(W), random.randrange(H)
    if inside(x, y) and inside(x + 2, y + 2):
        if random.random() < 0.5:
            d.point([(x, y), (x + 1, y)], G['cream'])
        else:
            d.point([(x, y)], G['wine'] if random.random() < 0.2 else G['orange'])

layer = []  # (y_chân, ảnh, x, y)


def put(im, x, y, shadow=True):
    layer.append((y + im.height, im, x, y, shadow))


# props quanh mép bãi
props = [('props/bush_a.png', 14, 34), ('props/bush_b.png', 272, 30), ('props/boulder_a.png', 262, 104),
         ('props/bush_a.png', 6, 112), ('regions/r1_prop_a.png', 22, 50), ('regions/r1_prop_b.png', 250, 128),
         ('props/boulder_b.png', 40, 140), ('props/bush_b.png', 292, 150), ('regions/r1_prop_a.png', 286, 52)]
for path, x, y in props:
    im = Image.open(SP + path).convert('RGBA')
    put(outline(im.crop(im.getbbox())), x, y)

# đầu bếp + quái
chef = frame('chef/chef_south.png', 48, 48)
ce = chef.copy()
ex, ey = ce.width // 2, int(ce.height * 0.36)   # mắt vàng (code yellow)
for xx in (ex - 3, ex + 2):
    ce.putpixel((xx, ey), C['lemon'] + (255,)); ce.putpixel((xx, ey + 1), C['gold'] + (255,))
put(outline(ce, C['steel'] if DARK else C['ink']), 150, 86)
mobs = [('fire_chili.png', 0, 0, 108, 66), ('fire_chili.png', 1, 1, 200, 98), ('spore_shroom.png', 0, 0, 92, 108),
        ('lightning_corn.png', 1, 0, 214, 58), ('lightning_corn.png', 2, 1, 236, 86), ('spore_shroom.png', 2, 0, 160, 128)]
if '--wolf' in sys.argv:   # thú hoang thay cho rau củ biết đi
    def wolf(k, dr):
        im = Image.open('art_src/beasts/fire_wolf_%s_%s.png' % (k, dr)).convert('RGBA')
        return im.crop(im.getbbox())
    for k, dr, x, y in (('B', 'south-east', 96, 62), ('B', 'south-west', 206, 52), ('A', 'south-west', 214, 100),
                       ('A', 'south-east', 84, 104), ('B', 'south', 180, 124)):
        put(wolf(k, dr), x, y)
else:
    for path, c, r, x, y in mobs:
        put(outline(frame(path, 32, 32, c, r)), x, y)

# bóng: elip phẳng 1 màu (đất -> cam đậm, cỏ -> thông)
for foot, im, x, y, sh in sorted(layer, key=lambda t: t[0]):
    if sh:
        w = max(8, im.width - 6)
        sx, sy = x + (im.width - w) // 2, foot - 3
        for yy in range(sy, sy + 4):
            for xx in range(sx, sx + w):
                if 0 <= xx < W and 0 <= yy < H and ((xx - sx - w / 2 + .5) / (w / 2)) ** 2 + ((yy - sy - 1.5) / 2) ** 2 <= 1:
                    base = p[xx, yy][:3]
                    p[xx, yy] = (G['orange'] if base in (G['sand'], G['cream']) else G['deep']) + (255,)
for foot, im, x, y, sh in sorted(layer, key=lambda t: t[0]):
    bg.alpha_composite(im, (x, y))

# vệt chém + tia trúng đòn (trắng 1 px)
for i in range(12):   # vệt chém cung, đầu dày đuôi mảnh
    a = i / 11
    x, y = int(166 + 30 * a), int(80 + 14 * (a - .5) ** 2 * 4)
    d.point([(x, y)] + ([(x, y + 1)] if a > .4 else []), C['white'] if a > .25 else C['cream'])
for dx, dy in ((5, 0), (4, -3), (3, 4), (-4, -3), (-5, 1)):
    d.line([(123 + dx, 76 + dy), (123 + dx * 2, 76 + dy * 2)], C['white'])
# hạt rơi
orb = outline(Image.open(SP + 'orb_star.png').convert('RGBA'))
bg.alpha_composite(orb, (140, 120))

# ---------- HUD ----------
heart, heart_e = (Image.open(SP + f).convert('RGBA') for f in ('heart.png', 'heart_empty.png'))
for i in range(5):
    bg.alpha_composite(heart if i < 4 else heart_e, (6 + i * 15, 5))


def diamond(cx, cy, r, fill, rim):
    pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
    d.polygon(pts, fill=C['ink'])
    pts2 = [(cx, cy - r + 1), (cx + r - 1, cy), (cx, cy + r - 1), (cx - r + 1, cy)]
    d.polygon(pts2, fill=fill, outline=rim)


icons = ['icon_cherry_tart.png', 'icon_storm_stew.png', 'icon_thunder_popcorn.png']
for i, ic in enumerate(icons):
    x = W // 2 + (i - 1) * 30
    diamond(x, H - 18, 14, C['navy'], C['gold'] if i == 0 else C['steel'])
    bg.alpha_composite(Image.open(SP + ic).convert('RGBA'), (x - 8, H - 26))
# hạt cườm trang trí hai bên
for sgn in (-1, 1):
    for k in range(3):
        x = W // 2 + sgn * (50 + k * 6)
        d.point([(x, H - 18), (x - 1, H - 18), (x + 1, H - 18), (x, H - 19), (x, H - 17)], C['ink'])
        d.point([(x, H - 18)], C['gold'] if k == 0 else C['steel'])
# thanh lửa chảo (góc phải trên)
d.rectangle([W - 70, 7, W - 7, 12], fill=C['ink'])
d.rectangle([W - 69, 8, W - 8 - 18, 11], fill=C['orange'])
d.line([(W - 69, 8), (W - 8 - 18, 8)], fill=C['gold'])
d.polygon([(W - 74, 9), (W - 71, 6), (W - 68, 9), (W - 71, 15)], fill=C['red'], outline=C['ink'])

bg = lock(bg)
big = bg.resize((W * SC, H * SC), Image.NEAREST)
big.save('docs/art_tests/style2d_sample%s%s.png' % ('_dark' if DARK else '', '_wolf' if '--wolf' in sys.argv else ''))
if DARK:
    sys.exit()

# so sánh trước / sau
old = Image.open('docs/art_tests/campfire_run.png').convert('RGBA')
old = old.resize((W * 2, int(old.height * W * 2 / old.width)), Image.NEAREST)
cmp_ = Image.new('RGBA', (W * 4 + 8, max(old.height, H * 2)), C['ink'] + (255,))
cmp_.paste(old, (0, 0))
cmp_.paste(bg.resize((W * 2, H * 2), Image.NEAREST), (W * 2 + 8, 0))
cmp_.save('docs/art_tests/style2d_before_after.png')
print('ok', len(set(bg.getdata())), 'màu')
