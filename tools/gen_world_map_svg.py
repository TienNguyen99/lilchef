"""Bản đồ thế giới 110 điểm vẽ bằng SVG (sơ đồ duyệt bố cục + nền bản đồ trong game).

6 vùng theo vòng vị (Nổ, Cay, Ngọt, Chua, Umami, Sét), mỗi vùng 18 điểm:
12 bãi đánh trên 2 đường mòn, 2 trại lửa, 1 hang ẩn, 1 điểm sự kiện, 1 boss gác cổng, 1 Bếp Trưởng.
Cộng Làng ở tâm và Bàn Tiệc Cuối ngoài khơi = 110.

Chạy:  python tools/gen_world_map_svg.py  ->  docs/world_map/world_map_110.svg
"""
import math
import random
from pathlib import Path

W, H = 1600, 1000
CX, CY = 770, 492
RX, RY = 545, 372          # bán kính đảo (elip)
OUT = Path(__file__).resolve().parent.parent / "docs" / "world_map" / "world_map_110.svg"

# tông lạnh / trung tính (không dùng màu gỗ)
SEA = "#16223a"
SEA2 = "#1d2d4b"
INK = "#0e1424"
CREAM = "#e9eef5"
MIST = "#8b9bb4"
GOLD = "#e8c46a"

REGIONS = [
    # tên, tên vị, màu, màu đậm, Bếp Trưởng, gác cổng
    ("Nổ", "Firework Grove", "#f08aa8", "#a23a62", "Chef Blast", "Molten Blast Cherry"),
    ("Cay", "Forge Mountain", "#ee6a4a", "#8e2a2a", "Madam Blaze", "Roaring Magma Bull"),
    ("Ngọt", "Floating Isles", "#f2a6d6", "#8a3f7a", "Old Honey", "Ice Cream Bear"),
    ("Chua", "White Tundra", "#b8e07a", "#4f7a2a", "Madam Brine", "Frost Flan Colossus"),
    ("Umami", "Coral Abyss", "#5fd0c0", "#1f6e6a", "Old Soy", "Abyssal Squid"),
    ("Sét", "Stormgrass Plains", "#f0d45a", "#8a6a12", "Master Storm", "Storm Bull"),
]

rnd = random.Random(7)


def shore_r(a: float) -> float:
    """Hệ số bờ biển (gợn) theo góc."""
    return 1.0 + 0.045 * math.sin(a * 5 + 0.7) + 0.03 * math.sin(a * 11 + 2.1) + 0.018 * math.sin(a * 23)


def pt(frac: float, a: float) -> tuple[float, float]:
    s = shore_r(a)
    return CX + math.cos(a) * RX * frac * s, CY + math.sin(a) * RY * frac * s


def region_angle(i: int) -> float:
    return -math.pi / 2 + i * math.pi / 3


def f(v: float) -> str:
    return f"{v:.1f}"


# ------------------------------------------------------------------ đồ thị điểm
nodes: list[dict] = []
edges: list[tuple[int, int, str]] = []


def add(kind: str, x: float, y: float, reg: int, label: str = "") -> int:
    nodes.append({"kind": kind, "x": x, "y": y, "reg": reg, "label": label})
    return len(nodes) - 1


village = add("village", CX, CY, -1, "Làng")
RAD_IN = [0.2, 0.3, 0.4]
RAD_OUT = [0.6, 0.7, 0.8]
SIDE = math.radians(11)

for i in range(6):
    a = region_angle(i)
    L, R = [], []
    for k, r in enumerate(RAD_IN):
        wob = math.radians(rnd.uniform(-1.5, 1.5))
        L.append(add("glade", *pt(r, a - SIDE * (1.15 - 0.25 * k) + wob), i))
        R.append(add("glade", *pt(r, a + SIDE * (1.15 - 0.25 * k) - wob), i))
    gate = add("gate", *pt(0.5, a), i, REGIONS[i][5])
    for k, r in enumerate(RAD_OUT):
        wob = math.radians(rnd.uniform(-1.5, 1.5))
        L.append(add("glade", *pt(r, a - SIDE * (0.75 + 0.2 * k) + wob), i))
        R.append(add("glade", *pt(r, a + SIDE * (0.75 + 0.2 * k) - wob), i))
    chef = add("chef", *pt(0.93, a), i, REGIONS[i][4])
    camp1 = add("camp", *pt(0.3, a), i)
    camp2 = add("camp", *pt(0.7, a), i)
    cave = add("cave", *pt(0.45, a - math.radians(21)), i)
    event = add("event", *pt(0.62, a + math.radians(22)), i)
    # đường mòn
    edges += [(village, L[0], "trail"), (village, R[0], "trail")]
    for side in (L, R):
        edges += [(side[0], side[1], "trail"), (side[1], side[2], "trail"), (side[2], gate, "trail"),
                  (gate, side[3], "trail"), (side[3], side[4], "trail"), (side[4], side[5], "trail"),
                  (side[5], chef, "trail")]
    # lối cắt ngang qua trại lửa, nhánh rẽ hang ẩn / sự kiện
    edges += [(L[1], camp1, "cross"), (camp1, R[1], "cross"), (L[4], camp2, "cross"), (camp2, R[4], "cross"),
              (L[2], cave, "branch"), (R[3], event, "branch")]
    # đường ghép vị: bãi trong cùng sang vùng kề
    if i > 0:
        pass

# nối vùng kề (Đường Ghép): bãi R ngoài cùng vòng trong của vùng i với bãi L của vùng i+1
reg_nodes = {i: [n for n, d in enumerate(nodes) if d["reg"] == i and d["kind"] == "glade"] for i in range(6)}
for i in range(6):
    j = (i + 1) % 6
    gi, gj = reg_nodes[i], reg_nodes[j]
    # trong mỗi vùng thứ tự thêm: L0,R0,L1,R1,L2,R2,L3,R3,L4,R4,L5,R5
    for li, lj in ((5, 4), (9, 8)):   # R2 -> L2 (vòng trong), R4 -> L4 (vòng ngoài)
        edges.append((gi[li], gj[lj], "pair"))

banquet = add("banquet", CX + RX + 175, CY + 205, -1, "Bàn Tiệc Cuối")
for i in range(6):
    pass
edges.append(([n for n, d in enumerate(nodes) if d["kind"] == "chef" and d["reg"] == 2][0], banquet, "sea"))

assert len(nodes) == 110, len(nodes)

# ------------------------------------------------------------------ SVG
o: list[str] = []
w = o.append
w(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
  f'font-family="\'Times New Roman\', serif">')
w("<defs>")
# sóng biển
w(f'<pattern id="waves" width="60" height="34" patternUnits="userSpaceOnUse">'
  f'<rect width="60" height="34" fill="{SEA}"/>'
  f'<path d="M4 12 q8 -7 16 0 t16 0" fill="none" stroke="{SEA2}" stroke-width="2"/>'
  f'<path d="M34 28 q8 -7 16 0 t16 0" fill="none" stroke="{SEA2}" stroke-width="2"/></pattern>')
# dải hoa văn chìa khoá Hy Lạp cho viền
w(f'<pattern id="meander" width="28" height="28" patternUnits="userSpaceOnUse">'
  f'<rect width="28" height="28" fill="{INK}"/>'
  f'<path d="M2 26 V4 H22 V20 H10 V12 H16" fill="none" stroke="{GOLD}" stroke-width="2.2" stroke-linecap="square"/></pattern>')
# chấm hoa văn trong lòng vùng
for i, reg in enumerate(REGIONS):
    w(f'<pattern id="tex{i}" width="22" height="22" patternUnits="userSpaceOnUse" patternTransform="rotate({i * 30})">'
      f'<rect width="22" height="22" fill="{reg[2]}" fill-opacity="0.28"/>'
      f'<circle cx="5" cy="5" r="1.4" fill="{reg[3]}" fill-opacity="0.45"/>'
      f'<path d="M12 16 l4 -4 l4 4" fill="none" stroke="{reg[3]}" stroke-opacity="0.3" stroke-width="1"/></pattern>')
# bờ đảo
shore = []
for k in range(361):
    a = math.radians(k)
    x, y = pt(1.0, a)
    shore.append(f"{f(x)},{f(y)}")
w(f'<clipPath id="island"><polygon points="{" ".join(shore)}"/></clipPath>')
w("</defs>")

# nền + biển
w(f'<rect width="{W}" height="{H}" fill="url(#waves)"/>')
# vòng nước nông quanh đảo
for k, (sc, op) in enumerate(((1.1, 0.22), (1.05, 0.35))):
    pts = []
    for d in range(0, 361, 2):
        a = math.radians(d)
        s = shore_r(a) * sc
        pts.append(f"{f(CX + math.cos(a) * RX * s)},{f(CY + math.sin(a) * RY * s)}")
    w(f'<polygon points="{" ".join(pts)}" fill="#2a6f9e" fill-opacity="{op}"/>')
# đảo
w(f'<polygon points="{" ".join(shore)}" fill="#cfd8e4"/>')
w('<g clip-path="url(#island)">')
for i, reg in enumerate(REGIONS):
    a = region_angle(i)
    a0, a1 = a - math.pi / 6, a + math.pi / 6
    big = 2.0
    wedge = [f"{CX},{CY}"]
    for d in range(21):
        t = a0 + (a1 - a0) * d / 20
        wedge.append(f"{f(CX + math.cos(t) * RX * big)},{f(CY + math.sin(t) * RY * big)}")
    w(f'<polygon points="{" ".join(wedge)}" fill="{reg[2]}" fill-opacity="0.55"/>')
    w(f'<polygon points="{" ".join(wedge)}" fill="url(#tex{i})"/>')
# vòng độ khó: elip mờ
for fr in (0.5,):
    w(f'<ellipse cx="{CX}" cy="{CY}" rx="{RX * fr}" ry="{RY * fr}" fill="none" stroke="{INK}" '
      f'stroke-opacity="0.18" stroke-width="2" stroke-dasharray="2 8"/>')
# vết nứt ranh giới vùng
for i in range(6):
    b = region_angle(i) + math.pi / 6
    r2 = random.Random(91 * (i + 1))
    pts = []
    for k in range(13):
        t = k / 12
        j = 0 if k in (0, 12) else r2.uniform(-0.05, 0.05)
        x, y = pt(0.09 + t * 0.95, b + j)
        pts.append(f"{f(x)},{f(y)}")
    w(f'<polyline points="{" ".join(pts)}" fill="none" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>')
w("</g>")
# viền bờ biển
w(f'<polygon points="{" ".join(shore)}" fill="none" stroke="{INK}" stroke-width="4"/>')
w(f'<polygon points="{" ".join(shore)}" fill="none" stroke="{CREAM}" stroke-width="1.2" stroke-opacity="0.7" transform="translate(0 0)"/>')

# ---- hình trang trí theo vùng (nằm xa điểm)
def far_from_nodes(x, y, d=30):
    return all((x - n["x"]) ** 2 + (y - n["y"]) ** 2 > d * d for n in nodes)


def glyph(i, x, y, s):
    c, dk = REGIONS[i][2], REGIONS[i][3]
    if i == 0:   # cây anh đào
        return (f'<g><rect x="{f(x - 1.5)}" y="{f(y)}" width="3" height="{f(s * 0.9)}" fill="{INK}"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(s * 0.6)}" fill="{c}" stroke="{INK}" stroke-width="1.5"/>'
                f'<circle cx="{f(x - s * 0.2)}" cy="{f(y - s * 0.2)}" r="{f(s * 0.18)}" fill="#ffd3e0"/></g>')
    if i == 1:   # núi lửa
        return (f'<g><path d="M{f(x - s)} {f(y + s * 0.6)} L{f(x - s * 0.25)} {f(y - s * 0.6)} L{f(x + s * 0.25)} {f(y - s * 0.6)} '
                f'L{f(x + s)} {f(y + s * 0.6)} Z" fill="#5a3a4a" stroke="{INK}" stroke-width="1.5"/>'
                f'<path d="M{f(x - s * 0.2)} {f(y - s * 0.6)} L{f(x)} {f(y + s * 0.2)} L{f(x + s * 0.15)} {f(y - s * 0.6)}" fill="#f77622"/></g>')
    if i == 2:   # kẹo mút xoắn
        return (f'<g><rect x="{f(x - 1)}" y="{f(y)}" width="2" height="{f(s)}" fill="{CREAM}"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(s * 0.5)}" fill="{c}" stroke="{INK}" stroke-width="1.5"/>'
                f'<path d="M{f(x)} {f(y)} m-{f(s * 0.3)} 0 a{f(s * 0.3)} {f(s * 0.3)} 0 1 1 {f(s * 0.3)} {f(s * 0.3)}" '
                f'fill="none" stroke="#fff" stroke-width="1.5"/></g>')
    if i == 3:   # núi tuyết
        return (f'<g><path d="M{f(x - s)} {f(y + s * 0.6)} L{f(x)} {f(y - s * 0.7)} L{f(x + s)} {f(y + s * 0.6)} Z" '
                f'fill="#8b9bb4" stroke="{INK}" stroke-width="1.5"/>'
                f'<path d="M{f(x - s * 0.38)} {f(y - s * 0.2)} L{f(x)} {f(y - s * 0.7)} L{f(x + s * 0.38)} {f(y - s * 0.2)} '
                f'L{f(x + s * 0.12)} {f(y - s * 0.05)} L{f(x - s * 0.1)} {f(y - s * 0.25)} Z" fill="#ffffff"/></g>')
    if i == 4:   # nấm
        return (f'<g><rect x="{f(x - s * 0.15)}" y="{f(y)}" width="{f(s * 0.3)}" height="{f(s * 0.55)}" fill="{CREAM}" stroke="{INK}" stroke-width="1.2"/>'
                f'<path d="M{f(x - s * 0.6)} {f(y + s * 0.05)} Q{f(x)} {f(y - s * 0.9)} {f(x + s * 0.6)} {f(y + s * 0.05)} Z" '
                f'fill="{dk}" stroke="{INK}" stroke-width="1.5"/>'
                f'<circle cx="{f(x - s * 0.15)}" cy="{f(y - s * 0.25)}" r="{f(s * 0.09)}" fill="{c}"/></g>')
    # sét: đám mây + tia
    return (f'<g><path d="M{f(x - s * 0.7)} {f(y)} q0 -{f(s * 0.5)} {f(s * 0.5)} -{f(s * 0.4)} q{f(s * 0.3)} -{f(s * 0.4)} '
            f'{f(s * 0.7)} 0 q{f(s * 0.4)} 0 {f(s * 0.3)} {f(s * 0.4)} Z" fill="#5a6988" stroke="{INK}" stroke-width="1.5"/>'
            f'<path d="M{f(x)} {f(y)} l-{f(s * 0.2)} {f(s * 0.4)} h{f(s * 0.2)} l-{f(s * 0.15)} {f(s * 0.4)}" '
            f'fill="none" stroke="{GOLD}" stroke-width="2"/></g>')


w('<g clip-path="url(#island)">')
for i in range(6):
    a = region_angle(i)
    placed = 0
    tries = 0
    while placed < 9 and tries < 400:
        tries += 1
        fr = rnd.uniform(0.16, 0.95)
        aa = a + rnd.uniform(-0.48, 0.48)
        x, y = pt(fr, aa)
        if far_from_nodes(x, y, 34):
            w(glyph(i, x, y, rnd.uniform(9, 14)))
            nodes.append({"kind": "_deco", "x": x, "y": y, "reg": i, "label": ""})   # để hình sau không chồng lên
            placed += 1
w("</g>")
nodes[:] = [n for n in nodes if n["kind"] != "_deco"]

# ---- đường đi
STYLE = {
    "trail": f'stroke="{CREAM}" stroke-width="3.2" stroke-dasharray="7 5"',
    "cross": f'stroke="{CREAM}" stroke-width="2" stroke-dasharray="2 5"',
    "branch": f'stroke="{CREAM}" stroke-width="2" stroke-dasharray="2 5"',
    "pair": f'stroke="{GOLD}" stroke-width="2.4" stroke-dasharray="1 6" stroke-linecap="round"',
    "sea": f'stroke="{GOLD}" stroke-width="2" stroke-dasharray="10 8" stroke-opacity="0.8"',
}
for a_, b_, kind in edges:
    A, B = nodes[a_], nodes[b_]
    if kind == "sea":
        mx, my = (A["x"] + B["x"]) / 2 + 40, (A["y"] + B["y"]) / 2 + 60
        w(f'<path d="M{f(A["x"])} {f(A["y"])} Q{f(mx)} {f(my)} {f(B["x"])} {f(B["y"])}" fill="none" {STYLE[kind]}/>')
        continue
    w(f'<line x1="{f(A["x"])}" y1="{f(A["y"])}" x2="{f(B["x"])}" y2="{f(B["y"])}" '
      f'stroke="{INK}" stroke-width="6" stroke-opacity="0.35"/>' if kind == "trail" else "")
    w(f'<line x1="{f(A["x"])}" y1="{f(A["y"])}" x2="{f(B["x"])}" y2="{f(B["y"])}" {STYLE[kind]}/>')


# ---- điểm
def node_svg(n):
    x, y, k = n["x"], n["y"], n["kind"]
    reg = REGIONS[n["reg"]] if n["reg"] >= 0 else None
    c = reg[2] if reg else CREAM
    dk = reg[3] if reg else INK
    if k == "glade":
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="9" fill="{INK}"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="6.5" fill="{c}" stroke="{CREAM}" stroke-width="1.5"/>')
    if k == "camp":
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="10" fill="{INK}"/>'
                f'<path d="M{f(x)} {f(y - 7)} q6 6 3 11 h-6 q-3 -5 3 -11 Z" fill="#f77622"/>'
                f'<path d="M{f(x)} {f(y - 1)} q3 3 1.5 5 h-3 q-1.5 -2 1.5 -5 Z" fill="{GOLD}"/>')
    if k == "cave":
        return (f'<path d="M{f(x - 11)} {f(y + 8)} V{f(y - 1)} A11 10 0 0 1 {f(x + 11)} {f(y - 1)} V{f(y + 8)} Z" fill="{INK}" stroke="{c}" stroke-width="2"/>'
                f'<path d="M{f(x - 5)} {f(y + 8)} V{f(y + 1)} A5 5 0 0 1 {f(x + 5)} {f(y + 1)} V{f(y + 8)} Z" fill="#000"/>')
    if k == "event":
        return (f'<polygon points="{f(x)},{f(y - 11)} {f(x + 10)},{f(y - 5)} {f(x + 10)},{f(y + 6)} {f(x)},{f(y + 12)} '
                f'{f(x - 10)},{f(y + 6)} {f(x - 10)},{f(y - 5)}" fill="{INK}" stroke="{GOLD}" stroke-width="2"/>'
                f'<text x="{f(x)}" y="{f(y + 5)}" text-anchor="middle" font-size="14" font-weight="bold" fill="{GOLD}">!</text>')
    if k == "gate":
        return (f'<rect x="{f(x - 13)}" y="{f(y - 13)}" width="26" height="26" transform="rotate(45 {f(x)} {f(y)})" fill="{INK}"/>'
                f'<rect x="{f(x - 10)}" y="{f(y - 10)}" width="20" height="20" transform="rotate(45 {f(x)} {f(y)})" '
                f'fill="{dk}" stroke="{c}" stroke-width="2"/>'
                f'<path d="M{f(x - 5)} {f(y + 3)} l2 -7 l3 4 l3 -4 l2 7 Z" fill="{CREAM}"/>')
    if k == "chef":
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="19" fill="{INK}"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="15" fill="{dk}" stroke="{GOLD}" stroke-width="2.5"/>'
                f'<path d="M{f(x - 8)} {f(y + 5)} v-6 q0 -6 5 -5 q3 -5 6 0 q5 -1 5 5 v6 Z" fill="{CREAM}" stroke="{INK}" stroke-width="1.2"/>'
                f'<rect x="{f(x - 8)}" y="{f(y + 5)}" width="16" height="3.5" fill="{CREAM}" stroke="{INK}" stroke-width="1.2"/>')
    if k == "village":
        houses = ""
        for dx, dy, s in ((-14, 4, 1.0), (0, -6, 1.2), (14, 4, 1.0), (0, 12, 0.8)):
            hx, hy = x + dx, y + dy
            houses += (f'<rect x="{f(hx - 6 * s)}" y="{f(hy - 2 * s)}" width="{f(12 * s)}" height="{f(9 * s)}" fill="{CREAM}" stroke="{INK}" stroke-width="1.2"/>'
                       f'<path d="M{f(hx - 8 * s)} {f(hy - 2 * s)} L{f(hx)} {f(hy - 10 * s)} L{f(hx + 8 * s)} {f(hy - 2 * s)} Z" fill="#3a4466" stroke="{INK}" stroke-width="1.2"/>')
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="40" fill="{INK}" fill-opacity="0.55"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="36" fill="none" stroke="{GOLD}" stroke-width="2" stroke-dasharray="3 4"/>' + houses)
    if k == "banquet":
        return (f'<g><path d="M{f(x - 26)} {f(y + 20)} V{f(y - 6)} h8 v-8 h6 v8 h8 v-16 h8 v16 h8 v-8 h6 v8 h8 V{f(y + 20)} Z" '
                f'fill="#3a4466" stroke="{INK}" stroke-width="2"/>'
                f'<path d="M{f(x - 2)} {f(y + 20)} v-9 a4 4 0 0 1 8 0 v9" fill="{GOLD}" transform="translate(-2 0)"/>'
                f'<path d="M{f(x + 2)} {f(y - 22)} v-12 l10 4 l-10 4" fill="#e43b44" stroke="{INK}" stroke-width="1"/></g>')
    return ""


# đảo nhỏ của Bàn Tiệc Cuối
bq = nodes[banquet]
w(f'<ellipse cx="{f(bq["x"])}" cy="{f(bq["y"] + 14)}" rx="62" ry="34" fill="#2a6f9e" fill-opacity="0.35"/>')
w(f'<ellipse cx="{f(bq["x"])}" cy="{f(bq["y"] + 14)}" rx="46" ry="22" fill="#8b9bb4" stroke="{INK}" stroke-width="3"/>')
for n in nodes:
    w(node_svg(n))

# ---- chữ: tên vùng chạy theo vành biển, Bếp Trưởng, gác cổng
for i, reg in enumerate(REGIONS):
    a = region_angle(i)
    a0, a1 = a - 0.38, a + 0.38
    rr = 1.17 if math.sin(a) > 0.9 else 1.1
    sx, sy = CX + math.cos(a0) * RX * rr, CY + math.sin(a0) * RY * rr
    ex, ey = CX + math.cos(a1) * RX * rr, CY + math.sin(a1) * RY * rr
    sweep = 1
    if math.sin(a) > 0.3:   # nửa dưới: đảo chiều cho chữ không lộn ngược
        sx, sy, ex, ey = ex, ey, sx, sy
        sweep = 0
    w(f'<path id="lab{i}" d="M{f(sx)} {f(sy)} A{RX * rr} {RY * rr} 0 0 {sweep} {f(ex)} {f(ey)}" fill="none"/>')
    w(f'<text font-size="30" letter-spacing="6" fill="{reg[2]}" stroke="{INK}" stroke-width="5" paint-order="stroke">'
      f'<textPath href="#lab{i}" startOffset="50%" text-anchor="middle">{reg[0].upper()}</textPath></text>')
    cn = [n for n in nodes if n["kind"] == "chef" and n["reg"] == i][0]
    gn = [n for n in nodes if n["kind"] == "gate" and n["reg"] == i][0]
    for n, txt, fs, col in ((cn, reg[4], 13, GOLD), (gn, reg[5], 11, CREAM)):
        up = n is cn and math.sin(a) > 0.9
        w(f'<text x="{f(n["x"])}" y="{f(n["y"] + (-26 if up else (32 if n is cn else 26)))}" text-anchor="middle" font-size="{fs}" '
          f'fill="{col}" stroke="{INK}" stroke-width="3.5" paint-order="stroke">{txt}</text>')
w(f'<text x="{f(bq["x"])}" y="{f(bq["y"] + 58)}" text-anchor="middle" font-size="14" fill="{GOLD}" stroke="{INK}" '
  f'stroke-width="3.5" paint-order="stroke">Bàn Tiệc Cuối</text>')


# ---- la bàn
def compass(x, y, r):
    s = [f'<g><circle cx="{x}" cy="{y}" r="{r + 10}" fill="none" stroke="{GOLD}" stroke-width="1.5"/>',
         f'<circle cx="{x}" cy="{y}" r="{r + 4}" fill="{INK}" fill-opacity="0.6" stroke="{GOLD}" stroke-width="1" stroke-dasharray="2 3"/>']
    for k in range(8):
        a = -math.pi / 2 + k * math.pi / 4
        L = r if k % 2 == 0 else r * 0.55
        tip = (x + math.cos(a) * L, y + math.sin(a) * L)
        l = (x + math.cos(a - math.pi / 2) * r * 0.14, y + math.sin(a - math.pi / 2) * r * 0.14)
        rt = (x + math.cos(a + math.pi / 2) * r * 0.14, y + math.sin(a + math.pi / 2) * r * 0.14)
        s.append(f'<polygon points="{f(tip[0])},{f(tip[1])} {f(l[0])},{f(l[1])} {x},{y}" fill="{GOLD if k % 2 == 0 else MIST}"/>')
        s.append(f'<polygon points="{f(tip[0])},{f(tip[1])} {f(rt[0])},{f(rt[1])} {x},{y}" fill="{CREAM if k % 2 == 0 else "#5a6988"}"/>')
    s.append(f'<circle cx="{x}" cy="{y}" r="4" fill="{GOLD}"/>')
    s.append(f'<text x="{x}" y="{y - r - 16}" text-anchor="middle" font-size="16" fill="{GOLD}">B</text></g>')
    return "".join(s)


w(compass(175, 830, 52))

# ---- quái biển nhỏ + sóng xoáy trang trí
for (sx, sy, sc) in ((1330, 905, 1.0), (1460, 430, 0.8), (230, 190, 0.7)):
    w(f'<g transform="translate({sx} {sy}) scale({sc})" fill="none" stroke="{MIST}" stroke-width="2" stroke-opacity="0.7">'
      f'<path d="M-40 0 q10 -18 20 0 q10 18 20 0 q10 -18 20 0"/>'
      f'<path d="M-30 14 a10 10 0 1 1 10 -10" />'
      f'<path d="M22 -2 q8 -16 18 -6" /></g>')
w(f'<g transform="translate(1250 900)"><path d="M-36 -4 q12 -26 26 -6 q6 -22 20 -4 q8 -16 16 2" fill="none" '
  f'stroke="#5fd0c0" stroke-width="5" stroke-linecap="round"/>'
  f'<circle cx="-30" cy="-12" r="2" fill="{CREAM}"/></g>')

# ---- khung viền hoa văn
w(f'<rect x="10" y="10" width="{W - 20}" height="{H - 20}" fill="none" stroke="url(#meander)" stroke-width="22"/>')
w(f'<rect x="22" y="22" width="{W - 44}" height="{H - 44}" fill="none" stroke="{GOLD}" stroke-width="1.5"/>')
w(f'<rect x="4" y="4" width="{W - 8}" height="{H - 8}" fill="none" stroke="{GOLD}" stroke-width="2"/>')


def corner(x, y, sx, sy):
    return (f'<g transform="translate({x} {y}) scale({sx} {sy})">'
            f'<rect x="0" y="0" width="54" height="54" fill="{INK}" stroke="{GOLD}" stroke-width="2"/>'
            f'<path d="M27 8 L46 27 L27 46 L8 27 Z" fill="none" stroke="{GOLD}" stroke-width="2"/>'
            f'<path d="M27 16 L38 27 L27 38 L16 27 Z" fill="{GOLD}"/>'
            f'<path d="M60 14 q14 0 14 14 q0 10 -10 10 q-8 0 -8 -8 q0 -6 6 -6" fill="none" stroke="{GOLD}" stroke-width="2"/>'
            f'<path d="M14 60 q0 14 14 14 q10 0 10 -10 q0 -8 -8 -8 q-6 0 -6 6" fill="none" stroke="{GOLD}" stroke-width="2"/></g>')


w(corner(0, 0, 1, 1) + corner(W, 0, -1, 1) + corner(0, H, 1, -1) + corner(W, H, -1, -1))

# ---- khung tên bản đồ
tx, ty = 230, 92
w(f'<g><path d="M{tx - 170} {ty - 34} h340 l18 34 l-18 34 h-340 l-18 -34 Z" fill="{INK}" stroke="{GOLD}" stroke-width="2.5"/>'
  f'<path d="M{tx - 162} {ty - 26} h324 l13 26 l-13 26 h-324 l-13 -26 Z" fill="none" stroke="{GOLD}" stroke-width="1" stroke-dasharray="3 3"/>'
  f'<text x="{tx}" y="{ty + 10}" text-anchor="middle" font-size="32" letter-spacing="3" fill="{GOLD}">Đĩa Thế Giới</text></g>')

# ---- chú giải
lx, ly = 1270, 70
w(f'<g><rect x="{lx}" y="{ly}" width="290" height="276" rx="6" fill="{INK}" fill-opacity="0.9" stroke="{GOLD}" stroke-width="1.5"/>')
items = [("glade", "Bãi đánh (12/vùng)"), ("camp", "Trại lửa (2/vùng)"), ("cave", "Hang ẩn · mini boss"),
         ("event", "Điểm sự kiện"), ("gate", "Boss gác cổng"), ("chef", "Bếp Trưởng")]
for k, (kind, txt) in enumerate(items):
    yy = ly + 34 + k * 30
    w(node_svg({"kind": kind, "x": lx + 30, "y": yy, "reg": 0, "label": ""}))
    w(f'<text x="{lx + 60}" y="{yy + 5}" font-size="15" fill="{CREAM}">{txt}</text>')
yy = ly + 34 + 6 * 30
w(f'<line x1="{lx + 14}" y1="{yy}" x2="{lx + 46}" y2="{yy}" {STYLE["pair"]}/>'
  f'<text x="{lx + 60}" y="{yy + 5}" font-size="15" fill="{CREAM}">Đường Ghép (sang vùng kề)</text></g>')
w(f'<text x="{lx + 145}" y="{ly + 262}" text-anchor="middle" font-size="14" fill="{MIST}">6 vùng × 18 điểm + Làng + Bàn Tiệc = 110</text>')
w("</svg>")

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("\n".join(x for x in o if x), encoding="utf-8")
print(OUT, len(nodes), "nodes", len(edges), "edges")
