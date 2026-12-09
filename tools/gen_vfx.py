"""Bộ tạo hiệu ứng pixel của Lilchef (tự vẽ bằng code, không dùng hình có sẵn).
Cách làm: mô phỏng hạt / hình học trên lưới pixel thật (1 px = 1 px game), tô theo dải màu tối -> sáng,
không khử răng cưa, dither Bayer cho phần mờ. Mỗi hiệu ứng ra một dải ngang PNG trong assets/fx/gen/
và một dòng cấu hình [rộng, cao, số khung, fps, tâm] để dán vào FX.VFX.
Chạy: python tools/gen_vfx.py   (thêm --sheet để xuất contact sheet xem thử vào thư mục tạm)"""
import math, random, sys
from PIL import Image

OUT = 'assets/fx/gen/'
FPS = 20
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def hexc(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

# dải màu riêng của game: tối -> sáng
HOT = [hexc(c) for c in ['#5a1a1a', '#b8361e', '#ee7a22', '#ffc94a', '#fff3b0', '#ffffff']]
STEEL = [hexc(c) for c in ['#2c3550', '#5a6f96', '#9fb8d8', '#e3f0ff', '#ffffff']]
SMOKE = [hexc(c) for c in ['#3a3346', '#5f566e', '#8c8399', '#bdb6c6', '#e8e4ec']]
ICE = [hexc(c) for c in ['#123a5a', '#1f6f9e', '#3fb2d8', '#9ee8f5', '#f2ffff']]
GOLD = [hexc(c) for c in ['#6b3a12', '#c27a1a', '#f2b632', '#ffe57a', '#ffffff']]

def ramp(r, v):
    v = max(0.0, min(0.999, v)); return r[int(v * len(r))]

class Canvas:
    def __init__(s, w, h): s.w, s.h = w, h; s.px = {}
    def put(s, x, y, c, a=1.0):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < s.w and 0 <= y < s.h:
            if a >= 1.0 or BAYER[y % 4][x % 4] / 16.0 < a:
                s.px[(x, y)] = c
    def disc(s, cx, cy, r, colf, a=1.0):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                d = math.hypot(x - cx, y - cy)
                if d <= r: s.put(x, y, colf(d / max(r, 0.01), x, y), a)
    def line(s, x0, y0, x1, y1, colf, a=1.0):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(n, 1); s.put(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, colf(t), a)
    def image(s):
        im = Image.new('RGBA', (s.w, s.h))
        for (x, y), c in s.px.items(): im.putpixel((x, y), c + (255,))
        return im

def outline(im, col=(24, 20, 37)):
    """viền tối 1 px quanh khối (để hiệu ứng nổi trên nền sáng lẫn tối)"""
    o = im.copy(); p = im.load(); q = o.load()
    for y in range(im.height):
        for x in range(im.width):
            if p[x, y][3] == 0 and any(0 <= x + dx < im.width and 0 <= y + dy < im.height and p[x + dx, y + dy][3] > 0
                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                q[x, y] = col + (255,)
    return o

# ---------------- hiệu ứng ----------------

def knife_spark(rng):
    """trúng dao: chớp chữ thập trắng 2 khung, tia thép bắn nghiêng theo hướng chém, hạt lửa rơi có trọng lực"""
    W, H, N = 64, 48, 8; cx, cy = 22, 28
    sparks = [dict(a=rng.uniform(-1.0, 0.7), v=rng.uniform(4.0, 7.5), x=cx, y=cy, life=rng.uniform(0.5, 1.0)) for _ in range(22)]
    for sp in sparks: sp['vx'], sp['vy'] = math.cos(sp['a']) * sp['v'], math.sin(sp['a']) * sp['v'] - 0.8
    frames = []
    for f in range(N):
        c = Canvas(W, H); t = f / (N - 1)
        if f < 2:   # chớp
            L = 13 if f == 0 else 8
            for k in range(-L, L + 1):
                v = 1 - abs(k) / (L + 1)
                c.put(cx + k, cy, ramp(HOT, 0.55 + v * 0.45)); c.put(cx, cy + k * 0.6, ramp(HOT, 0.55 + v * 0.45))
            c.disc(cx, cy, 5 - f * 2, lambda d, x, y: (255, 255, 255) if d < 0.6 else ramp(HOT, 0.8))
        if f < 4:   # vệt thép chéo
            ln = 30 * (1 - f / 5)
            for o in range(2):
                c.line(cx - 8, cy + 6 + o, cx - 8 + ln, cy + 6 + o - ln * 0.55, lambda u, o=o: ramp(STEEL, (0.5 if o else 0.3) + 0.5 * u))
        for sp in sparks:
            if t > sp['life']: continue
            px, py = sp['x'], sp['y']
            sp['x'] += sp['vx']; sp['y'] += sp['vy']; sp['vy'] += 0.55; sp['vx'] *= 0.84; sp['vy'] *= 0.9
            heat = 0.35 + 0.65 * (1 - t / sp['life'])
            c.line(px, py, sp['x'], sp['y'], lambda u: ramp(HOT, heat * (0.6 + 0.4 * u)))
        frames.append(c.image())
    return frames, (cx, cy)

def crit_star(rng):
    """chí mạng: vòng tròn dither nở ra, sao 8 cánh vàng xoay nửa nhịp, hạt vàng lấp lánh"""
    W, H, N = 72, 64, 12; cx, cy = 36, 34
    motes = [(rng.uniform(0, 6.28), rng.uniform(10, 26), rng.uniform(0.2, 0.9)) for _ in range(16)]
    frames = []
    for f in range(N):
        c = Canvas(W, H); t = f / (N - 1)
        R = 6 + 24 * (1 - (1 - t) ** 2)
        for i in range(int(R * 6.3)):
            a = i / (R * 6.3) * 6.283
            for k in range(2):
                c.put(cx + math.cos(a) * (R - k), cy + math.sin(a) * (R - k) * 0.8, ramp(GOLD, 0.9 - t * 0.6), 1.0 - t * 0.9)
        if f < 7:
            s = (1 - f / 7); rot = f * 0.18
            for k in range(8):
                a = rot + k * 0.785; L = (16 if k % 2 == 0 else 9) * s + 2
                c.line(cx, cy, cx + math.cos(a) * L, cy + math.sin(a) * L, lambda u: ramp(GOLD, 1 - u * 0.7))
            c.disc(cx, cy, 4 * s + 1, lambda d, x, y: ramp(GOLD, 1 - d * 0.4))
        for a, r, st in motes:
            if t < st * 0.4 or t > st + 0.1: continue
            rr = r * (0.5 + t); x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.8 - t * 6
            on = (f + int(a * 3)) % 3 != 0
            if on:
                c.put(x, y, ramp(GOLD, 0.95)); c.put(x + 1, y, ramp(GOLD, 0.6)); c.put(x - 1, y, ramp(GOLD, 0.6))
                c.put(x, y + 1, ramp(GOLD, 0.6)); c.put(x, y - 1, ramp(GOLD, 0.6))
        frames.append(c.image())
    return frames, (cx, cy)

def steam_poof(rng):
    """hạ quái thường: hơi nồi bung tròn rồi bốc lên, tan dần bằng dither (khói xám tím, game nhuộm theo màu quái)"""
    W, H, N = 56, 56, 14; cx, cy = 28, 46
    puffs = [dict(x=cx + rng.uniform(-6, 6), y=cy - rng.uniform(0, 4), r=rng.uniform(4, 7),
                  vx=rng.uniform(-1.4, 1.4), vy=rng.uniform(-1.6, -0.6)) for _ in range(7)]
    frames = []
    for f in range(N):
        c = Canvas(W, H); t = f / (N - 1)
        for p in sorted(puffs, key=lambda p: p['y']):
            r = p['r'] * (0.6 + 0.9 * math.sqrt(t))
            x, y = p['x'] + p['vx'] * f, p['y'] + p['vy'] * f * (1 + t)
            fade = 1 - max(0, (t - 0.45) / 0.55)
            c.disc(x, y, r, lambda d, X, Y, x=x, y=y, r=r: ramp(SMOKE, 0.85 - d * 0.35 - max(0, (Y - y) / r) * 0.35), fade)
        if f < 2:
            c.disc(cx, cy - 4, 6 - f * 2, lambda d, x, y: ramp(SMOKE, 0.99))
        frames.append(c.image())
    return frames, (cx, cy)

def chunk_shatter(rng):
    """hạ quái to: vỡ thành mảnh khối 2-4 px văng lên, rơi nảy một lần trên mặt đất, bụi toả ngang"""
    W, H, N = 80, 56, 16; cx, cy, floor = 40, 40, 48
    chunks = [dict(x=cx + rng.uniform(-6, 6), y=cy + rng.uniform(-8, 2), vx=rng.uniform(-3, 3), vy=rng.uniform(-4.5, -1.5),
                   s=rng.choice([3, 3, 4, 4, 5]), sh=rng.uniform(0.3, 0.9), bounced=False) for _ in range(18)]
    frames = []
    for f in range(N):
        c = Canvas(W, H); t = f / (N - 1)
        if f < 2: c.disc(cx, cy - 2, 9 - f * 3, lambda d, x, y: ramp(HOT, 1 - d * 0.3))
        for k in range(2):   # bụi ngang
            for i in range(-1, 2, 2):
                x = cx + i * (6 + t * 26); r = 3 + t * 4
                c.disc(x, floor - 1, r, lambda d, X, Y: ramp(SMOKE, 0.7 - d * 0.3), 0.8 - t * 0.8)
        for ch in chunks:
            ch['x'] += ch['vx']; ch['y'] += ch['vy']; ch['vy'] += 0.6
            if ch['y'] >= floor - ch['s'] and not ch['bounced']:
                ch['y'] = floor - ch['s']; ch['vy'] *= -0.35; ch['vx'] *= 0.6; ch['bounced'] = True
            elif ch['y'] >= floor - ch['s']:
                ch['y'] = floor - ch['s']; ch['vy'] = 0; ch['vx'] *= 0.5
            if t > 0.8 and BAYER[int(ch['x']) % 4][f % 4] / 16 < (t - 0.8) * 5: continue
            for yy in range(ch['s']):
                for xx in range(ch['s']):
                    c.put(ch['x'] + xx, ch['y'] + yy, ramp(SMOKE, ch['sh'] + (0.25 if yy == 0 else -0.1 if yy == ch['s'] - 1 else 0)))
        frames.append(c.image())
    return frames, (cx, floor)

def frost_spikes(rng):
    """vỡ băng: gai băng đâm lên lần lượt từ tâm ra hai bên, mặt sáng / mặt tối, giữ một nhịp rồi vỡ vụn"""
    W, H, N = 112, 64, 18; cx, floor = 56, 56
    spikes = []
    for i in range(9):
        side = (i % 2) * 2 - 1; k = (i + 1) // 2
        spikes.append(dict(x=cx + side * k * 10 + rng.uniform(-2, 2), h=rng.uniform(30, 44) * (1 - k * 0.12),
                           w=rng.uniform(5, 7) * (1 - k * 0.08), d=k * 1.0, lean=rng.uniform(-0.25, 0.25)))
    shards = []
    frames = []
    for f in range(N):
        c = Canvas(W, H)
        for sp in sorted(spikes, key=lambda s: -s['h']):
            g = f - sp['d']
            if g < 0: continue
            grow = min(1.0, g / 2.5)
            brk = f >= 12 + sp['d'] * 0.5
            if brk:
                if not sp.get('done'):
                    sp['done'] = True
                    for _ in range(10):
                        shards.append(dict(x=sp['x'] + rng.uniform(-3, 3), y=floor - rng.uniform(4, sp['h'] * 0.8),
                                           vx=rng.uniform(-2.5, 2.5), vy=rng.uniform(-3, -0.5)))
                continue
            hh = sp['h'] * grow
            for yy in range(int(hh)):
                u = yy / max(hh, 1); half = sp['w'] * (1 - u)
                xc = sp['x'] + sp['lean'] * yy
                for xx in range(int(-half), int(half) + 1):
                    lit = xx < 0
                    v = (0.75 if lit else 0.4) + u * 0.25
                    if abs(xx) >= int(half): v = 0.15
                    c.put(xc + xx, floor - yy, ramp(ICE, v))
        for s in shards:
            s['x'] += s['vx']; s['y'] += s['vy']; s['vy'] += 0.5
            if s['y'] < floor: c.put(s['x'], s['y'], ramp(ICE, 0.9)); c.put(s['x'] + 1, s['y'], ramp(ICE, 0.5))
        if f < 3:
            for xx in range(-30, 31):
                c.put(cx + xx, floor + 1, ramp(ICE, 0.95 - abs(xx) / 40), 1 - f / 3)
        frames.append(outline(c.image(), (10, 26, 40)))
    return frames, (cx, floor)

FX = [('knife_spark', knife_spark), ('crit_star', crit_star), ('steam_poof', steam_poof),
      ('chunk_shatter', chunk_shatter), ('frost_spikes', frost_spikes)]

def main():
    sheet = '--sheet' in sys.argv
    rows = []
    for name, fn in FX:
        frames, piv = fn(random.Random(7))
        w, h = frames[0].size
        strip = Image.new('RGBA', (w * len(frames), h))
        for i, im in enumerate(frames): strip.paste(im, (i * w, 0))
        strip.save(OUT + name + '.png')
        print('\t"%s": [%d, %d, %d, %d, Vector2(%.3f, %.3f)],' % (name, w, h, len(frames), FPS, piv[0] / w, piv[1] / h))
        rows.append(strip)
    if sheet:
        S = 3; W = max(r.width for r in rows) * S; H = sum(r.height for r in rows) * S + 4 * len(rows)
        o = Image.new('RGBA', (W, H), (40, 44, 52, 255)); y = 0
        for r in rows:
            o.alpha_composite(r.resize((r.width * S, r.height * S), Image.NEAREST), (0, y)); y += r.height * S + 4
        o.save(sys.argv[sys.argv.index('--sheet') + 1])

main()
