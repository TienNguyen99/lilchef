# Ghép sheet đầu bếp isometric: 8 hàng hướng màn hình (Đ, ĐN, N, TN, T, TB, B, ĐB) x 33 cột ô 68 px:
# cột 0 đứng, 1-8 đi (lấy từ chef_iso.png cũ), 9-16 vung cận chiến, 17-24 ném, 25-32 lướt.
# PixelLab vẽ 5 hướng (nam, đông nam, đông, đông bắc, bắc); TN, T, TB là bản lật gương của ĐN, Đ, ĐB.
# python tools/build_chef_iso.py <zip nhân vật Iso Chef> <chef_iso.png cũ> <png ra>
import sys, zipfile, io
from PIL import Image, ImageOps
zp, old_p, out = sys.argv[1], sys.argv[2], sys.argv[3]
C = 68
z = zipfile.ZipFile(zp)
names = z.namelist()
def anim(a, d):
    fs = sorted(n for n in names if f'/animations/{a}/{d}/' in n)
    return [Image.open(io.BytesIO(z.read(n))).convert('RGBA') for n in fs][:8]
old = Image.open(old_p).convert('RGBA')
# hàng sheet -> (hướng PixelLab, lật gương)
ROWS = [('east', False), ('south-east', False), ('south', False), ('south-east', True),
        ('east', True), ('north-east', True), ('north', False), ('north-east', False)]
sheet = Image.new('RGBA', (C * 33, C * 8))
for r, (d, mir) in enumerate(ROWS):
    sheet.paste(old.crop((0, r * C, 9 * C, (r + 1) * C)), (0, r * C))
    for k, a in enumerate(('swing', 'throw', 'dash')):
        fs = anim(a, d)
        # khung có vệt chém / vạch tốc độ dính liền thân (không tách được): thay bằng khung kề bên
        if a == 'swing' and len(fs) > 5: fs[5] = fs[4]
        if a == 'dash' and len(fs) > 3: fs[2] = fs[3]
        for j in range(8):
            f = fs[j % len(fs)]
            if f.size != (C, C):
                g = Image.new('RGBA', (C, C)); g.paste(f, ((C - f.width) // 2, (C - f.height) // 2), f); f = g
            if mir: f = ImageOps.mirror(f)
            sheet.paste(f, ((9 + k * 8 + j) * C, r * C), f)
# Bỏ hiệu ứng vẽ sẵn (vệt chém, vạch tốc độ, vật ném): mỗi ô động tác chỉ giữ mảng điểm ảnh liền lớn nhất
# (thân người). Trail / impact làm bằng node shader trong game theo đường lưỡi vũ khí.
def body_only(im):
    px = im.load(); W, H = im.size; seen = set(); comps = []
    for y in range(H):
        for x in range(W):
            if px[x, y][3] > 0 and (x, y) not in seen:
                st = [(x, y)]; seen.add((x, y)); comp = []
                while st:
                    a, b = st.pop(); comp.append((a, b))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            q = (a + dx, b + dy)
                            if 0 <= q[0] < W and 0 <= q[1] < H and q not in seen and px[q][3] > 0:
                                seen.add(q); st.append(q)
                comps.append(comp)
    if len(comps) < 2: return im
    keep = set(max(comps, key=len))
    o = im.copy(); po = o.load()
    for c in comps:
        if len(c) < len(keep):
            for q in c: po[q] = (0, 0, 0, 0)
    return o
for r in range(8):
    for col in range(9, 33):
        box = (col * C, r * C, (col + 1) * C, (r + 1) * C)
        cell = body_only(sheet.crop(box))
        sheet.paste(Image.new('RGBA', (C, C)), box); sheet.paste(cell, box[:2])
sheet.save(out); print(out, sheet.size)
