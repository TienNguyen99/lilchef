"""Gắn bản đồ pixel (assets/world/maps/village_map.png) vào scenes/village.tscn. Chạy lại được sau mỗi lần sửa bản đồ.
- nền: Ground dùng terrain_map.gdshader đọc bản đồ; bỏ mesh sân/đường cũ
- nhà, sân trước nhà (Decor/<nhà>), cổng, hồ: dời về vị trí trên bản đồ (khớp tools/gen_village_map.py)
- cây: đặt lại theo chấm "cây" trên bản đồ + cây cổ thụ làm điểm mốc
    python -I tools/apply_village_map.py
"""
import math, os, re, random
CTREE = (90, 105, 136)
CLIFF = (58, 68, 102)
CLIFF_H = 2.4
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SCN = os.path.join(ROOT, "scenes", "village.tscn")
MAP = Image.open(os.path.join(ROOT, "assets", "maps", "village_map.png")).convert("RGB")
X0, Z0, PX = -20.0, -14.0, 0.5
TREE, FOREST, MEADOW, GRASS = (25, 60, 62), (38, 92, 66), (62, 137, 72), (99, 199, 77)
NEW = {"Kitchen": (-7.5, -4.0), "Forge": (7.5, -6.0), "Pantry": (-9.5, 4.0), "Market": (4.5, 4.6)}
OLD = {"Kitchen": (-7.0, -4.0), "Forge": (7.0, -4.0), "Pantry": (-8.5, 3.6), "Market": (8.5, 3.6)}
LANDMARK_TREE = (-2.6, -2.4)
GATE = (0.5, -10.0)
POND = (11.5, 8.6)

s = open(SCN, encoding="utf-8").read()


def tf(x, z, y=0.0):
    return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, %.3f, %.3f)" % (x, y, z)


def drop_node(name_re):
    """Xóa node (và mọi con của nó) theo tên ở parent '.'"""
    global s
    m = re.search(r'\n\[node name="%s" [^\n]*parent="\."[^\n]*\]\n' % name_re, s)
    if not m:
        return
    name = re.match(r'\n\[node name="([^"]+)"', m.group(0)).group(1)
    start = m.start()
    nxt = re.compile(r'\n\[node name="[^"]+" [^\n]*parent="(?!%s(/|"))' % re.escape(name))
    n2 = nxt.search(s, m.end())
    end = n2.start() if n2 else len(s)
    s = s[:start] + s[end:]


def set_tf(header_re, new_tf):
    global s
    m = re.search(header_re + r'[^\n]*\]\n', s)
    if not m:
        print("missing", header_re)
        return
    rest = s[m.end():]
    if rest.startswith("transform = "):
        e = rest.index("\n")
        s = s[:m.end()] + "transform = " + new_tf + rest[e:]
    else:
        s = s[:m.end()] + "transform = " + new_tf + "\n" + rest


# --- nền ---
if "terrain_map_mat" not in s:
    s = s.replace('path="res://assets/world/materials/hd2d/ground_grass.tres" id="3_lvn8r"', 'path="res://assets/world/materials/hd2d/terrain_village.tres" id="3_lvn8r"')
for n in ("Plaza", "Path", "Paths"):
    drop_node(n)
# --- nhà + sân trước ---
for n, (x, z) in NEW.items():
    set_tf(r'\[node name="%s" type="Node3D" parent="Buildings"' % n, tf(x, z))
    ox, oz = OLD[n]
    set_tf(r'\[node name="%s" type="Node3D" parent="Decor"' % n, tf(x - ox, z - oz))
set_tf(r'\[node name="Gate" type="Node3D" parent="\."', tf(*GATE))
set_tf(r'\[node name="Pond" parent="\."', tf(*POND))
# --- cây: xóa cây cũ, đặt theo chấm "cây" trên bản đồ (trong tầm nhìn) ---
m = re.search(r'\n\[node name="Trees" [^\n]*\]\n', s)
tree_ext = re.search(r'\[ext_resource type="PackedScene" path="res://scenes/nature/tree.tscn" id="([^"]+)"\]', s).group(1)
start = m.end()
e = re.compile(r'\n\[node name="[^"]+" [^\n]*parent="(?!Trees")').search(s, start)
rnd = random.Random(11)
trees = []
for j in range(MAP.height):
    for i in range(MAP.width):
        x, z = X0 + (i + .5) * PX, Z0 + (j + .5) * PX
        c = MAP.getpixel((i, j))
        if c == CTREE and not all(MAP.getpixel((min(max(i + di, 0), MAP.width - 1), min(max(j + dj, 0), MAP.height - 1))) in (CLIFF, CTREE)
                                  for di in range(-3, 4) for dj in range(-3, 4)):
            continue   # sát mép vách cong (uốn lượn ±0.6 m) -> bỏ, kẻo cây lơ lửng
        if c in (TREE, CTREE) and abs(x) < 19.5 and -13.5 < z < 21.5:
            # cây trên núi đứng trên mặt cao nguyên (cùng công thức MapFeatures.cliff_h)
            y = 0.0 if c == TREE else CLIFF_H + 0.3 * math.sin(x * 0.6) + 0.15 * math.sin(x * 1.7 + 1.0)
            trees.append((x + rnd.uniform(-0.2, 0.2), z + rnd.uniform(-0.2, 0.2), y))
body = "".join('\n[node name="Tree%d" parent="Trees" instance=ExtResource("%s")]\ntransform = %s\n' % (k + 1, tree_ext, tf(x, z, y)) for k, (x, z, y) in enumerate(trees))
s = s[:start] + body + s[e.start():]
# cây cổ thụ (điểm mốc): Prop với hình PixelLab 128px
if 'name="AncientOak"' not in s:
    if 'id="oak_landmark"' not in s:
        last = [mm.end() for mm in re.finditer(r'\[ext_resource[^\n]*\]\n', s)][-1]
        s = s[:last] + '[ext_resource type="Texture2D" path="res://assets/world/village/sprites/ancient_oak.png" id="oak_landmark"]\n' + s[last:]
    s = s.rstrip("\n") + '\n\n[node name="AncientOak" parent="." instance=ExtResource("deco_prop")]\ntransform = %s\nart = ExtResource("oak_landmark")\nsway = 0.5\n' % tf(*LANDMARK_TREE)
# cỏ: rải theo bản đồ thay cho danh sách lỗ
s = re.sub(r'(\[node name="Grass" type="MultiMeshInstance3D"[^\n]*\]\n(?:[^\[\n][^\n]*\n)*?)holes = [^\n]*\n', r'\1map = ExtResource("village_map_tex")\n', s)
if 'id="village_map_tex"' not in s:
    last = [mm.end() for mm in re.finditer(r'\[ext_resource[^\n]*\]\n', s)][-1]
    s = s[:last] + '[ext_resource type="Texture2D" path="res://assets/world/maps/village_map.png" id="village_map_tex"]\n' + s[last:]
# --- ruộng, chuồng, sinh vật (xóa bản cũ rồi thêm lại) ---
drop_node("Life")
def ext(typ, path, rid):
    global s
    if 'id="%s"' % rid not in s:
        last = [mm.end() for mm in re.finditer(r"\[ext_resource[^\n]*\]\n", s)][-1]
        s = s[:last] + '[ext_resource type="%s" path="%s" id="%s"]\n' % (typ, path, rid) + s[last:]
    return 'ExtResource("%s")' % rid
gf = ext("Script", "res://scripts/life/garden_field.gd", "garden_field_sc")
rp = ext("Script", "res://scripts/village/ranch_pen.gd", "ranch_pen_sc")
cr = ext("Script", "res://scripts/life/critter.gd", "critter_sc")
L = lambda n: ext("Texture2D", "res://assets/world/life/%s.png" % n, "life_" + n)
NL = chr(10)
def node(name, parent, lines):
    return NL.join(['[node name="%s" type="Node3D" parent="%s"]' % (name, parent)] + lines)
out = ['[node name="Life" type="Node3D" parent="."]',
       node("Garden", "Life", ["transform = " + tf(-11.1, 8.3), "script = " + gf]),
       node("Ranch", "Life", ["transform = " + tf(-5.0, 8.4), "script = " + rp])]
FROG = ['display_name = "Stone Frog"', 'item = &"stone_frog"', 'punish = "spit"', 'wander = 0.8', 'respawn_time = 60.0']
def fly(h, w):
    return ['display_name = "Thunder Dragonfly"', 'item = &"thunder_wing"', 'punish = "zap"', 'zap_radius = 1.0',
            'hover = %.1f' % h, 'wander = %.1f' % w, 'respawn_time = 50.0']
BIRD = ['display_name = "Ember Sparrow"', 'item = &"ember_feather"', 'needs_net = false', 'punish = "none"',
        'flee_radius = 2.2', 'respawn_time = 30.0', 'drop_item = &"ember_feather"']
NET = ['display_name = "Bug Net"', 'item = &"bug_net"', 'needs_net = false', 'punish = "none"', 'one_time = true']
CRIT = [  # tên, x, z, art, alt, dữ liệu
    ("StoneFrog1", 6.4, 10.4, "stone_frog", "stone_frog_leap", FROG),
    ("StoneFrog2", 8.4, 13.0, "stone_frog", "stone_frog_leap", FROG),
    ("ThunderFly1", 11.4, -1.5, "thunder_dragonfly", None, fly(0.9, 1.4)),
    ("ThunderFly2", 9.6, 6.4, "thunder_dragonfly", None, fly(1.0, 1.6)),
    ("Sparrow1", -1.4, -1.2, "ember_sparrow", "ember_sparrow_fly", BIRD),
    ("Sparrow2", -8.6, 6.2, "ember_sparrow", "ember_sparrow_fly", BIRD),
    ("Sparrow3", 6.2, -3.4, "ember_sparrow", "ember_sparrow_fly", BIRD),
    ("NetRack", 6.6, 6.0, "bug_net", None, NET),
]
# sự sống hồ lớn: cá kỳ dị, vùng cá sôi, chim, thuyền (tools/gen_life.py -> scenes/life/lake_life.tscn)
out.append('[node name="LakeLife" parent="Life" instance=%s]' % ext("PackedScene", "res://scenes/life/lake_life.tscn", "lake_life_scn"))
for name, x, z, a, alt, extra in CRIT:
    lines = ["transform = " + tf(x, z), "script = " + cr, "art = " + L(a)] + extra
    if alt:
        lines.append("art_alt = " + L(alt))
    out.append(node(name, "Life", lines))
s = s.rstrip(NL) + NL + NL + (NL + NL).join(out) + NL
open(SCN, "w", encoding="utf-8").write(s)
print("trees", len(trees))
