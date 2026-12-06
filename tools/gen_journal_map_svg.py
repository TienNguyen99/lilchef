"""Bản đồ thế giới kiểu Nhật Ký Đầu Bếp (SVG): hai trang sổ mở, đảo vẽ mực + màu nước.

Không đối xứng, không vòng tròn: làng ở bờ nam, 6 vùng quanh Hồ Nhạt giữa đảo (sương Vô Vị),
Bàn Tiệc Cuối là lâu đài trên đảo giữa hồ. Mỗi vùng 18 điểm: 2 đường mòn uốn theo địa hình
(12 bãi), gác cổng giữa đường, Bếp Trưởng ở cuối, 2 trại lửa, 1 hang ẩn, 1 điểm sự kiện.
Vùng kề nhau trên Vòng Vị thì giáp ranh trên đảo; Đường Ghép = lối băng qua ranh giới.
Cùng giấy / mực với Sổ Menu (tools/gen_book_svg.py).

Chạy:  python tools/gen_journal_map_svg.py  ->  docs/world_map/journal_map.svg + assets/data/journal_map.json (dữ liệu game)
"""
import math
import random
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "world_map" / "journal_map.svg"
PW, PH = 560, 660           # một trang
EDGE = 26
W, H = PW * 2 + EDGE * 2, PH + EDGE * 2
OX, OY = EDGE, EDGE          # gốc toạ độ trang trái
INK = "#26324a"
INK2 = "#5d6f88"
GOLD = "#ffd166"
PAPER0, PAPER1 = "#f3f5f8", "#e2e7ee"
NOTE_FONT = "'Segoe Print', 'Segoe UI', sans-serif"
SERIF = "'Times New Roman', serif"

rnd = random.Random(5)


def f(v):
    return f"{v:.1f}"


def smooth(pts, closed=False, k=0.5):
    """Catmull-Rom -> đường cong Bezier."""
    n = len(pts)
    if n < 2:
        return ""
    P = pts + pts[:3] if closed else [pts[0]] + pts + [pts[-1]]
    d = f"M{f(P[1][0] + OX)} {f(P[1][1] + OY)}" if not closed else f"M{f(pts[0][0] + OX)} {f(pts[0][1] + OY)}"
    rng_ = range(n) if closed else range(1, n)
    for i in rng_:
        if closed:
            p0, p1, p2, p3 = P[i - 1] if i > 0 else pts[-1], P[i], P[i + 1], P[i + 2]
        else:
            p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        c1 = (p1[0] + (p2[0] - p0[0]) * k / 3, p1[1] + (p2[1] - p0[1]) * k / 3)
        c2 = (p2[0] - (p3[0] - p1[0]) * k / 3, p2[1] - (p3[1] - p1[1]) * k / 3)
        d += f" C{f(c1[0] + OX)} {f(c1[1] + OY)} {f(c2[0] + OX)} {f(c2[1] + OY)} {f(p2[0] + OX)} {f(p2[1] + OY)}"
    return d + (" Z" if closed else "")


def wobble(pts, amp, step=14, seed=1):
    """Chia nhỏ đường + rung nhẹ cho giống nét tay."""
    r = random.Random(seed)
    out = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        L = math.dist(a, b)
        n = max(1, int(L / step))
        for j in range(n):
            t = j / n
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            out.append((x + r.uniform(-amp, amp), y + r.uniform(-amp, amp)))
    return out


# ------------------------------------------------------------------ địa lý (toạ độ trong 2 trang, 0..1120 x 0..660)
COAST = [(470, 615), (360, 622), (250, 600), (150, 552), (88, 475), (62, 385), (74, 296), (102, 210), (160, 132),
         (250, 82), (350, 66), (440, 92), (520, 66), (620, 54), (720, 66), (820, 60), (915, 88), (990, 145),
         (1035, 222), (1045, 308), (1022, 396), (1040, 470), (1000, 548), (920, 598), (810, 620), (700, 608),
         (610, 630), (535, 612)]
LAKE = [(560, 268), (610, 255), (650, 285), (655, 330), (622, 372), (566, 382), (522, 360), (512, 312)]
VILLAGE = (470, 590)
BANQUET = (585, 318)

# 6 vùng theo Vòng Vị: Nổ, Cay, Ngọt, Chua, Umami, Sét
REG = [
    dict(name="Nổ", sub="Rừng Anh Đào Pháo", col="#f08aa8", dk="#a23a62", chef="Chef Blast", gate="Molten Blast Cherry",
         blob=[(300, 520, 150), (190, 450, 120), (380, 470, 90)]),
    dict(name="Cay", sub="Núi Lửa Rèn", col="#ee6a4a", dk="#8e2a2a", chef="Madam Blaze", gate="Roaring Magma Bull",
         blob=[(200, 250, 140), (300, 200, 90), (130, 330, 80)]),
    dict(name="Ngọt", sub="Đồi Kẹo Mây", col="#f2a6d6", dk="#8a3f7a", chef="Old Honey", gate="Ice Cream Bear",
         blob=[(480, 150, 120), (610, 130, 90), (420, 200, 80)]),
    dict(name="Chua", sub="Đỉnh Tuyết Chanh", col="#b8e07a", dk="#4f7a2a", chef="Madam Brine", gate="Frost Flan Colossus",
         blob=[(820, 160, 140), (930, 200, 90), (720, 120, 80)]),
    dict(name="Umami", sub="Bờ San Hô Nấm", col="#5fd0c0", dk="#1f6e6a", chef="Old Soy", gate="Abyssal Squid",
         blob=[(900, 420, 130), (820, 380, 90), (960, 500, 70)]),
    dict(name="Sét", sub="Đồng Cỏ Bão", col="#f0d45a", dk="#8a6a12", chef="Master Storm", gate="Storm Bull",
         blob=[(690, 500, 130), (590, 470, 90), (780, 560, 70)]),
]
# ranh giới vùng (từ bờ hồ ra biển)
BORDERS = [
    [(520, 355), (455, 380), (330, 380), (200, 390), (66, 392)],                  # Nổ | Cay
    [(530, 290), (470, 245), (400, 175), (350, 120), (330, 70)],                  # Cay | Ngọt
    [(625, 262), (660, 190), (690, 120), (705, 62)],                             # Ngọt | Chua
    [(655, 315), (760, 300), (880, 315), (1042, 318)],                           # Chua | Umami
    [(640, 360), (740, 420), (820, 500), (850, 616)],                            # Umami | Sét
    [(560, 382), (540, 470), (505, 560), (500, 618)],                            # Sét | Nổ (làng nằm sát)
]
# hai đường mòn mỗi vùng: 3 bãi -> gác cổng -> 3 bãi -> Bếp Trưởng (toạ độ tay theo địa hình)
TRAILS = [
    dict(A=[(440, 560), (395, 520), (350, 500)], B=[(425, 600), (370, 595), (315, 575)], gate=(270, 505),
         A2=[(215, 470), (175, 440), (135, 430)], B2=[(240, 560), (190, 545), (145, 520)], chef=(100, 470),
         camps=[(380, 555), (175, 490)], cave=(255, 420), event=(320, 440)),
    dict(A=[(300, 365), (270, 330), (230, 315)], B=[(200, 375), (150, 355), (115, 330)], gate=(190, 280),
         A2=[(215, 240), (245, 205), (230, 165)], B2=[(140, 250), (125, 210), (150, 170)], chef=(190, 130),
         camps=[(195, 335), (185, 215)], cave=(95, 285), event=(300, 255)),
    dict(A=[(430, 205), (465, 225), (505, 215)], B=[(415, 145), (450, 120), (490, 130)], gate=(540, 175),
         A2=[(580, 205), (615, 190), (645, 160)], B2=[(575, 135), (610, 110), (640, 100)], chef=(670, 115),
         camps=[(465, 170), (610, 150)], cave=(385, 95), event=(530, 95)),
    dict(A=[(700, 175), (740, 150), (785, 140)], B=[(690, 250), (735, 265), (780, 250)], gate=(830, 205),
         A2=[(875, 170), (915, 150), (950, 175)], B2=[(870, 245), (915, 260), (955, 250)], chef=(985, 210),
         camps=[(740, 205), (915, 205)], cave=(800, 95), event=(830, 285)),
    dict(A=[(700, 340), (745, 345), (790, 335)], B=[(760, 395), (800, 420), (840, 395)], gate=(880, 360),
         A2=[(925, 345), (965, 370), (990, 405)], B2=[(890, 430), (920, 470), (945, 505)], chef=(985, 470),
         camps=[(790, 375), (945, 430)], cave=(1010, 335), event=(860, 480)),
    dict(A=[(520, 590), (565, 560), (600, 520)], B=[(580, 615), (630, 600), (670, 575)], gate=(650, 470),
         A2=[(700, 450), (740, 470), (775, 505)], B2=[(700, 545), (745, 570), (790, 590)], chef=(810, 545),
         camps=[(615, 575), (750, 520)], cave=(610, 410), event=(545, 455)),
]
NOTES = [
    (250, 640, "Anh đào nổ lách tách cả đêm", -3),
    (60, 175, "Đừng đứng sau bò!", -8),
    (640, 36, "Mây ở đây ăn được?", 3),
    (885, 92, "Tuyết chua như chanh", 3),
    (1000, 560, "Nấm phát sáng, đừng ăn sống", -4),
    (560, 650, "Gió giật, giữ mũ", 2),
    (583, 246, "Sương Vô Vị: tránh xa", 0),
]

# ------------------------------------------------------------------ đồ thị
nodes, edges = [], []


def add(kind, p, reg=-1, label=""):
    nodes.append(dict(kind=kind, x=p[0], y=p[1], reg=reg, label=label))
    return len(nodes) - 1


vil = add("village", VILLAGE, -1, "Làng")
reg_glades = {}
for i, t in enumerate(TRAILS):
    A = [add("glade", p, i) for p in t["A"]]
    B = [add("glade", p, i) for p in t["B"]]
    g = add("gate", t["gate"], i, REG[i]["gate"])
    A2 = [add("glade", p, i) for p in t["A2"]]
    B2 = [add("glade", p, i) for p in t["B2"]]
    c = add("chef", t["chef"], i, REG[i]["chef"])
    c1, c2 = add("camp", t["camps"][0], i), add("camp", t["camps"][1], i)
    cv, ev = add("cave", t["cave"], i), add("event", t["event"], i)
    for side, side2 in ((A, A2), (B, B2)):
        edges += [(side[0], side[1], "trail"), (side[1], side[2], "trail"), (side[2], g, "trail"),
                  (g, side2[0], "trail"), (side2[0], side2[1], "trail"), (side2[1], side2[2], "trail"), (side2[2], c, "trail")]
    edges += [(A[1], c1, "side"), (c1, B[1], "side"), (A2[1], c2, "side"), (c2, B2[1], "side"),
              (A[2], cv, "side"), (A2[0], ev, "side")]
    reg_glades[i] = A + B + A2 + B2
# làng -> đầu đường của Nổ và Sét
edges += [(vil, reg_glades[0][0], "trail"), (vil, reg_glades[0][3], "trail"),
          (vil, reg_glades[5][0], "trail"), (vil, reg_glades[5][3], "trail")]
# Đường Ghép: 2 cặp bãi gần nhau nhất băng qua mỗi ranh giới vùng kề
for i in range(6):
    j = (i + 1) % 6
    pairs = sorted(((math.dist((nodes[a]["x"], nodes[a]["y"]), (nodes[b]["x"], nodes[b]["y"])), a, b)
                    for a in reg_glades[i] for b in reg_glades[j]))
    used = set()
    k = 0
    for d, a, b in pairs:
        if a in used or b in used:
            continue
        edges.append((a, b, "pair"))
        used |= {a, b}
        k += 1
        if k == 2:
            break
bq = add("banquet", BANQUET, -1, "Bàn Tiệc Cuối")
assert len(nodes) == 110, len(nodes)

# dữ liệu cho game (PlateData đọc file này): cùng toạ độ, cùng đồ thị với hình vẽ
import json
DATA = Path(__file__).resolve().parent.parent / "assets" / "data" / "journal_map.json"
DATA.parent.mkdir(parents=True, exist_ok=True)
DATA.write_text(json.dumps({
    "size": [PW * 2, PH],
    "nodes": [[n["kind"], n["reg"], round(n["x"], 1), round(n["y"], 1)] for n in nodes],
    "edges": [[a, b, k] for a, b, k in edges],
    "coast": [list(p) for p in COAST], "lake": [list(p) for p in LAKE],
    "borders": [[list(p) for p in b] for b in BORDERS],
}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

# ------------------------------------------------------------------ vẽ
o = []
w = o.append
w(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
w("<defs>")
w(f'<linearGradient id="pp" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{PAPER0}"/>'
  f'<stop offset="1" stop-color="{PAPER1}"/></linearGradient>')
w('<linearGradient id="gutL" x1="1" y1="0" x2="0" y2="0"><stop offset="0" stop-color="#1c2638" stop-opacity="0.32"/>'
  '<stop offset="0.4" stop-color="#1c2638" stop-opacity="0.06"/><stop offset="1" stop-color="#1c2638" stop-opacity="0"/></linearGradient>')
w('<linearGradient id="gutR" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1c2638" stop-opacity="0.32"/>'
  '<stop offset="0.4" stop-color="#1c2638" stop-opacity="0.06"/><stop offset="1" stop-color="#1c2638" stop-opacity="0"/></linearGradient>')
w('<linearGradient id="lea" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="#26324a"/>'
  '<stop offset="0.5" stop-color="#1a2236"/><stop offset="1" stop-color="#10141f"/></linearGradient>')
# nét gạch núi / biển kẻ ngang mực nhạt
w(f'<pattern id="seaHatch" width="12" height="9" patternUnits="userSpaceOnUse">'
  f'<path d="M0 6 q3 -3 6 0 t6 0" fill="none" stroke="{INK2}" stroke-opacity="0.35" stroke-width="0.9"/></pattern>')
w(f'<pattern id="lakeHatch" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(35)">'
  f'<line x1="0" y1="0" x2="0" y2="7" stroke="{INK2}" stroke-opacity="0.35" stroke-width="1"/></pattern>')
coast_w = wobble(COAST, 2.2, 12, 3)
w(f'<clipPath id="isl"><path d="{smooth(coast_w, True)}"/></clipPath>')
w("</defs>")

# bìa da + xấp giấy + hai trang
w(f'<rect width="{W}" height="{H}" rx="14" fill="url(#lea)"/>')
w(f'<rect x="5" y="5" width="{W - 10}" height="{H - 10}" rx="10" fill="none" stroke="#9fb3cc" stroke-width="2"/>')
for i in range(4):
    g_ = EDGE - 6 + i * 1.6
    w(f'<rect x="{f(g_)}" y="{f(g_)}" width="{f(W - 2 * g_)}" height="{f(H - 2 * g_)}" rx="2" fill="{"#e6ebf1" if i % 2 == 0 else "#b9c4d2"}"/>')
w(f'<rect x="{OX}" y="{OY}" width="{PW * 2}" height="{PH}" fill="url(#pp)"/>')
for _ in range(260):   # đốm giấy
    w(f'<circle cx="{f(OX + rnd.random() * PW * 2)}" cy="{f(OY + rnd.random() * PH)}" r="{f(rnd.uniform(0.4, 1.5))}" '
      f'fill="{INK2}" fill-opacity="{rnd.uniform(0.04, 0.1):.2f}"/>')

# biển: kẻ sóng mực
w(f'<rect x="{OX}" y="{OY}" width="{PW * 2}" height="{PH}" fill="url(#seaHatch)"/>')
# vệt nước nông quanh bờ (màu nước loang)
w(f'<path d="{smooth(wobble(COAST, 2, 12, 4), True)}" fill="none" stroke="#8fc6e8" stroke-opacity="0.45" stroke-width="26" stroke-linejoin="round"/>')
w(f'<path d="{smooth(coast_w, True)}" fill="{PAPER0}"/>')

# màu nước theo vùng (loang chồng nhẹ ở ranh giới)
w('<g clip-path="url(#isl)">')
for i, r in enumerate(REG):
    for (x, y, rad) in r["blob"]:
        pts = []
        rr = random.Random(i * 31 + int(x))
        for k in range(14):
            a = k / 14 * math.tau
            s = rad * rr.uniform(0.78, 1.1)
            pts.append((x + math.cos(a) * s, y + math.sin(a) * s * 0.8))
        w(f'<path d="{smooth(pts, True)}" fill="{r["col"]}" fill-opacity="0.33"/>')
# mép màu đậm hơn (nước đọng ở rìa vệt loang)
for i, r in enumerate(REG):
    x, y, rad = r["blob"][0]
    pts = []
    rr = random.Random(i * 7)
    for k in range(14):
        a = k / 14 * math.tau
        s = rad * rr.uniform(0.6, 0.85)
        pts.append((x + math.cos(a) * s, y + math.sin(a) * s * 0.8))
    w(f'<path d="{smooth(pts, True)}" fill="none" stroke="{r["col"]}" stroke-opacity="0.5" stroke-width="3"/>')
w("</g>")

# ranh giới vùng: nét mực chấm gạch
for k, b in enumerate(BORDERS):
    w(f'<path d="{smooth(wobble(b, 1.5, 10, 20 + k))}" fill="none" stroke="{INK}" stroke-opacity="0.55" '
      f'stroke-width="1.6" stroke-dasharray="6 3 1.5 3"/>')

# hồ Nhạt + sương Vô Vị
lake_w = wobble(LAKE, 1.5, 10, 9)
w(f'<path d="{smooth(lake_w, True)}" fill="#cfe3f1"/>')
w(f'<path d="{smooth(lake_w, True)}" fill="url(#lakeHatch)" stroke="{INK}" stroke-width="2"/>')
for k in range(9):   # cuộn sương xám
    a = k / 9 * math.tau
    x, y = 583 + math.cos(a) * 70, 318 + math.sin(a) * 58
    w(f'<path d="M{f(x - 16 + OX)} {f(y + OY)} q8 -12 16 0 q8 -12 16 0" fill="none" stroke="{INK2}" stroke-opacity="0.45" stroke-width="1.5"/>')


# ---- hình vẽ tay theo vùng
def ink_glyph(i, x, y, s):
    X, Y = x + OX, y + OY
    st = f'stroke="{INK}" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"'
    c = REG[i]["col"]
    if i == 0:
        return (f'<path d="M{f(X)} {f(Y + s)} V{f(Y)}" fill="none" {st}/>'
                f'<path d="M{f(X - s)} {f(Y)} q0 -{f(s)} {f(s)} -{f(s)} q{f(s)} 0 {f(s)} {f(s)} q-{f(s)} {f(s * 0.5)} -{f(s * 2)} 0z" fill="{c}" fill-opacity="0.7" {st}/>')
    if i == 1:
        return (f'<path d="M{f(X - s * 1.3)} {f(Y + s * 0.7)} L{f(X - s * 0.3)} {f(Y - s * 0.8)} h{f(s * 0.6)} L{f(X + s * 1.3)} {f(Y + s * 0.7)}" fill="#c9b8c0" {st}/>'
                f'<path d="M{f(X - s * 0.6)} {f(Y)} l{f(s * 0.3)} -{f(s * 0.3)} m{f(s * 0.3)} {f(s * 0.6)} l{f(s * 0.3)} -{f(s * 0.4)}" fill="none" {st}/>'
                f'<path d="M{f(X - s * 0.2)} {f(Y - s * 0.8)} l{f(s * 0.2)} {f(s * 0.7)} l{f(s * 0.2)} -{f(s * 0.7)}" fill="#f77622" stroke="none"/>')
    if i == 2:
        return (f'<path d="M{f(X - s * 1.2)} {f(Y)} q{f(s * 0.3)} -{f(s * 0.8)} {f(s)} -{f(s * 0.4)} q{f(s * 0.6)} -{f(s * 0.6)} {f(s * 1.2)} 0 '
                f'q{f(s * 0.6)} 0 {f(s * 0.3)} {f(s * 0.5)}z" fill="#ffffff" {st}/>'
                f'<circle cx="{f(X + s * 1.2)}" cy="{f(Y + s * 0.9)}" r="{f(s * 0.4)}" fill="{c}" {st}/>'
                f'<path d="M{f(X + s * 1.2)} {f(Y + s * 1.3)} v{f(s * 0.7)}" {st}/>')
    if i == 3:
        return (f'<path d="M{f(X - s * 1.3)} {f(Y + s * 0.7)} L{f(X)} {f(Y - s)} L{f(X + s * 1.3)} {f(Y + s * 0.7)}" fill="#e9eef5" {st}/>'
                f'<path d="M{f(X - s * 0.45)} {f(Y - s * 0.4)} l{f(s * 0.25)} {f(s * 0.2)} l{f(s * 0.2)} -{f(s * 0.25)} l{f(s * 0.25)} {f(s * 0.25)} l{f(s * 0.2)} -{f(s * 0.2)}" fill="none" {st}/>'
                f'<path d="M{f(X + s * 0.2)} {f(Y + s * 0.7)} l{f(s * 0.3)} -{f(s * 0.6)} l{f(s * 0.3)} {f(s * 0.6)}" fill="none" {st}/>')
    if i == 4:
        return (f'<path d="M{f(X - s * 0.3)} {f(Y + s)} v-{f(s * 0.8)} h{f(s * 0.6)} v{f(s * 0.8)}" fill="#ffffff" {st}/>'
                f'<path d="M{f(X - s)} {f(Y + s * 0.2)} q{f(s)} -{f(s * 1.6)} {f(s * 2)} 0z" fill="{c}" {st}/>'
                f'<circle cx="{f(X - s * 0.3)}" cy="{f(Y - s * 0.3)}" r="{f(s * 0.15)}" fill="#ffffff"/>')
    return (f'<path d="M{f(X - s * 1.2)} {f(Y)} q0 -{f(s * 0.8)} {f(s * 0.8)} -{f(s * 0.6)} q{f(s * 0.4)} -{f(s * 0.6)} {f(s)} 0 '
            f'q{f(s * 0.6)} 0 {f(s * 0.4)} {f(s * 0.6)}z" fill="#c0cbdc" {st}/>'
            f'<path d="M{f(X)} {f(Y)} l-{f(s * 0.3)} {f(s * 0.5)} h{f(s * 0.3)} l-{f(s * 0.2)} {f(s * 0.5)}" fill="none" stroke="{GOLD}" stroke-width="2"/>'
            f'<path d="M{f(X - s * 1.4)} {f(Y + s * 1.4)} l{f(s * 0.4)} -{f(s * 0.6)} m{f(s * 0.4)} {f(s * 0.6)} l{f(s * 0.4)} -{f(s * 0.6)}" fill="none" stroke="#8a6a12" stroke-width="1.2"/>')


def near_any(x, y, d):
    for n in nodes:
        if (x - n["x"]) ** 2 + (y - n["y"]) ** 2 < d * d:
            return True
    for b in BORDERS:
        for p in b:
            if (x - p[0]) ** 2 + (y - p[1]) ** 2 < 18 * 18:
                return True
    for nx, ny, _, _ in NOTES:
        if abs(x - nx) < 90 and abs(y - ny) < 14:
            return True
    return False


def inside(poly, x, y):
    c = False
    for i in range(len(poly)):
        a, b = poly[i], poly[i - 1]
        if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
            c = not c
    return c


deco = []
for i, r in enumerate(REG):
    placed, tries = 0, 0
    while placed < 7 and tries < 600:
        tries += 1
        bx, by, rad = r["blob"][rnd.randrange(len(r["blob"]))]
        x, y = bx + rnd.uniform(-rad, rad) * 0.8, by + rnd.uniform(-rad, rad) * 0.6
        if inside(COAST, x, y) and not inside(LAKE, x, y) and not near_any(x, y, 26) \
                and all((x - a) ** 2 + (y - b) ** 2 > 30 * 30 for a, b in deco):
            w(ink_glyph(i, x, y, rnd.uniform(7, 10)))
            deco.append((x, y))
            placed += 1

# bờ biển: nét mực đôi
w(f'<path d="{smooth(coast_w, True)}" fill="none" stroke="{INK}" stroke-width="2.4"/>')
w(f'<path d="{smooth(wobble(COAST, 3, 12, 8), True)}" fill="none" stroke="{INK}" stroke-opacity="0.35" stroke-width="1"/>')

# ---- đường đi
for a, b, kind in edges:
    A, B = nodes[a], nodes[b]
    x1, y1, x2, y2 = A["x"] + OX, A["y"] + OY, B["x"] + OX, B["y"] + OY
    # hơi cong như nét tay
    mx, my = (x1 + x2) / 2 + (y2 - y1) * 0.08, (y1 + y2) / 2 - (x2 - x1) * 0.08
    d = f"M{f(x1)} {f(y1)} Q{f(mx)} {f(my)} {f(x2)} {f(y2)}"
    if kind == "trail":
        w(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="2" stroke-dasharray="5 4" stroke-linecap="round"/>')
    elif kind == "side":
        w(f'<path d="{d}" fill="none" stroke="{INK}" stroke-opacity="0.6" stroke-width="1.4" stroke-dasharray="1.5 4" stroke-linecap="round"/>')
    else:
        w(f'<path d="{d}" fill="none" stroke="#c9922a" stroke-width="2.2" stroke-dasharray="1 5" stroke-linecap="round"/>')
# thuyền từ làng vào hồ (mở khi đủ 6 Bếp Trưởng)
w(f'<path d="M{f(VILLAGE[0] + OX + 10)} {f(VILLAGE[1] + OY - 18)} C{f(520 + OX)} {f(500 + OY)} {f(560 + OX)} {f(440 + OY)} '
  f'{f(575 + OX)} {f(378 + OY)}" fill="none" stroke="{INK2}" stroke-width="1.6" stroke-dasharray="8 6"/>')


# ---- điểm (ký hiệu mực)
def mark(n):
    x, y, k = n["x"] + OX, n["y"] + OY, n["kind"]
    r = REG[n["reg"]] if n["reg"] >= 0 else None
    c, dk = (r["col"], r["dk"]) if r else ("#ffffff", INK)
    if k == "glade":
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="6.5" fill="{PAPER0}" stroke="{INK}" stroke-width="1.8"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="3.2" fill="{dk}"/>')
    if k == "camp":
        return (f'<path d="M{f(x - 7)} {f(y + 6)} l14 0" stroke="{INK}" stroke-width="1.6"/>'
                f'<path d="M{f(x - 5)} {f(y + 6)} l10 -3 m-10 0 l10 3" stroke="{INK}" stroke-width="1.2"/>'
                f'<path d="M{f(x)} {f(y - 8)} q6 5 3 11 h-6 q-3 -6 3 -11z" fill="#f77622" stroke="{INK}" stroke-width="1.2"/>')
    if k == "cave":
        return (f'<path d="M{f(x - 10)} {f(y + 7)} q0 -16 10 -16 q10 0 10 16z" fill="{INK2}" stroke="{INK}" stroke-width="1.6"/>'
                f'<path d="M{f(x - 4)} {f(y + 7)} q0 -8 4 -8 q4 0 4 8z" fill="#10141f"/>')
    if k == "event":
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="8.5" fill="{GOLD}" stroke="{INK}" stroke-width="1.6"/>'
                f'<text x="{f(x)}" y="{f(y + 4.5)}" text-anchor="middle" font-family="{SERIF}" font-size="13" font-weight="bold" fill="{INK}">?</text>')
    if k == "gate":
        return (f'<path d="M{f(x - 12)} {f(y + 9)} v-12 l6 -6 l6 4 l6 -4 l6 6 v12z" fill="{c}" stroke="{INK}" stroke-width="1.8"/>'
                f'<path d="M{f(x - 4)} {f(y + 9)} v-7 h8 v7" fill="#10141f"/>')
    if k == "chef":
        return (f'<circle cx="{f(x)}" cy="{f(y)}" r="15" fill="{c}" stroke="{INK}" stroke-width="2"/>'
                f'<circle cx="{f(x)}" cy="{f(y)}" r="11.5" fill="none" stroke="{INK}" stroke-width="0.8" stroke-dasharray="2 2"/>'
                f'<path d="M{f(x - 7)} {f(y + 4)} v-5 q0 -6 4 -5 q3 -5 6 0 q4 -1 4 5 v5z" fill="#ffffff" stroke="{INK}" stroke-width="1.2"/>'
                f'<rect x="{f(x - 7)}" y="{f(y + 4)}" width="14" height="3.5" fill="#ffffff" stroke="{INK}" stroke-width="1.2"/>')
    if k == "village":
        s = ""
        for dx, dy, sc in ((-16, 2, 1.0), (0, -8, 1.25), (16, 2, 1.0)):
            hx, hy = x + dx, y + dy
            s += (f'<rect x="{f(hx - 6 * sc)}" y="{f(hy - 1)}" width="{f(12 * sc)}" height="{f(9 * sc)}" fill="#ffffff" stroke="{INK}" stroke-width="1.4"/>'
                  f'<path d="M{f(hx - 8 * sc)} {f(hy - 1)} L{f(hx)} {f(hy - 9 * sc)} L{f(hx + 8 * sc)} {f(hy - 1)}z" fill="{INK2}" stroke="{INK}" stroke-width="1.4"/>')
        return s + f'<path d="M{f(x + 4)} {f(y - 18)} q-4 -6 2 -10 q-2 -4 3 -7" fill="none" stroke="{INK2}" stroke-width="1.2"/>'
    if k == "banquet":
        return (f'<ellipse cx="{f(x)}" cy="{f(y + 10)}" rx="26" ry="11" fill="#d7dee8" stroke="{INK}" stroke-width="1.6"/>'
                f'<path d="M{f(x - 16)} {f(y + 10)} v-14 h5 v-5 h4 v5 h6 v-10 h4 v10 h6 v-5 h4 v5 h5 v14z" fill="#3a4466" stroke="{INK}" stroke-width="1.4"/>'
                f'<path d="M{f(x + 1)} {f(y - 14)} v-9 l8 3 l-8 3" fill="#e43b44" stroke="{INK}" stroke-width="1"/>')
    return ""


for n in nodes:
    w(mark(n))


def label(x, y, txt, size, col=INK, weight="normal", font=SERIF, rot=0, anchor="middle", halo=True):
    tr = f' transform="rotate({rot} {f(x + OX)} {f(y + OY)})"' if rot else ""
    h = f' stroke="{PAPER0}" stroke-width="3.5" paint-order="stroke"' if halo else ""
    return (f'<text x="{f(x + OX)}" y="{f(y + OY)}" text-anchor="{anchor}" font-family="{font}" font-size="{size}" '
            f'font-weight="{weight}" fill="{col}"{h}{tr}>{txt}</text>')


# tên vùng (chữ in mực + tên đất), Bếp Trưởng, gác cổng
NAME_AT = [(230, 600 - 20), (95, 380), (470, 255), (980, 110), (1005, 300), (700, 640)]
NAME_AT = [(405, 452), (300, 112), (470, 66), (900, 120), (930, 330), (690, 410)]
for i, r in enumerate(REG):
    x, y = NAME_AT[i]
    w(label(x, y, r["name"].upper(), 24, r["dk"], "bold"))
    w(label(x, y + 15, r["sub"], 12, INK2))
for n in nodes:
    if n["kind"] == "chef":
        w(label(n["x"], n["y"] - 21, n["label"], 12, INK, "bold"))
    elif n["kind"] == "gate":
        w(label(n["x"], n["y"] + 22, n["label"], 10.5, INK))
w(label(VILLAGE[0] - 46, VILLAGE[1] + 6, "Làng", 15, INK, "bold"))
w(label(BANQUET[0], BANQUET[1] + 36, "Bàn Tiệc Cuối", 12, INK, "bold"))
w(label(583, 405, "Hồ Nhạt", 12, INK2, "normal", SERIF, 0))

# ghi chú bên lề (chữ tay)
for x, y, txt, rot in NOTES:
    w(label(x, y, txt, 11.5, INK2, "normal", NOTE_FONT, rot))

# vết ố tròn (đáy cốc) + vết dầu mỡ
for (x, y, r_) in ((1040, 600, 34), (90, 80, 26)):
    w(f'<circle cx="{f(x + OX)}" cy="{f(y + OY)}" r="{r_}" fill="none" stroke="{INK2}" stroke-opacity="0.14" stroke-width="5"/>')
    w(f'<circle cx="{f(x + OX + 3)}" cy="{f(y + OY - 2)}" r="{r_ - 4}" fill="none" stroke="{INK2}" stroke-opacity="0.08" stroke-width="2"/>')
w(f'<ellipse cx="{f(470 + OX)}" cy="{f(40 + OY)}" rx="22" ry="12" fill="#c9b8a0" fill-opacity="0.12"/>')

# tiêu đề trang trái + la bàn vẽ tay
w(label(40, 44, "Nhật Ký Hành Trình", 26, INK, "bold", SERIF, -2, "start", False))
w(f'<path d="M{OX + 40} {OY + 54} q90 6 190 -4" fill="none" stroke="{INK}" stroke-width="1.4"/>')
cx_, cy_ = OX + 1060, OY + 60
w(f'<g stroke="{INK}" stroke-width="1.4" fill="none"><circle cx="{cx_}" cy="{cy_}" r="22"/>'
  f'<path d="M{cx_} {cy_ - 30} l5 26 l-5 4 l-5 -4z" fill="{INK}"/><path d="M{cx_} {cy_ + 30} l5 -26 l-5 -4 l-5 4z" fill="{PAPER0}"/>'
  f'<path d="M{cx_ - 30} {cy_} h60"/></g>')
w(label(1060, 24, "B", 12, INK, "bold", SERIF, 0, "middle", False))

# chú giải góc phải dưới (như dán thêm mẩu giấy)
lx, ly = 905, 548
w(f'<g transform="rotate(-2 {lx + OX} {ly + OY})"><rect x="{lx + OX}" y="{ly + OY}" width="190" height="100" fill="#fbfcfd" stroke="{INK2}" stroke-width="1"/>'
  f'<rect x="{lx + OX + 70}" y="{ly + OY - 8}" width="50" height="14" fill="#c0cbdc" fill-opacity="0.7"/>')
leg = [("glade", "bãi đánh"), ("camp", "trại lửa"), ("cave", "hang ẩn"), ("event", "sự kiện"), ("gate", "gác cổng"), ("chef", "Bếp Trưởng")]
for k, (kind, txt) in enumerate(leg):
    xx, yy = lx + 18 + (k % 2) * 92, ly + 22 + (k // 2) * 28
    w(mark(dict(kind=kind, x=xx, y=yy, reg=0, label="")))
    w(label(xx + 18, yy + 4, txt, 11.5, INK, "normal", NOTE_FONT, 0, "start", False))
w("</g>")

# gáy sổ ở giữa
w(f'<rect x="{OX + PW - 60}" y="{OY}" width="60" height="{PH}" fill="url(#gutL)"/>')
w(f'<rect x="{OX + PW}" y="{OY}" width="60" height="{PH}" fill="url(#gutR)"/>')
w(f'<line x1="{OX + PW}" y1="{OY}" x2="{OX + PW}" y2="{OY + PH}" stroke="#1c2638" stroke-opacity="0.4" stroke-width="1.5"/>')
w("</svg>")

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("\n".join(o), encoding="utf-8")
print(OUT, len(nodes), "nodes", len(edges), "edges")
