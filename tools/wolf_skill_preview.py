"""Xem thử chiêu sói lửa: gồng -> tốc biến lên không -> xoáy vòng -> đạp xuống (vòng chấn động).
Chỉ dùng khung có sẵn (art_src/beasts/fire_wolf_A), xoay đúng 90 độ nên không vỡ pixel. Không tốn gen.
Dùng: python tools/wolf_skill_preview.py  ->  docs/art_tests/fire_wolf_skill.gif"""
from PIL import Image, ImageDraw

D = 'art_src/beasts/fire_wolf_A/'
F = 56
W, H, SC = 170, 120, 4
GROUND = 100
INK, SOIL, RUST = (24, 20, 37), (62, 39, 49), (115, 62, 57)
ORANGE, GOLD, LEMON, RED, WHITE, PLUM = (247, 118, 34), (254, 174, 52), (254, 231, 97), (228, 59, 68), (255, 255, 255), (104, 56, 108)


def strip(name):
    s = Image.open(D + name).convert('RGBA')
    return [s.crop((i * F, 0, i * F + F, F)) for i in range(s.width // F)]


idle, pounce = strip('idle_se.png'), strip('pounce_se.png')
frames, durs = [], []


def silhouette(im, col):
    a = im.split()[3]
    s = Image.new('RGBA', im.size, col + (255,))
    s.putalpha(a)
    return s


def base_bg():
    bg = Image.new('RGBA', (W, H), SOIL + (255,))
    d = ImageDraw.Draw(bg)
    for x in range(0, W, 7):   # vệt đất
        d.point([(x + (x * 13) % 5, GROUND + 4 + (x * 7) % 12)], RUST)
    return bg


def shadow(bg, cx, h):
    w = max(6, 26 - h // 3)
    d = ImageDraw.Draw(bg)
    d.ellipse([cx - w // 2, GROUND - 2, cx + w // 2, GROUND + 2], fill=INK)


def emit(bg, ms, shake=0):
    if shake:
        bg = bg.transform(bg.size, Image.AFFINE, (1, 0, shake, 0, 1, -shake), fillcolor=SOIL + (255,))
    frames.append(bg.convert('RGB').resize((W * SC, H * SC), Image.NEAREST))
    durs.append(ms)


def put(bg, im, cx, foot):
    bg.alpha_composite(im, (cx - F // 2, foot - F + 13))


X0, X1 = 45, 110
# 1. đứng rình
for f in idle[:6]:
    bg = base_bg(); shadow(bg, X0, 0); put(bg, f, X0, GROUND); emit(bg, 100)
# 2. gồng (thu mình)
for f in pounce[1:4]:
    bg = base_bg(); shadow(bg, X0, 0); put(bg, f, X0, GROUND); emit(bg, 80)
# 3. tốc biến: chớp trắng, bóng mờ ở chỗ cũ, hiện trên không
lunge = pounce[5]
bg = base_bg(); shadow(bg, X0, 0); put(bg, silhouette(pounce[3], WHITE), X0, GROUND); emit(bg, 50)
AIR = GROUND - 52
for k, col in enumerate((ORANGE, PLUM)):
    bg = base_bg(); shadow(bg, X1, 50)
    ghost = silhouette(pounce[3], col)
    put(bg, ghost, X0, GROUND)
    d = ImageDraw.Draw(bg)
    for t in range(0, 10, 2 + k):   # vệt tốc biến chéo lên
        x = X0 + (X1 - X0) * t // 10; y = GROUND - 20 - (52 * t // 10)
        d.point([(x, y), (x + 1, y)], LEMON if k == 0 else GOLD)
    if k == 1:
        put(bg, silhouette(lunge, WHITE), X1, AIR)
    emit(bg, 50)
# 4. lốc xoáy trắng: sói biến vào lốc (không xoay sprite)
STEEL, PALE = (90, 105, 136), (192, 203, 220)
cy = AIR - F + 13 + F // 2   # tâm sói trên không


def tornado(d, cx, top, bot, ph):
    """Phễu lốc: vòng elip xếp chồng, rộng trên hẹp dưới; cung trước trắng, cung sau xám, khe hở xoay theo ph."""
    n = max(3, (bot - top) // 4)
    for k in range(n + 1):
        y = top + (bot - top) * k // n
        w = int(22 - 18 * k / n)
        h = max(2, w // 3)
        sway = int(3 * ((k + ph) % 4 - 1.5) / 1.5) if k > n // 2 else 0   # đuôi lốc lắc
        box = [cx - w + sway, y - h, cx + w + sway, y + h]
        st = (ph * 70 + k * 45) % 360
        d.arc(box, st + 180, st + 300, fill=STEEL)          # cung sau
        d.arc(box, st, st + 130, fill=WHITE, width=2 if w > 9 else 1)   # cung trước
        d.arc(box, st + 140, st + 175, fill=PALE)
    for j in range(6):   # hạt quay quanh: gió trắng + tàn lửa của sói bên trong
        t = (ph * 0.9 + j / 6) % 1
        yy = top + int((bot - top) * ((j * 37) % 100) / 100)
        ww = int(22 - 18 * (yy - top) / max(1, bot - top)) + 3
        import math
        xx = cx + int(ww * math.cos(t * 6.283))
        d.point([(xx, yy), (xx + 1, yy)], WHITE if j % 3 else ORANGE)
    for j in range(3):   # vệt gió văng ngang
        yy = top + 6 + j * (bot - top) // 3
        sx = (-1) ** (ph + j) * (26 + (ph * 5 + j * 3) % 8)
        d.line([(cx + sx, yy), (cx + sx + (-1) ** (ph + j) * 6, yy)], fill=PALE)


for i in range(10):
    bg = base_bg(); shadow(bg, X1, 50)
    d = ImageDraw.Draw(bg)
    tornado(d, X1, cy - 22, cy + 22, i)
    emit(bg, 45)
# 5. lốc lao xuống: mũi phễu cắm đất, kéo dài thân lốc
for t, (top, bot) in enumerate(((cy - 14, cy + 34), (cy, GROUND - 8), (GROUND - 40, GROUND))):
    bg = base_bg(); shadow(bg, X1, max(0, GROUND - bot))
    d = ImageDraw.Draw(bg)
    tornado(d, X1, top, bot, 10 + t)
    if t == 2:   # bụi tung ở chân lốc
        for k in range(10):
            d.point([(X1 - 20 + k * 4, GROUND - 1 - (k * 3) % 4)], PALE if k % 2 else WHITE)
    emit(bg, 45)
# 6. chạm đất: vòng chấn động + nứt + tàn lửa, rung nhẹ (không đóng băng)
land = pounce[7]
for t in range(7):
    bg = base_bg(); shadow(bg, X1, 0)
    d = ImageDraw.Draw(bg)
    rr = 8 + t * 9
    if t < 6:
        d.ellipse([X1 - rr, GROUND - rr // 3, X1 + rr, GROUND + rr // 3], outline=LEMON if t < 2 else ORANGE if t < 4 else RED, width=2 if t < 3 else 1)
    for a in range(6):   # vết nứt
        dx = (-1) ** a * (6 + a * 4); d.line([(X1, GROUND), (X1 + dx, GROUND + 2 + a % 3)], fill=INK)
    for k in range(8):   # tàn lửa bay lên
        ex = X1 - 30 + k * 8 + (k * 5) % 7; ey = GROUND - 4 - t * (2 + k % 3)
        if t < 6:
            d.point([(ex, ey)], GOLD if k % 2 else ORANGE)
    put(bg, land if t < 4 else pounce[8], X1, GROUND)
    emit(bg, 60 if t < 3 else 90, shake=(2, -2, 1, 0, 0, 0, 0)[t])
for f in idle[:4]:
    bg = base_bg(); shadow(bg, X1, 0); put(bg, f, X1, GROUND); emit(bg, 110)

frames[0].save('docs/art_tests/fire_wolf_skill.gif', save_all=True, append_images=frames[1:], duration=durs, loop=0)
# bảng tĩnh để duyệt nhanh
pick = [7, 9, 11, 13, 16, 20, 22, 23, 24, 26]
sheet = Image.new('RGB', (W * 5, H * 2))
for n, i in enumerate(pick):
    sheet.paste(frames[i].resize((W, H), Image.NEAREST), ((n % 5) * W, (n // 5) * H))
sheet.resize((W * 10, H * 4), Image.NEAREST).save('docs/art_tests/fire_wolf_skill_sheet.png')
print(len(frames), 'frames')
