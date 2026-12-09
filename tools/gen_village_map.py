"""Bản thiết kế làng dạng ảnh pixel (1 chấm = 0.5 m) -> assets/world/maps/village_map.png + bản xem trước có chú thích.
Theo nguyên tắc level design (Kevin Lynch: path / edge / district / node / landmark):
- Landmark: cây cổ thụ ở sân + cổng bắc + cầu câu, nhìn thấy từ xa, định hướng không cần bản đồ.
- Path có thứ bậc: đường chính (cổng -> sân -> nam), đường nhánh tới cửa nhà, lối mòn (desire path) tới hồ/ruộng.
- District theo chức năng: nhà ở-nấu (TB), rèn bên suối (ĐB), nông (TN), chợ-hồ câu (ĐN).
- Edge: rừng, suối, hàng rào giới hạn vùng chơi tự nhiên. Node: sân, cầu, đầu cầu câu.
- Tránh đối xứng: nhà lệch, sân méo, đường cong.
Sửa bố cục: tô lại ảnh trong Aseprite (đúng màu chú thích) hoặc sửa file này.
    python -I tools/gen_village_map.py
"""
import math, random, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
import sys
DRAFT = "--old" not in sys.argv   # bố cục 2D (đã áp 2026-12-09); --old = bản cũ, chỉ ghi ảnh xem trước
W, H, PX, X0, Z0 = 80, 72, 0.5, -20.0, -14.0   # cao 72: thêm hồ lớn phía nam (z tới 22)
C = {"grass": (99, 199, 77), "meadow": (62, 137, 72), "forest": (38, 92, 66), "tree": (25, 60, 62), "dirt": (184, 111, 80),
     "trail": (194, 133, 105), "stone": (139, 155, 180), "sand": (228, 166, 114), "water": (0, 153, 219), "deep": (18, 78, 137),
     "house": (62, 39, 49), "field": (254, 174, 52), "herb": (181, 80, 136), "fence": (115, 62, 57), "dock": (232, 183, 150),
     "flower": (246, 117, 122), "landmark": (255, 255, 255),
     "cliff": (58, 68, 102), "ctree": (90, 105, 136)}
LEGEND = [("grass", "Cỏ"), ("meadow", "Cỏ cao"), ("forest", "Rừng"), ("tree", "Cây"), ("landmark", "Điểm mốc"), ("dirt", "Đường chính"),
          ("trail", "Lối mòn / sân nhà"), ("stone", "Sân đá"), ("house", "Nền nhà"), ("water", "Nước"), ("deep", "Nước sâu"), ("sand", "Bờ cát"),
          ("dock", "Cầu gỗ"), ("fence", "Hàng rào"), ("field", "Ruộng"), ("herb", "Vườn thơm"), ("flower", "Hoa"), ("cliff", "Cao nguyên (vách núi)"), ("ctree", "Cây trên núi")]
# nhà: tâm x, z, rộng, sâu (cửa ở mặt nam) — lệch nhau, không đối xứng
HOUSES = {"Bếp": (-7.5, -4.0, 3.6, 3.0), "Lò rèn": (7.5, -6.0, 3.4, 2.8), "Kho": (-9.5, 4.0, 3.2, 2.6), "Chợ": (4.5, 4.6, 3.6, 2.8)}
POND = (11.5, 8.6)

im = Image.new("RGB", (W, H), C["grass"])
px = im.load()


def cell(x, z):
    return int((x - X0) / PX), int((z - Z0) / PX)


def fill(fn, col):
    for j in range(H):
        for i in range(W):
            x, z = X0 + (i + .5) * PX, Z0 + (j + .5) * PX
            if fn(x, z):
                px[i, j] = C[col]


def seg_d(x, z, a, b):
    (ax, az), (bx, bz) = a, b
    t = max(0, min(1, ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2)))
    return math.hypot(x - (ax + (bx - ax) * t), z - (az + (bz - az) * t))


def path(pts, wd, col):
    # mép đường gợn nhẹ (không thẳng tắp như kẻ thước)
    fill(lambda x, z: min(seg_d(x, z, pts[k], pts[k + 1]) for k in range(len(pts) - 1))
         < wd + 0.09 * math.sin(x * 2.3 + z * 1.1) + 0.06 * math.sin(z * 3.1 - x * 0.7), col)


def blob(a, r=4.6, amp=0.3, seed=1.3):
    s = .5 + .5 * (.5 * math.sin(2 * a + seed) + .3 * math.sin(3 * a + 1.7 * seed) + .2 * math.sin(5 * a + 2.3 * seed))
    return r * (1 - amp * s)


def inblob(x, z, cx, cz, off=0.0, **k):
    dx, dz = x - cx, z - cz
    return math.hypot(dx, dz) < blob(math.atan2(dz, dx), **k) + off


# --- edges: rừng + cỏ cao viền ngoài (méo, không thẳng hàng) ---
rnd = random.Random(5)
fill(lambda x, z: abs(x) > 13.5 + 0.8 * math.sin(z * 0.7) or z < -10 + 0.6 * math.sin(x * 0.5) or z > 9.8 + 0.6 * math.sin(x * 0.6), "meadow")
fill(lambda x, z: abs(x) > 15.3 + 0.7 * math.sin(z * 0.9) or z < -11.6, "forest")   # phía nam là hồ, không còn rừng chắn
# --- vách núi (edge tự nhiên phía bắc, quay mặt về camera): cao nguyên sau làng, vòng xuống góc tây bắc;
#     chừa khe cho đường cổng (đèo) và suối (hẻm) ---
def is_cliff(x, z):
    north = z < -11.0 + 0.7 * math.sin(x * 0.5) + 0.3 * math.sin(x * 1.7)
    west = x < -14.8 + 0.5 * math.sin(z * 1.1) and z < -5.5 + 0.6 * math.sin(x)
    return (north or west) and abs(x - 0.5) > 1.4
# --- suối: từ rừng bắc, uốn qua lò rèn, đổ vào hồ, ra mép nam ---
sx = lambda z: 11.0 + 1.3 * math.sin(z * 0.33 + 0.4)
fill(lambda x, z: z < 5.6 and abs(x - sx(z)) < 1.3, "sand")   # bờ cát dọc suối
fill(lambda x, z: not DRAFT and z > 9.0 and abs(x - (12.2 + 0.7 * math.sin(z * 1.3))) < 1.15, "sand")
fill(lambda x, z: z < 5.0 and abs(x - sx(z)) < 0.85, "water")
fill(lambda x, z: z < 5.0 and abs(x - sx(z)) < 0.3, "deep")
fill(lambda x, z: not DRAFT and z > 9.5 and abs(x - (12.2 + 0.7 * math.sin(z * 1.3))) < 0.7, "water")
# 2D (2026-12-09): bỏ vách núi 3D -> mép bắc/tây bắc là rừng dày (cây sprite chắn đường)
fill(lambda x, z: is_cliff(x, z) and abs(x - sx(z)) > 1.3, "forest" if DRAFT else "cliff")
# --- hồ lớn phía nam (vùng câu cá chính): bờ lượn, bãi cát, chỗ sâu xa bờ; đảo nhỏ làm điểm mốc,
#     mũi đá phía tây (câu trên đá), cầu câu dài nối từ đường nam ---
LAKE_Z = lambda x: 13.4 + 0.9 * math.sin(x * 0.33 + 0.5) + 0.4 * math.sin(x * 0.95 + 2.0)
ISLAND = (8.5, 18.8)
ROCKS = (-13.5, 15.2)
fill(lambda x, z: z > LAKE_Z(x) - 1.6, "sand")
fill(lambda x, z: z > LAKE_Z(x), "water")
fill(lambda x, z: z > LAKE_Z(x) + 3.0 + 0.6 * math.sin(x * 0.5), "deep")
fill(lambda x, z: inblob(x, z, *ISLAND, r=2.2, seed=3.1) and True, "sand")
fill(lambda x, z: inblob(x, z, *ISLAND, r=1.5, seed=3.1), "grass")
fill(lambda x, z: inblob(x, z, *ROCKS, r=2.0, seed=0.7), "stone")
fill(lambda x, z: abs(x + 0.6) < 0.5 and LAKE_Z(x) - 1.2 < z < 19.4, "dock")
fill(lambda x, z: abs(z - 18.9) < 0.6 and abs(x + 0.6) < 2.0, "dock")
# --- hồ câu --- (bản 2D: bỏ hồ câu cạnh biển; suối chảy thẳng ra biển, câu cá ở biển + suối)
if not DRAFT:
    fill(lambda x, z: inblob(x, z, *POND, 1.7), "sand")   # bãi cát quanh hồ (khớp pond.gd beach_width + cát khô)
    fill(lambda x, z: inblob(x, z, *POND), "water")
else:
    fill(lambda x, z: 4.6 < z < LAKE_Z(x) + 0.4 and abs(x - sx(z)) < 1.3, "sand")
    fill(lambda x, z: 4.6 < z < LAKE_Z(x) + 0.4 and abs(x - sx(z)) < 0.85, "water")
    fill(lambda x, z: 4.6 < z < LAKE_Z(x) - 1.0 and abs(x - sx(z)) < 0.3, "deep")
fill(lambda x, z: not DRAFT and inblob(x, z, *POND, -2.0), "deep")
# --- sân (node trung tâm): méo, lệch tây bắc ---
fill(lambda x, z: inblob(x, z, -0.8, -0.6, r=2.3, amp=0.22, seed=4.0), "dirt")   # Style 01: không sân đá, khoảng đất nhỏ quanh giếng
# --- đường chính: cổng bắc -> sân -> nam (cong) ---
path([(0.6, -13), (1.1, -10.6), (0.0, -8.4), (-0.9, -6.0), (-0.3, -3.2), (-0.8, -0.6)], 0.6, "dirt")
path([(-0.8, -0.6), (-0.2, 2.2), (-0.9, 4.6), (0.6, 7.0), (0.2, 9.5), (-0.6, 12.6)], 0.5, "dirt")
# --- nhà + sân trước + đường nhánh tới cửa ---
# trạm ngoài trời (không nhà): khoảng đất nhỏ tròn méo quanh trạm, không nền nhà
for n, (hx, hz, w, d) in HOUSES.items():
    fill(lambda x, z, hx=hx, hz=hz: inblob(x, z, hx, hz + 0.5, r=2.0, amp=0.3, seed=hx), "dirt")
DOOR = {n: (hx - w * 0.18, hz + d / 2 + 0.4) for n, (hx, hz, w, d) in HOUSES.items()}
path([DOOR["Bếp"], (-6.4, -1.6), (-4.4, -1.0), (-0.8, -0.6)], 0.36, "dirt")
path([DOOR["Lò rèn"], (6.9, -3.6), (3.8, -2.2), (-0.8, -0.6)], 0.36, "dirt")
path([DOOR["Kho"], (-9.8, 6.0), (-6.0, 5.0), (-3.6, 2.8), (-0.8, -0.6)], 0.36, "dirt")
path([DOOR["Chợ"], (3.9, 6.6), (1.4, 6.4), (-0.8, -0.6)], 0.36, "dirt")
# lối mòn (desire paths): chợ -> cầu câu; lò rèn -> bờ suối (tôi thép); bếp -> vườn thơm; kho -> ruộng
a = math.atan2(-(POND[1] - 5.6), -(POND[0] - 4.5))
rs = blob(a)
dock0 = (POND[0] + rs * math.cos(a), POND[1] + rs * math.sin(a))
if not DRAFT:
    path([(5.5, 6.4), (7.2, 6.4), dock0], 0.45, "trail")
path([(8.9, -4.6), (9.9, -4.2)], 0.4, "trail")
path([(-9.2, -2.4), (-10.6, -2.0)], 0.4, "trail")
path([(-9.8, 6.0), (-10.4, 7.2)], 0.45, "trail")
# cầu gỗ qua suối (lò rèn sang bờ đông) + cầu câu vào hồ
fill(lambda x, z: abs(z + 4.2) < 0.55 and abs(x - sx(z)) < 1.15, "dock")
ux, uz = -math.cos(a), -math.sin(a)
fill(lambda x, z: not DRAFT and abs((x - dock0[0]) * -uz + (z - dock0[1]) * ux) < 0.5 and -0.6 < (x - dock0[0]) * ux + (z - dock0[1]) * uz < 2.3, "dock")
# --- district nông: ruộng có rào, cổng rào mở về phía kho ---
FIELD = (-15.0, -7.4, 6.4, 10.2) if DRAFT else (-14.0, -8.2, 7.0, 9.6)   # bản 2D: vừa vườn 5x3 (garden_field.gd)
fx0, fx1, fz0, fz1 = FIELD
fill(lambda x, z: fx0 < x < fx1 and fz0 < z < fz1, "field")
fill(lambda x, z: (fx0 - 0.4 < x < fx1 + 0.4 and fz0 - 0.4 < z < fz1 + 0.4) and not (fx0 < x < fx1 and fz0 < z < fz1) and not (-10.9 < x < -9.9 and z < fz0 + 0.1), "fence")
# chuồng nuôi (rào tròn, cửa mở về phía bắc ra đường)
PEN = (-5.0, 8.4)
fill(lambda x, z: math.hypot(x - PEN[0], z - PEN[1]) < 2.3, "trail")
fill(lambda x, z: 2.0 < math.hypot(x - PEN[0], z - PEN[1]) < 2.4 and not (abs(x - PEN[0]) < 0.6 and z < PEN[1]), "fence")
path([(PEN[0], PEN[1] - 2.2), (-3.0, 5.2)], 0.4, "trail")
# vườn thơm cạnh bếp (phía tây), hoa rải lẻ
fill(lambda x, z: -11.6 < x < -9.9 and -5.2 < z < -2.6, "herb")
for x, z in [(-4.8, 6.2), (5.6, -8.6), (-2.6, 8.4), (13.6, 4.4), (-13.0, -3.6), (2.8, -9.4), (-5.6, -8.2)]:
    i, j = cell(x, z)
    px[i, j] = C["flower"]
# --- cây: rừng dày ở viền, cụm nhỏ trong làng (không rải đều) ---
for k in range(300):
    x, z = rnd.uniform(-20, 20), rnd.uniform(-14, 14)
    i, j = cell(x, z)
    if 0 <= i < W and 0 <= j < H and px[i, j] in (C["forest"], C["meadow"]):
        px[i, j] = C["tree"]
    elif 0 <= i < W and 0 <= j < H and px[i, j] == C["cliff"] and rnd.random() < 0.6:
        px[i, j] = C["ctree"]
for x, z in [(-12.6, 0.2), (-12.0, 1.4), (3.0, -9.0), (-3.2, -9.4), (13.4, -9.4), (6.4, 9.6), (-13.2, -7.6), (2.6, 9.8)]:
    i, j = cell(x, z)
    px[i, j] = C["tree"]
# --- landmarks ---
LANDMARKS = {"Cây cổ thụ": (-2.6, -2.4), "Cổng": (0.5, -10.6)}
for n, (x, z) in LANDMARKS.items():
    i, j = cell(x, z)
    for di in (0, 1):
        for dj in (0, 1):
            px[i + di, j + dj] = C["landmark"]
os.makedirs(os.path.join(ROOT, "assets", "maps"), exist_ok=True)
im.save(os.path.join(ROOT, "assets", "world", "maps", "village_map.png") if DRAFT else os.path.join(ROOT, "docs", "art_tests", "village_map_old.png"))

# --- bản xem trước ---
K = 10
prev = Image.new("RGB", (W * K + 240, H * K), (24, 20, 37))
prev.paste(im.resize((W * K, H * K), Image.NEAREST), (0, 0))
d = ImageDraw.Draw(prev)
try:
    f, fb = ImageFont.truetype("arial.ttf", 15), ImageFont.truetype("arialbd.ttf", 15)
except OSError:
    f = fb = ImageFont.load_default()


def label(t, x, z):
    i, j = cell(x, z)
    d.text((i * K - 4 * len(t), j * K - 8), t, fill=(255, 255, 255), font=fb, stroke_width=2, stroke_fill=(24, 20, 37))


for n, (hx, hz, w, dd) in HOUSES.items():
    label(n, hx, hz)
for n, (x, z) in LANDMARKS.items():
    label(n, x + 1.6, z + 1.2)
for t, (x, z) in {**({} if DRAFT else {"Hồ câu": (11.6, 9.4)}), "Sân": (0.6, 0.4), "Suối": (12.8, -8.0), "Ruộng": (-11.0, 8.3), "Vườn thơm": (-10.8, -6.2),
                  "Cầu": (12.6, -5.2), "Đường nam": (1.8, 11.0), "Chuồng": (-5.0, 8.6),
                  ("BIỂN" if DRAFT else "HỒ LỚN"): (-7.0, 18.5), "Cầu câu": (3.4, 18.9), "Đảo": (8.5, 18.9), "Mũi đá": (-13.5, 15.2)}.items():
    label(t, x, z)
a0, b0 = cell(-15, -11)
c0, e0 = cell(15, 19.6)
d.rectangle((a0 * K, b0 * K, c0 * K, e0 * K), outline=(255, 255, 255), width=1)
y = 10
for n, lab in LEGEND:
    d.rectangle((W * K + 14, y, W * K + 34, y + 16), fill=C[n], outline=(90, 90, 110))
    d.text((W * K + 42, y), lab, fill=(255, 255, 255), font=f)
    y += 23
d.text((W * K + 14, y + 8), "1 chấm = 0.5 m", fill=(200, 200, 200), font=f)
d.text((W * K + 14, y + 28), "khung trắng = vùng đi được", fill=(200, 200, 200), font=f)
prev.save(os.path.join(ROOT, "docs", "art_tests", "village_map_plan.png" if DRAFT else "village_map_plan_old.png"))
print("map", im.size)
