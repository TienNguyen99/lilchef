# Vẽ bản thiết kế vùng 1 (Rừng Pháo Nổ): đường đi 7 điểm + mặt bằng 3 khu đầu (nhìn từ trên, 1 ô = 1 m).
# python tools/draw_region1_plan.py -> docs/region1_plan.png
from PIL import Image, ImageDraw, ImageFont
F = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 14)
FB = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 16)
FT = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 20)
BG, FOREST, BANK, GROUND, TRAIL, GAP = '#14161a', '#1d241c', '#4a3f33', '#3a352d', '#57503f', '#9fd8d0'
LOG, BUSH, EMBER, STONE, POT, MOUND, THORN = '#7a6a55', '#c2453a', '#e07a2a', '#8a877c', '#d8c070', '#55603a', '#6a8a3a'
S = 13                     # px mỗi mét trong mặt bằng
RW, RH = 32, 22            # sân 32 x 22 m
img = Image.new('RGB', (1500, 1060), BG); d = ImageDraw.Draw(img)

# ---- đường đi 7 điểm
d.text((30, 18), 'VÙNG 1: RỪNG PHÁO NỔ: đường đi', font=FT, fill='#e8e2d0')
nodes = {1: (190, 900, 'Bìa Rừng', 'Dọn khu'), 2: (190, 780, 'Bãi Pháo Hoa', 'Hái nóng'),
         3: (190, 660, 'Suối Than', 'Giữ nồi'), 4: (190, 540, 'Lửa Trại', 'đổi món, chọn ngả'),
         '5a': (90, 410, 'Hang Lợn Mẹ', 'Đuổi bắt'), '5b': (290, 410, 'Đồi Sét', 'Dọn khu'),
         6: (190, 280, 'Cổng Gai', 'Tinh anh'), 7: (190, 150, 'Sân Tiệc Lửa', 'Bếp Trưởng')}
edges = [('g', 1), (1, 2), (2, 3), (3, 4), (4, '5a'), (4, '5b'), ('5a', 6), ('5b', 6), (6, 7)]
nodes['g'] = (190, 1010, 'Cổng làng', '')
for a, b in edges:
    d.line([nodes[a][:2], nodes[b][:2]], fill='#6b6555', width=3)
col = {4: '#e0a040', 6: '#b070d0', 7: '#e04a3a', 'g': '#8a8a8a'}
for k, (x, y, n, m) in nodes.items():
    c = col.get(k, '#d8cfb4')
    d.ellipse([x - 16, y - 16, x + 16, y + 16], fill=c, outline='#14161a', width=2)
    d.text((x, y), str(k) if k != 'g' else '', font=FB, fill='#14161a', anchor='mm')
    d.text((x + 24, y - 10), n, font=FB, fill='#e8e2d0')
    if m: d.text((x + 24, y + 9), m, font=F, fill='#a8a090')

# ---- mặt bằng khu
def room(ox, oy, title, sub, draw_feature):
    d.text((ox, oy - 46), title, font=FT, fill='#e8e2d0'); d.text((ox, oy - 22), sub, font=F, fill='#a8a090')
    W, H = (RW + 4) * S, (RH + 4) * S
    d.rectangle([ox, oy, ox + W, oy + H], fill=FOREST)
    d.rectangle([ox + S, oy + S, ox + W - S, oy + H - S], fill=BANK)
    d.rectangle([ox + 2 * S, oy + 2 * S, ox + W - 2 * S, oy + H - 2 * S], fill=GROUND)
    cx, cy = ox + W / 2, oy + H / 2
    P = lambda x, z: (cx + x * S, cy + z * S)     # x -16..16, z -11..11 (z âm = bắc)
    def rect(x0, z0, x1, z1, c, o=None): d.rectangle([*P(x0, z0), *P(x1, z1)], fill=c, outline=o)
    rect(-2, 11, 2, 13, GAP); d.text(P(0, 12), 'vào', font=F, fill='#14161a', anchor='mm')
    draw_feature(P, rect)
    return P

def gap_n(P, rect, x=0, label='ra'):
    rect(x - 2, -13, x + 2, -11, GAP); d.text(P(x, -12), label, font=F, fill='#14161a', anchor='mm')

def f1(P, rect):           # Bìa Rừng: 3 khúc gỗ ngang chặn húc
    gap_n(P, rect, 0, 'ra')
    for x0, z0, x1 in [(-12, -4, -4), (4, -4, 12), (-5, 4, 5)]:
        rect(x0, z0, x1, z0 + 1, LOG, '#2a241c')
    d.text(P(-8, 7.5), 'lợn húc vào gỗ = choáng', font=F, fill='#e8e2d0', anchor='mm')
    d.text(P(0, -7.5), 'núp sau gỗ, phản đòn', font=F, fill='#e8e2d0', anchor='mm')

def f2(P, rect):           # Bãi Pháo Hoa: 2 hàng bụi pháo, quả hái ở cuối hàng
    gap_n(P, rect, -8, 'ra A'); gap_n(P, rect, 8, 'ra B')
    for z in (-4, 4):
        for x in range(-11, 12, 3):
            d.ellipse([*P(x - 0.9, z - 0.9), *P(x + 0.9, z + 0.9)], fill=BUSH, outline='#5a1a14')
    d.text(P(0, 0), 'dụ lợn húc vào bụi: nổ dây chuyền', font=F, fill='#e8e2d0', anchor='mm')
    d.text(P(0, 8.3), 'sương khép dần từ mép sân', font=F, fill='#a8c0c8', anchor='mm')

def f3(P, rect):           # Suối Than: suối chéo, 3 đá kê, nồi trên gò giữa
    gap_n(P, rect, 10, 'ra')
    for t in range(0, 60):
        x = -16 + t * 32 / 60; z = -11 + t * 22 / 60
        d.ellipse([*P(x - 1.3, z - 1.3), *P(x + 1.3, z + 1.3)], fill=EMBER)
    for x, z in [(-9, -6), (0, 0), (9, 6)]:
        d.ellipse([*P(x - 1, z - 1), *P(x + 1, z + 1)], fill=STONE, outline='#2a2a2a')
    d.ellipse([*P(-3, 3), *P(1, 7)], fill=MOUND); d.ellipse([*P(-1.6, 4.4), *P(-0.4, 5.6)], fill=POT)
    d.text(P(-1, 8.5), 'nồi trên gò', font=F, fill='#e8e2d0', anchor='mm')
    d.text(P(7, -5), 'kỳ nhông bò lên từ suối', font=F, fill='#e8e2d0', anchor='mm')
    d.text(P(-9, -3.5), 'chặn ở 3 đá kê', font=F, fill='#e8e2d0', anchor='mm')

room(520, 90, '1  Bìa Rừng: Dọn khu', '2 đợt lợn, 8-14 con / đợt', f1)
room(520, 540, '2  Bãi Pháo Hoa: Hái nóng', 'gom 5 quả pháo tươi trước khi sương khép', f2)
room(1010, 90, '3  Suối Than: Giữ nồi', 'giữ nồi 60 s, kỳ nhông nhắm vào nồi', f3)

# chú thích
lx, ly = 1010, 560
d.text((lx, ly), 'Chú thích (1 ô = 1 m, sân 32 x 22 m)', font=FB, fill='#e8e2d0')
for i, (c, n) in enumerate([(FOREST, 'rừng ngoài sân (trang trí)'), (BANK, 'bờ đất / bụi rậm: ranh giới'),
                            (GROUND, 'sân đánh'), (GAP, 'khe vào / ra (biển báo điểm kế)'), (LOG, 'khúc gỗ đổ: chặn húc'),
                            (BUSH, 'bụi pháo: nổ khi trúng húc / chém sai'), (EMBER, 'suối than: bỏng, kỳ nhông sinh ra'),
                            (STONE, 'đá kê qua suối'), (MOUND, 'gò đất'), (POT, 'nồi ninh')]):
    y = ly + 30 + i * 26
    d.rectangle([lx, y, lx + 20, y + 18], fill=c, outline='#555'); d.text((lx + 30, y + 1), n, font=F, fill='#c8c0b0')
d.text((lx, ly + 310), 'Mỗi khu chỉ 1 địa hình đặc trưng làm đổi cách đánh.', font=F, fill='#a8a090')
d.text((lx, ly + 330), 'Mọi trang trí khác nằm ngoài bờ đất.', font=F, fill='#a8a090')
img.save('docs/region1_plan.png'); print('docs/region1_plan.png')
