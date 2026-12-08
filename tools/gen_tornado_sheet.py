"""Lốc xoáy trắng của Sói Lửa thành sprite sheet (đúng hình trong fire_wolf_skill.gif mà người dùng thích).
8 khung xoay vòng, ô 64x56, vẽ 1:1 (0.036 m/px). Dùng: python tools/gen_tornado_sheet.py
Ra: assets/sprites/vfx/wolf_tornado.png"""
import math
from PIL import Image, ImageDraw

CW, CH, N = 64, 56, 8
WHITE, PALE, STEEL, ORANGE = (255, 255, 255), (192, 203, 220), (90, 105, 136), (247, 118, 34)


def tornado(d, cx, top, bot, ph):
    n = max(3, (bot - top) // 4)
    for k in range(n + 1):
        y = top + (bot - top) * k // n
        w = int(22 - 18 * k / n)
        h = max(2, w // 3)
        sway = int(3 * ((k + ph) % 4 - 1.5) / 1.5) if k > n // 2 else 0
        box = [cx - w + sway, y - h, cx + w + sway, y + h]
        st = (ph * 45 + k * 45) % 360   # 8 khung = đúng một vòng -> lặp liền
        d.arc(box, st + 180, st + 300, fill=STEEL)
        d.arc(box, st, st + 130, fill=WHITE, width=2 if w > 9 else 1)
        d.arc(box, st + 140, st + 175, fill=PALE)
    for j in range(6):
        t = (ph / N + j / 6) % 1
        yy = top + int((bot - top) * ((j * 37) % 100) / 100)
        ww = int(22 - 18 * (yy - top) / max(1, bot - top)) + 3
        xx = cx + int(ww * math.cos(t * 6.283))
        d.point([(xx, yy), (xx + 1, yy)], WHITE if j % 3 else ORANGE)
    for j in range(3):
        yy = top + 6 + j * (bot - top) // 3
        sgn = (-1) ** (ph + j)
        sx = sgn * (24 + (ph * 3 + j * 3) % 4)
        d.line([(cx + sx, yy), (cx + sx + sgn * 4, yy)], fill=PALE)


sheet = Image.new('RGBA', (CW * N, CH))
for f in range(N):
    cell = Image.new('RGBA', (CW, CH))
    tornado(ImageDraw.Draw(cell), CW // 2, 7, CH - 4, f)
    sheet.paste(cell, (f * CW, 0))
sheet.save('assets/sprites/vfx/wolf_tornado.png')
print(sheet.size)
