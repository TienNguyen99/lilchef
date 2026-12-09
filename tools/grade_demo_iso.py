"""Chỉnh màu tay cho asset map iso (không khoá bảng màu): mỗi asset một công thức HSV riêng,
hướng tông tối, trầm, đất (kiểu dark pixel ARPG), chỉ giữ rực cho lửa và sen. Nguồn ở assets/demo_iso/src/."""
import colorsys
from PIL import Image
D = 'assets/demo_iso/'

def grade(name, hue_to=None, hue_pull=0.0, sat=1.0, val=1.0, gamma=1.0, keep=None):
    im = Image.open(D + 'src/' + name + '.png').convert('RGBA')
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if keep and keep(h, s, v):          # màu nhấn giữ nguyên
                continue
            if hue_to is not None:
                dh = ((hue_to - h + 0.5) % 1.0) - 0.5
                h = (h + dh * hue_pull) % 1.0
            s = min(1.0, s * sat)
            v = min(1.0, (v ** gamma) * val)
            rr, gg, bb = colorsys.hsv_to_rgb(h, s, v)
            px[x, y] = (round(rr * 255), round(gg * 255), round(bb * 255), a)
    im.save(D + name + '.png')

OLIVE = 0.24      # xanh rêu ngả vàng
flame = lambda h, s, v: (h < 0.14 or h > 0.95) and s > 0.5 and v > 0.6
lotus = lambda h, s, v: 0.8 < h < 0.97 and s > 0.25
for g in ['grass', 'grass_flowers', 'grass_short']:
    grade(g, OLIVE, 0.6, sat=0.55, val=0.72, gamma=1.15)
grade('sand', 0.085, 1.0, sat=0.5, val=0.55, gamma=1.15)       # cát -> đất bùn nâu xám
grade('water', 0.52, 0.5, sat=0.6, val=0.5, gamma=1.2)        # nước -> xanh rêu đậm
grade('oak', OLIVE + 0.04, 0.5, sat=0.6, val=0.72, gamma=1.15)
grade('pine', 0.36, 0.4, sat=0.55, val=0.65, gamma=1.2)
grade('reeds', OLIVE, 0.5, sat=0.6, val=0.75)
grade('rock', 0.6, 0.3, sat=0.4, val=0.75)
grade('torch', sat=0.7, val=0.75, keep=flame)
grade('lily', OLIVE, 0.5, sat=0.6, val=0.75, keep=lotus)
grade('chef_iso', sat=0.8, val=0.9)
print('ok')
