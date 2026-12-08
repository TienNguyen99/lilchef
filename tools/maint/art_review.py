"""Sinh docs/showcase/art_review.js: mọi sprite trong game + đánh giá (vẽ lại / chỉnh màu / giữ) + prompt cho Gemini.
Chạy lại sau khi thêm/đổi ảnh: python tools/maint/art_review.py
Quy ước: Gemini vẽ phóng 8x (mỗi pixel game = khối 8x8), lưu vào art_src/gemini/<tên file gốc>.png;
Claude thu nhỏ đúng kích thước + khoá bảng màu rồi thay vào game."""
import os, json
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
HEX = ('181425 262b44 3a4466 5a6988 ffffff 193c3e 265c42 3e8948 63c74d fee761 feae34 '
       'f77622 e43b44 a22633 ead4aa e4a672 68386c b55088 733e39 3e2731').split()
PAL = ', '.join('#' + h for h in HEX)
SCAN = ['assets/characters', 'assets/world/village', 'assets/world/regions/sprites', 'assets/world/props',
        'assets/world/life', 'assets/items', 'assets/fx/sprites']
REFS = ['assets/characters/beasts/fire_wolf.png', 'assets/world/village/sprites/ancient_oak.png',
        'assets/world/regions/sprites/thunder_corn.png']

# (tiền tố đường dẫn, verdict, ưu tiên 1-3, lý do VN, chủ thể EN cho prompt). Khớp tiền tố dài nhất.
RULES = [
    ('assets/world/village/sprites/kitchen', 'redraw', 1, 'Nhà kiểu cottage dễ thương, mái đỏ + gạch cam sáng: lệch tông tối, nhiều màu.',
     'village kitchen house: dark slate roof, soot-stained stone walls, iron chimney with thin smoke, warm lit doorway, hanging pots, worn and gritty'),
    ('assets/world/village/sprites/forge', 'redraw', 1, 'Nhà gạch cam, chi tiết lốm đốm, lệch tông.',
     'blacksmith forge house: heavy dark stone, open furnace glowing orange inside, anvil by the door, iron tools on the wall, chimney'),
    ('assets/world/village/sprites/pantry', 'redraw', 1, 'Mái xanh dương rực, kiểu đồ chơi.',
     'pantry storehouse: dark timber frame on stone base, slate roof, sacks and barrels by the door, rope and hooks'),
    ('assets/world/village/sprites/market', 'redraw', 1, 'Mái sọc đỏ trắng quá vui tươi.',
     'market stall: weathered dark canvas awning, wooden counter with crates of strange ingredients, hanging lantern'),
    ('assets/world/village/sprites/gate', 'redraw', 2, 'Cổng đỏ sáng kiểu đền, lệch tông.',
     'village gate: two dark stone pillars with a heavy timber lintel, hanging iron lanterns, rope charms'),
    ('assets/world/village/sprites/autumn', 'tune', 3, 'Cam quá rực: khoá bảng màu.', 'autumn tree'),
    ('assets/world/village/sprites/blossom', 'tune', 3, 'Hồng quá ngọt: khoá bảng màu, sẫm hơn.', 'blossom tree'),
    ('assets/world/village/sprites/oak_', 'tune', 3, 'Xanh sáng: khoá bảng màu.', 'oak tree'),
    ('assets/world/village/sprites/', 'keep', 3, 'Ổn; sẽ khoá bảng màu chung.', ''),
    ('assets/world/village/props', 'keep', 3, 'Ổn.', ''),
    ('assets/characters/mobs/abyssal_squid', 'keep', 3, 'Mực biển: đã là sinh vật, không phải trái cây.', ''),
    ('assets/characters/mobs/', 'redraw', 1, 'Trái cây biết đi có mặt: trái luật mới (thực vật đứng yên, quái là thú hoang).',
     'fierce wild beast enemy (replace the walking fruit), dark fur or scales, glowing elemental accent, 4x4 sheet: idle, walk, wind-up, hurt'),
    ('assets/characters/boss/cherry_bomb', 'redraw', 2, 'Quả bom có mặt, kiểu dễ thương.', 'iron powder bomb with a burning fuse, no face'),
    ('assets/characters/boss/firework_seed', 'redraw', 2, 'Quả bom có mặt.', 'small explosive seed pod with a sparking fuse, no face'),
    ('assets/characters/boss/molten_blast', 'redraw', 2, 'Quái trái cây có mặt.', 'molten ember beast whelp, fierce, lava cracks, 4x4 sheet'),
    ('assets/characters/boss/rocket_gourd', 'redraw', 2, 'Quái trái cây có mặt.', 'armoured rocket beetle, fierce, sparking exhaust, 4x4 sheet'),
    ('assets/characters/boss/', 'keep', 3, 'Ổn.', ''),
    ('assets/characters/animals/', 'redraw', 2, 'Mắt to, kiểu chibi dễ thương: game không dễ thương.',
     'farm animal drawn grounded and realistic, small eyes, rough coat, slightly wild look, no chibi proportions'),
    ('assets/characters/chef/', 'tune', 2, 'Nhỏ, tối, lẫn vào nền: cần viền thép sáng quanh mũ trùm.', 'chef'),
    ('assets/characters/beasts/', 'keep', 3, 'Mẫu chuẩn (đã duyệt).', ''),
    ('assets/world/life/crop_', 'redraw', 1, 'Cây trồng 16 px, lốm đốm, khó đọc: cần bụi cây đứng yên 32 px theo vị.',
     'static crop bush, no face'),
    ('assets/world/life/', 'keep', 3, 'Sinh vật, cá, đồ câu: ổn; khoá bảng màu chung.', ''),
    ('assets/world/regions/sprites/', 'keep', 3, 'Ổn.', ''),
    ('assets/world/props/pillar', 'keep', 3, 'Không còn dùng ở sân đấu (bỏ cột).', ''),
    ('assets/world/props/', 'keep', 3, 'Ổn.', ''),
    ('assets/items/icon_', 'redraw', 2, 'Icon cũ khối thô, khác nét với icon Prime.', 'item icon'),
    ('assets/items/', 'keep', 3, 'Ổn.', ''),
    ('assets/fx/sprites/', 'keep', 3, 'Hiệu ứng: ổn.', ''),
]
CROP = {'boom': 'cherry bomb bush: dark leaves, red fruits with tiny fuse stems, faint sparks',
        'shock': 'thunder corn clump: tall dark-green stalks, golden cobs with small yellow sparks',
        'spicy': 'fire chili bush: dark leaves, red chilies with ember tips',
        'sweet': 'honey berry bush: dark leaves, amber glossy berries',
        'umami': 'mushroom cluster on a mossy log, purple caps',
        'seedling': 'tiny sprout, two leaves, in a soil mound',
        'young': 'young leafy crop, knee high, no fruit yet'}
ICON = {'icon_blast_cherry': 'blast cherry ingredient: two dark-red cherries with a fuse stem',
        'icon_cherry_tart': 'cherry tart dish on a dark iron plate',
        'icon_lightning_corn': 'lightning corn cob with small sparks',
        'icon_storm_stew': 'storm stew in a black iron bowl, blue steam',
        'icon_thunder_popcorn': 'thunder popcorn in a paper cone, crackling sparks'}


def rule(p):
    best = None
    for r in RULES:
        if p.startswith(r[0]) and (best is None or len(r[0]) > len(best[0])):
            best = r
    return best


def prompt(subject, w, h, sheet):
    s = ("Pixel art game sprite, top-down 3/4 RPG view: %s. " % subject)
    s += ("Final size %dx%d px; draw it on a %dx%d canvas where every game pixel is a crisp 8x8 block. " % (w, h, w * 8, h * 8))
    if sheet:
        s += "Lay frames out as the same grid as the attached current sheet. "
    s += ("Hard 1-pixel dark outline (#181425), flat shading, at most 2 tones per material, no anti-aliasing, no gradients, "
          "no glow blur, transparent background, subject bottom-centred. Use ONLY this palette: %s. "
          "Mood: dark, gritty, fierce, not cute; no faces on plants or objects. "
          "Match the style of the attached reference sprites (fire wolf, ancient oak, thunder corn)." % PAL)
    return s


out = []
for d in SCAN:
    for dp, dn, fn in os.walk(d):
        for f in sorted(fn):
            if not f.endswith('.png'):
                continue
            p = os.path.join(dp, f).replace(os.sep, '/')
            w, h = Image.open(p).size
            r = rule(p) or ('', 'keep', 3, '', '')
            name = f[:-4]
            subj = r[4]
            if p.startswith('assets/world/life/crop_'):
                subj = CROP.get(name[5:], 'static crop bush') + ', static plant, no face'
            elif name in ICON:
                subj = ICON[name] + ', item icon'
            elif r[1] == 'redraw' and '_' in name and name.split('_')[-1] in ('autumn', 'spring', 'summer', 'winter'):
                subj += ', %s season variant (same building)' % name.split('_')[-1]
            sheet = (w >= 2 * 56 and h >= 2 * 56 and w == h and 'characters' in p) or 'mobs' in p
            e = {'path': p, 'img': '../../' + p, 'w': w, 'h': h, 'group': d.split('/')[-1] if d.count('/') > 1 else d,
                 'verdict': r[1], 'prio': r[2], 'why': r[3]}
            if r[1] == 'redraw':
                e['prompt'] = prompt(subj, w, h, sheet)
            out.append(e)
order = {'redraw': 0, 'tune': 1, 'keep': 2}
out.sort(key=lambda e: (order[e['verdict']], e['prio'], e['path']))
data = {'palette': ['#' + h for h in HEX], 'refs': ['../../' + r for r in REFS], 'items': out}
with open('docs/showcase/art_review.js', 'w', encoding='utf-8') as fh:
    fh.write('// sinh bởi tools/maint/art_review.py — đừng sửa tay\nwindow.ART_REVIEW = ')
    json.dump(data, fh, ensure_ascii=False, indent=0)
    fh.write(';\n')
c = {}
for e in out:
    c[e['verdict']] = c.get(e['verdict'], 0) + 1
print(c)
