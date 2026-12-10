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
        for j in range(8):
            f = fs[j % len(fs)]
            if f.size != (C, C):
                g = Image.new('RGBA', (C, C)); g.paste(f, ((C - f.width) // 2, (C - f.height) // 2), f); f = g
            if mir: f = ImageOps.mirror(f)
            sheet.paste(f, ((9 + k * 8 + j) * C, r * C), f)
sheet.save(out); print(out, sheet.size)
