# Vẽ bản thiết kế phòng iso (nhìn từ trên, 1 ô = 1 m). Phòng 22 x 16 m như arena_half (10.6, 7.6).
from PIL import Image, ImageDraw, ImageFont
S = 34; W, H = 26, 20; OX, OY = 2, 2           # tường bao ngoài 1 ô, thêm viền rừng 1 ô
img = Image.new('RGB', (W * S + 420, H * S + 20), '#14161a'); d = ImageDraw.Draw(img)
F = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 15); FB = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 17)
def cell(x, z, col, out=None):  # x -11..10, z -8..7 (toạ độ ô trong phòng)
    X, Y = (x + 11 + OX) * S, (z + 8 + OY) * S
    d.rectangle([X, Y, X + S - 1, Y + S - 1], fill=col, outline=out)
def ctr(x, z): return ((x + 11 + OX) * S + S / 2, (z + 8 + OY) * S + S / 2)
MUD, MOSS, STONE, WALL, FOREST, DOOR = '#3c372e', '#41452f', '#6f6c62', '#2a2a2e', '#1d241c', '#9fd8d0'
for x in range(-13, 13):
    for z in range(-10, 10): cell(x, z, FOREST)
for x in range(-11, 11):
    for z in range(-8, 8):
        edge = min(x + 11, 10 - x, z + 8, 7 - z)
        cell(x, z, MOSS if edge <= 1 else MUD)
# lối lát đá nối cửa đối diện (chữ thập) + sân giữa
for x in range(-11, 11):
    for z in (-1, 0): cell(x, z, STONE)
for z in range(-8, 8):
    for x in (-1, 0): cell(x, z, STONE)
for x in range(-3, 3):
    for z in range(-3, 3):
        if (x + 0.5) ** 2 + (z + 0.5) ** 2 <= 8.5: cell(x, z, STONE)
# tường đổ nát + 4 cửa giữa tường (rộng 4 m)
for x in range(-12, 12):
    for z in (-9, 8):
        if x not in (-2, -1, 0, 1): cell(x, z, WALL, '#3a3a40')
        else: cell(x, z, DOOR)
for z in range(-9, 9):
    for x in (-12, 11):
        if z not in (-2, -1, 0, 1): cell(x, z, WALL, '#3a3a40')
        else: cell(x, z, DOOR)
# góc chết: đá đổ lấp góc (phòng đọc như hình bo tròn, quái không kẹt góc)
for cx, cz in ((-11, -8), (10, -8), (-11, 7), (10, 7)):
    for dx in range(2):
        for dz in range(2):
            cell(cx + (dx if cx < 0 else -dx), cz + (dz if cz < 0 else -dz), '#55524a', '#2a2a2e')
# cột đổ: 4 góc phần tư, ngoài lối đi -> chia bầy quái, tạo vòng chạy kite
for px, pz in ((-6, -4), (5, -4), (-6, 3), (5, 3)):
    d.ellipse([ctr(px, pz)[0] - 14, ctr(px, pz)[1] - 14, ctr(px, pz)[0] + 14, ctr(px, pz)[1] + 14], fill='#8d897c', outline='#1a1a1a', width=2)
# đèn xanh ngọc: hai bên mỗi cửa -> dẫn mắt tới lối ra
lamps = []
for a, b in ((-3, -8), (2, -8), (-3, 7), (2, 7), (-11, -3), (-11, 2), (10, -3), (10, 2)): lamps.append((a, b))
for a, b in lamps:
    c = ctr(a, b); d.ellipse([c[0] - 34, c[1] - 34, c[0] + 34, c[1] + 34], outline='#3f7f7a', width=1)
    d.ellipse([c[0] - 7, c[1] - 7, c[0] + 7, c[1] + 7], fill='#8dcac7', outline='#0d0d0d')
# chậu lửa ấm ở 4 mép sân giữa (không chặn lối)
for a, b in ((-3, -3), (2, -3), (-3, 2), (2, 2)):
    c = ctr(a, b); d.ellipse([c[0] - 46, c[1] - 46, c[0] + 46, c[1] + 46], outline='#7a5530', width=1)
    d.rectangle([c[0] - 6, c[1] - 6, c[0] + 6, c[1] + 6], fill='#f0a040', outline='#0d0d0d')
# thùng / hòm: sát tường, cạnh cửa, như kho bỏ lại
for a, b in ((-5, -7), (-4, -7), (7, -7), (-10, 5), (-10, 4), (8, 6), (9, 6)):
    c = ctr(a, b); d.rectangle([c[0] - 9, c[1] - 9, c[0] + 9, c[1] + 9], fill='#6a5038', outline='#0d0d0d')
# rừng ngoài tường: cây khô / bụi chỉ ở ngoài vùng đánh
import random; random.seed(3)
for x in range(-13, 13):
    for z in range(-10, 10):
        if (x in (-13, 12) or z in (-10, 9)) and random.random() < 0.55:
            c = ctr(x, z); d.ellipse([c[0] - 10, c[1] - 10, c[0] + 10, c[1] + 10], fill='#2f3a28', outline='#0d0d0d')
# quái vào từ 4 cửa (mũi tên)
for (a, b), (dx, dz) in (((-0.5, -9.5), (0, 1)), ((-0.5, 8.5), (0, -1)), ((-12.5, -0.5), (1, 0)), ((11.5, -0.5), (-1, 0))):
    c = ctr(a, b); e = (c[0] + dx * 60, c[1] + dz * 60)
    d.line([c, e], fill='#d0584a', width=4); d.ellipse([e[0] - 5, e[1] - 5, e[0] + 5, e[1] + 5], fill='#d0584a')
# chú thích
LX = W * S + 20; y = 20
d.text((LX, y), 'BÃI TRỐNG GIỮA RỪNG · 22 × 16 m', font=FB, fill='#e6e1cc'); y += 34
for col, txt in ((STONE, 'Lối mòn đất nện: nối 4 lối ra + sân giữa'), (MUD, 'Bùn: vùng đánh chính'), (MOSS, 'Rêu: dải ẩm sát bờ'),
                 (WALL, 'Bờ đất (xa cao, gần thấp + hàng bụi)'), (DOOR, 'Lối ra rừng (giữa mỗi cạnh)'), ('#55524a', 'Bụi rậm lấp 4 góc'),
                 ('#8d897c', 'Cây cổ thụ: chia bầy, vòng chạy'), ('#8dcac7', 'Đuốc: 2 bên lối ra'),
                 ('#f0a040', '(bỏ) sân giữa để trống'), ('#6a5038', 'Khúc gỗ: cạnh lối ra'),
                 ('#2f3a28', 'Rừng: chỉ ngoài bờ đất'), ('#d0584a', 'Hướng quái tràn vào')):
    d.rectangle([LX, y, LX + 18, y + 18], fill=col, outline='#0d0d0d'); d.text((LX + 28, y + 1), txt, font=F, fill='#d8d4c4'); y += 28
img.save('docs/iso_room_plan.png'); print('ok')
