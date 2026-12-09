"""Trang trí lại làng 2D theo bản đồ (assets/world/maps/village_map.png), kiểu concept Style 01 + làng Sephiria:
cỏ thoáng, đường mảnh, cây dày ở mép rừng, cây lẻ làm điểm nhấn, đồ vật gom cụm quanh trạm, lác đác bên đường.
Chỉ ghi các node trang trí trong scenes/village.tscn (Trees / Bushes / Decor/* / Lanterns); kéo thả trong editor vẫn sửa được.
Chạy lại sẽ xoá và đặt lại các node do nó sinh (giữ nguyên cây đứng đúng trên rừng).
    python -I tools/decorate_village.py
"""
import math, random, re, os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
SCN = os.path.join(ROOT, "scenes/village.tscn")
MAP = Image.open(os.path.join(ROOT, "assets/world/maps/village_map.png")).convert("RGB")
W, H, PX, X0, Z0 = 80, 72, 0.5, -20.0, -14.0
KIND = {(99, 199, 77): "grass", (62, 137, 72): "meadow", (38, 92, 66): "forest", (25, 60, 62): "forest",
        (184, 111, 80): "dirt", (194, 133, 105): "dirt", (139, 155, 180): "stone", (228, 166, 114): "sand",
        (0, 153, 219): "water", (18, 78, 137): "water", (62, 39, 49): "dirt", (254, 174, 52): "field",
        (181, 80, 136): "herb", (115, 62, 57): "fence", (232, 183, 150): "dock", (246, 117, 122): "grass",
        (255, 255, 255): "grass"}
mpx = MAP.load()


def kind(x, z):
    i, j = int((x - X0) / PX), int((z - Z0) / PX)
    if not (0 <= i < W and 0 <= j < H):
        return "forest"
    return KIND.get(mpx[i, j], "grass")


def dist_to(x, z, kinds, rmax=3.0):
    """khoảng cách (m) tới ô gần nhất thuộc kinds, tối đa rmax"""
    best = rmax
    r = int(rmax / PX) + 1
    i0, j0 = int((x - X0) / PX), int((z - Z0) / PX)
    for dj in range(-r, r + 1):
        for di in range(-r, r + 1):
            i, j = i0 + di, j0 + dj
            if 0 <= i < W and 0 <= j < H and KIND.get(mpx[i, j], "grass") in kinds:
                cx, cz = X0 + (i + .5) * PX, Z0 + (j + .5) * PX
                best = min(best, math.hypot(cx - x, cz - z))
    return best


GROUND = {"dirt", "water", "sand", "field", "fence", "dock", "stone", "herb"}
STATIONS = {"kitchen": (-7.5, -4.0), "forge": (7.5, -6.0), "pantry": (-9.5, 4.0), "market": (4.5, 4.6)}
PLAZA = (-0.8, -0.6)
# chỗ có vật tương tác / công trình: không đặt đồ đè lên
BUSY = [(0.5, -10, 1.8), (2.8, 1.2, 1.2), (-2.8, 1.2, 1.2), (-3.4, 4.0, 1.4), (-2.6, -2.4, 2.0), (0, 3, 1.0),
        (-11.1, 8.3, 4.5), (-5, 8.4, 2.6), (6.6, 6.0, 1.2), (13.0, 7.2, 0.8), (8.9, 10.6, 0.8)] + \
       [(x, z, 2.2) for x, z in STATIONS.values()]

txt = open(SCN, encoding="utf-8").read()
lines = txt.split("\n")
# --- tách khối node ---
blocks, cur = [], []
for ln in lines:
    if ln.startswith("[") and cur:
        blocks.append(cur); cur = []
    cur.append(ln)
blocks.append(cur)

POS = re.compile(r"Transform3D\(([^)]*)\)")


def pos_of(b):
    for ln in b:
        if ln.startswith("transform"):
            v = [float(t) for t in POS.search(ln).group(1).split(",")]
            return v
    return None


DROP_PARENTS = {"Decor/Edge", "Decor/Kitchen", "Decor/Forge", "Decor/Pantry", "Decor/Market", "Decor/Plaza", "Bushes"}
kept, trees = [], []
for b in blocks:
    h = b[0]
    m = re.match(r'\[node name="([^"]*)"[^]]*parent="([^"]*)"', h)
    if m and m.group(2) in DROP_PARENTS:
        continue
    if m and m.group(2) == "Trees" and re.match(r"Tree[FA]\d", m.group(1)):
        continue   # cây do lần chạy trước sinh: sinh lại
    if m and m.group(2) == "Trees":
        v = pos_of(b)
        x, z = v[9], v[11]
        if kind(x, z) in ("forest", "meadow") and dist_to(x, z, GROUND, 1.2) >= 1.2:
            trees.append((x, z))
            b = [re.sub(r"Transform3D\([^)]*\)", "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, 0, %.3f)" % (x, z), ln)
                 if ln.startswith("transform") else ln for ln in b]
            kept.append(b)
        continue
    if m and m.group(2) == "Lanterns":
        continue   # đặt lại bên dưới
    kept.append(b)

rnd = random.Random(42)


def free(x, z, others, sp):
    if any(math.hypot(x - bx, z - bz) < br for bx, bz, br in BUSY):
        return False
    return all(math.hypot(x - ox, z - oz) >= sp for ox, oz in others)


new = []   # (parent, scene_id, name, x, z, extra_lines)
cnt = {}


def add(parent, inst, base, x, z, extra=(), scale=1.0, rot=0.0):
    cnt[base] = cnt.get(base, 0) + 1
    c, s = math.cos(rot) * scale, math.sin(rot) * scale
    tf = "Transform3D(%.4f, 0, %.4f, 0, %.4f, 0, %.4f, 0, %.4f, %.3f, 0, %.3f)" % (c, -s, scale, s, c, x, z)
    new.append([f'[node name="{base}{cnt[base]}" parent="{parent}" instance=ExtResource("{inst}")]', "transform = " + tf, *extra, ""])


# --- 1. mép rừng: cây dày trên ô rừng (trong khung nhìn), không chồng cây cũ ---
for _ in range(2400):
    x, z = rnd.uniform(-19.6, 19.6), rnd.uniform(-13.8, 12.0)
    if kind(x, z) == "forest" and dist_to(x, z, GROUND | {"grass"}, 1.0) >= 0.6 and free(x, z, trees, 1.7):
        trees.append((x, z)); add("Trees", "18_csdd4", "TreeF", x, z)
# --- 2. cây lẻ làm điểm nhấn giữa làng (xa đường >= 2 m, cách nhau >= 5.5 m) ---
accents = []
for _ in range(3000):
    x, z = rnd.uniform(-13, 13), rnd.uniform(-9, 9)
    if len(accents) >= 7:
        break
    if kind(x, z) == "grass" and dist_to(x, z, GROUND, 2.2) >= 2.0 and free(x, z, accents + trees, 5.5):
        accents.append((x, z)); add("Trees", "18_csdd4", "TreeA", x, z)
# --- 3. bụi cây: dải cỏ cao giáp cỏ (chuyển tiếp mép rừng) + cạnh trạm ---
bushes = []
for _ in range(3000):
    x, z = rnd.uniform(-19, 19), rnd.uniform(-13, 11.5)
    if len(bushes) >= 22:
        break
    if kind(x, z) == "meadow" and dist_to(x, z, {"grass"}, 1.6) < 1.6 and dist_to(x, z, GROUND, 1.0) >= 1.0 \
            and free(x, z, bushes + trees, 2.4):
        bushes.append((x, z)); add("Bushes", "19_2vb3e", "Bush", x, z, scale=rnd.uniform(0.9, 1.2), rot=rnd.uniform(0, 6.28))
# --- 4. đồ lặt vặt dọc đường mòn (bên mép cỏ, thưa) ---
SMALL = [("deco_grass_tuft", 5), ("deco_yellow_flowers", 4), ("deco_mushrooms", 2), ("deco_mossy_rock", 2), ("deco_stump", 1)]
pool = [k for k, w in SMALL for _ in range(w)]
small = []
for _ in range(6000):
    x, z = rnd.uniform(-14.5, 14.5), rnd.uniform(-11, 11)
    if len(small) >= 46:
        break
    d = dist_to(x, z, {"dirt"}, 1.4)
    if kind(x, z) == "grass" and 0.45 < d < 1.1 and free(x, z, small + accents + bushes, 2.6):
        small.append((x, z)); art = rnd.choice(pool)
        add("Decor/Edge", "deco_prop", art.replace("deco_", ""), x, z, [f'art = ExtResource("{art}")'] + (["flip = true"] if rnd.random() < .5 else []))
# --- 5. bờ suối / biển: đá rêu, khúc gỗ, bụi cỏ ---
bank = []
for _ in range(4000):
    x, z = rnd.uniform(4, 19), rnd.uniform(-12, 12.5)
    if len(bank) >= 12:
        break
    if kind(x, z) in ("grass", "meadow") and dist_to(x, z, {"sand"}, 1.2) < 1.0 and dist_to(x, z, {"water"}, 1.0) >= 0.9 \
            and free(x, z, bank + small, 2.2):
        bank.append((x, z)); art = rnd.choice(["deco_mossy_rock", "deco_log", "deco_grass_tuft", "deco_mossy_rock"])
        add("Decor/Edge", "deco_prop", art.replace("deco_", ""), x, z, [f'art = ExtResource("{art}")'])
# --- 6. cụm đồ quanh trạm (2 món ở mép sân trạm, lệch nhau) ---
ACC = {"kitchen": [("deco_herb_box", -2.3, 0.9), ("deco_water_bucket", 2.2, 1.3)],
       "forge": [("deco_log_stack", -2.3, 1.0), ("deco_wheelbarrow", 2.3, 1.4)],
       "pantry": [("deco_hay_bale", 2.3, 0.6), ("deco_wheelbarrow", -2.2, 1.4)],
       "market": [("deco_veg_basket", -2.2, 1.3), ("deco_signpost", 2.4, 0.9)]}
for sid, items in ACC.items():
    sx, sz = STATIONS[sid]
    for art, dx, dz in items:
        add("Decor/Edge", "deco_prop", art.replace("deco_", ""), sx + dx, sz + dz, [f'art = ExtResource("{art}")'])
# --- 7. sân giữa + cổng: ghế gỗ bên mép sân, biển chỉ đường ở ngã cổng, hộp hoa hai bên cổng ---
for art, x, z in [("deco_log_bench", 1.6, -3.2), ("deco_log_bench", -4.0, -0.6), ("deco_signpost", 1.9, -8.0),
                  ("deco_flower_box", -1.0, -11.2), ("deco_flower_box", 2.0, -11.2), ("deco_ground_lantern", 0.9, 3.4)]:
    add("Decor/Edge", "deco_prop", art.replace("deco_", ""), x, z, [f'art = ExtResource("{art}")'])
# --- 8. cột totem (đèn): hai bên cổng, đầu các lối vào trạm, đầu đường nam, đầu cầu suối ---
TOTEM = [(-0.7, -11.0), (1.9, -11.0), (9.4, -3.3)]
for sx, sz in STATIONS.values():   # cột ở mép sân trạm, phía sân giữa
    dx, dz = PLAZA[0] - sx, PLAZA[1] - sz
    L = math.hypot(dx, dz)
    TOTEM.append((sx + dx / L * 2.4 + dz / L * 0.9, sz + dz / L * 2.4 - dx / L * 0.9))
TOTEM.append((1.0, 9.4))
for k, (x, z) in enumerate(TOTEM):
    new.append([f'[node name="Lantern{k + 1}" parent="Lanterns" instance=ExtResource("16_wltmo")]',
                "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, 0, %.3f)" % (x, z), ""])

out = "\n".join("\n".join(b) for b in kept).rstrip("\n") + "\n\n" + "\n".join("\n".join(b) for b in new)
open(SCN, "w", encoding="utf-8").write(out.rstrip("\n") + "\n")
print("trees kept", len(trees) - cnt.get("TreeF", 0), "forest+", cnt.get("TreeF", 0), "accent", len(accents),
      "bushes", len(bushes), "small", len(small), "bank", len(bank), "totems", len(TOTEM))
