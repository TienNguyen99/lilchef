"""Style mẫu cho map iso: mỗi style là một bảng ít màu (12-14 màu) chia theo nhóm chất liệu.
Mỗi pixel của asset gốc (assets/demo_iso/src) được xếp vào một nhóm theo sắc (cỏ/lá, nước, đất/gỗ, đá/trung tính,
lửa, hoa) rồi lấy bậc màu theo độ sáng. Ra assets/demo_iso/styles/<style>/<asset>.png.
Ánh sáng đi kèm từng style nằm trong scripts/demo/iso_style.gd."""
import colorsys, os
from PIL import Image
SRC = 'assets/demo_iso/src/'

def H(*cs): return [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in cs]

STYLES = {
    # 0 Đêm trăng: chàm xanh lạnh, đuốc cam là điểm nóng duy nhất
    'moon': dict(grass=H('#1b2a3a', '#25404a', '#2f5a56', '#4f7d6a'), water=H('#0e1a2e', '#16304a', '#2a5470'),
                 earth=H('#1e1a2c', '#3a2f44', '#5c4a5e'), stone=H('#141826', '#3c4660', '#8d9cb8', '#d8e2f0'),
                 flame=H('#c2522a', '#f2a03a', '#fff0b0'), bloom=H('#7a4a8a', '#c88ac8'), sand=H('#2e2a40', '#46415a', '#5e5a74')),
    # 1 Hoàng hôn: bóng tím, sáng cam hồng, nước tím than
    'dusk': dict(grass=H('#3a2240', '#5e3a4a', '#8a5a4e', '#c0855a'), water=H('#1c1430', '#352650', '#5e4a7a'),
                 earth=H('#2a1a2e', '#583042', '#94504a'), stone=H('#1a1224', '#4a3450', '#9a7a90', '#f2d6c0'),
                 flame=H('#d8502a', '#ffa040', '#fff4c8'), bloom=H('#c04a7a', '#ff9ab0'), sand=H('#5a3448', '#7e4a54', '#a86a62')),
    # 2 Sương rêu: xanh rêu xám, trầm, đèn vàng nhạt
    'moss': dict(grass=H('#26302a', '#3a4a3a', '#56664a', '#7c8a5e'), water=H('#1c2a2c', '#2e4446', '#4e6a66'),
                 earth=H('#2a2824', '#45403a', '#6a6050'), stone=H('#1c201e', '#4a504a', '#8a9086', '#cfd2c4'),
                 flame=H('#b8762a', '#e8c060', '#fff6d0'), bloom=H('#8a6a7a', '#c8a8b0'), sand=H('#3e3c34', '#56524a', '#706a5e')),
    # 3 Nắng sớm: kem, xanh lá non, bóng nâu ấm, rất sáng
    'dawn': dict(grass=H('#3e5a3a', '#5e8a48', '#8ab45a', '#c8dc84'), water=H('#2a6a86', '#3e9ab0', '#8ad4d8'),
                 earth=H('#5a3a2e', '#94603e', '#d4a070'), stone=H('#3a3438', '#7a7070', '#bcb2a6', '#fff6e4'),
                 flame=H('#e0602a', '#ffb040', '#fff8d8'), bloom=H('#d06a8a', '#ffb4c4'), sand=H('#b07a54', '#cc9a6a', '#e4bc8a')),
    # 4 Grim: đất bùn xám nâu, rêu ô liu tối, nước đục, đèn xanh ngọc + lửa cam (ARPG tông tối)
    'grim': dict(grass=H('#24271d', '#3a3e2c', '#55563c', '#77714e'), water=H('#101416', '#1c262b', '#2c383c'),
                 earth=H('#1d1c15', '#3b302a', '#594a3c', '#786351'), stone=H('#16161a', '#3a3a34', '#706c60', '#b8b2a0'),
                 flame=H('#c2542a', '#f0a040', '#fff0c0'), bloom=H('#3b302a', '#786351'), sand=H('#2e2c27', '#3b3834', '#49473d')),
}

def cls(h, s, v):
    if s < 0.2 or v < 0.12: return 'stone'
    if 0.17 <= h < 0.47: return 'grass'
    if 0.47 <= h < 0.72: return 'water'
    if 0.72 <= h < 0.97: return 'bloom'
    if v > 0.78 and s > 0.45: return 'flame'
    return 'earth'

def pick(ramp, v, lo=0.08, hi=0.92):
    u = min(0.999, max(0.0, (v - lo) / (hi - lo)))
    return ramp[int(u * len(ramp))]

for sid, st in STYLES.items():
    os.makedirs('assets/demo_iso/styles/' + sid, exist_ok=True)
    for f in [f for f in os.listdir(SRC) if f.endswith('.png')]:
        im = Image.open(SRC + f).convert('RGBA'); px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a == 0: continue
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                c = cls(h, s, v)
                if f == 'sand.png' and c != 'flame': c = 'sand'
                if f in ('pebble.png', 'rock.png') and c in ('water', 'bloom'): c = 'stone'
                px[x, y] = pick(st[c], v) + (a,)
        im.save('assets/demo_iso/styles/%s/%s' % (sid, f))
    n = len({c for r in st.values() for c in r})
    print(sid, n, 'màu')
