"""Sắp xếp lại assets/ (2026-12-09): git mv thư mục/file theo MAP và sửa mọi chuỗi đường dẫn
trong file văn bản (res://, đường dẫn tương đối của tools/docs, mẫu load động %s). archive/ giữ nguyên."""
import os, re, subprocess
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
MAP = {
    'assets/sprites/chef': 'assets/characters/chef',
    'assets/sprites/beasts': 'assets/characters/beasts',
    'assets/sprites/boss': 'assets/characters/boss',
    'assets/sprites/animals': 'assets/characters/animals',
    'assets/sprites/primes': 'assets/items/primes',
    'assets/sprites/village': 'assets/world/village/sprites',
    'assets/village': 'assets/world/village/props',
    'assets/sprites/regions': 'assets/world/regions/sprites',
    'assets/sprites/life': 'assets/world/life',
    'assets/sprites/props': 'assets/world/props',
    'assets/sprites/vfx': 'assets/fx/sprites',
    'assets/fx/smoke_puff.png': 'assets/fx/particles/smoke_puff.png',
    'assets/fx/sparkle.png': 'assets/fx/particles/sparkle.png',
    'assets/textures/hd2d': 'assets/world/textures/hd2d',
    'assets/textures/regions': 'assets/world/regions/textures',
    'assets/maps': 'assets/world/maps',
    'assets/env': 'assets/world/env',
    'assets/materials/fx': 'assets/fx/materials',
    'assets/materials/hd2d': 'assets/world/materials/hd2d',
    'assets/materials/village': 'assets/world/materials/village',
    'assets/materials/nature': 'assets/world/materials/nature',
    'assets/materials/run': 'assets/world/materials/run',
    'assets/sfx': 'assets/audio/sfx',
    'assets/shaders': 'shaders/ui',
}
for f in ['abyssal_squid', 'blast_cherry', 'elite_blast_cherry', 'elite_fire_chili', 'elite_lightning_corn',
          'elite_spore_shroom', 'fire_chili', 'lightning_corn', 'spore_shroom']:
    MAP['assets/sprites/%s.png' % f] = 'assets/characters/mobs/%s.png' % f
for f in ['icon_blast_cherry', 'icon_cherry_tart', 'icon_lightning_corn', 'icon_storm_stew', 'icon_thunder_popcorn']:
    MAP['assets/sprites/%s.png' % f] = 'assets/items/%s.png' % f
for f in ['blob_shadow', 'fx_glow', 'fx_star', 'orb_star', 'soft_dot']:
    MAP['assets/sprites/%s.png' % f] = 'assets/fx/particles/%s.png' % f
for f in ['heart', 'heart_empty']:
    MAP['assets/sprites/%s.png' % f] = 'assets/ui/hud/%s.png' % f

# 1) sửa văn bản (một lượt regex, khoá dài trước)
keys = sorted(MAP, key=len, reverse=True)
rx = re.compile(r'(?<![A-Za-z0-9_])(' + '|'.join(re.escape(k) for k in keys) + r')(?=[/"\'\s)\],.%+]|$)')
TXT = ('.gd', '.tscn', '.tres', '.gdshader', '.gdshaderinc', '.godot', '.cfg', '.import', '.py', '.md',
       '.js', '.html', '.json', '.txt', '.svg')
SKIP = {'.git', '.godot', 'archive', '.claude'}
changed = 0
for dp, dn, fn in os.walk('.'):
    dn[:] = [d for d in dn if d not in SKIP]
    for f in fn:
        if not f.endswith(TXT) or f == 'restructure.py':
            continue
        p = os.path.join(dp, f)
        try:
            s = open(p, encoding='utf-8').read()
        except UnicodeDecodeError:
            continue
        t = rx.sub(lambda m: MAP[m.group(1)], s)
        if t != s:
            open(p, 'w', encoding='utf-8', newline='').write(t)
            changed += 1
print('text files changed', changed)

# 2) chuyển file
for src in keys:
    dst = MAP[src]
    if not os.path.exists(src):
        print('missing', src); continue
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.isdir(src):
        os.makedirs(dst, exist_ok=True)
        for f in os.listdir(src):
            subprocess.run(['git', 'mv', '-k', os.path.join(src, f), os.path.join(dst, f)])
            if os.path.exists(os.path.join(src, f)):   # chưa track
                os.replace(os.path.join(src, f), os.path.join(dst, f))
        try: os.rmdir(src)
        except OSError: print('not empty', src)
    else:
        for side in ('', '.import', '.uid'):
            if os.path.exists(src + side):
                subprocess.run(['git', 'mv', '-k', src + side, dst + side])
                if os.path.exists(src + side):
                    os.replace(src + side, dst + side)
for d in ['assets/sprites', 'assets/textures', 'assets/materials']:
    try: os.rmdir(d)
    except OSError: print('kept', d, os.listdir(d) if os.path.isdir(d) else '')
