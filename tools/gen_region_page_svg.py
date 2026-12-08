"""Trang chi tiết một vùng trong Nhật Ký Hành Trình (SVG): vùng Nổ - Rừng Anh Đào Pháo.

Bên trái + giữa: bản đồ vùng phóng to (18 điểm có tên, đường mòn, suối, vách đá, rừng anh đào, hố pháo).
Cột phải: ghi chép của đầu bếp (Bếp Trưởng, gác cổng, hang ẩn, nguyên liệu, ô đánh dấu đã đi, bản đồ nhỏ định vị).
Cùng giấy / mực với Sổ Menu và trang tổng quan (tools/gen_journal_map_svg.py).

Chạy:  python tools/gen_region_page_svg.py  ->  docs/world_map/region_no.svg
"""
import math
import random
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "world_map" / "region_no.svg"
PW, PH = 560, 660
EDGE = 26
W, H = PW * 2 + EDGE * 2, PH + EDGE * 2
OX, OY = EDGE, EDGE
INK, INK2, GOLD = "#26324a", "#5d6f88", "#ffd166"
PAPER0, PAPER1 = "#f3f5f8", "#e2e7ee"
COL, DK = "#f08aa8", "#a23a62"
NOTE = "'Segoe Print', 'Segoe UI', sans-serif"
SERIF = "'Times New Roman', serif"
rnd = random.Random(12)


def f(v):
    return f"{v:.1f}"


def P(x, y):
    return x + OX, y + OY


def smooth(pts, closed=False, k=0.5):
    n = len(pts)
    Q = pts + pts[:3] if closed else [pts[0]] + pts + [pts[-1]]
    x0, y0 = P(*(pts[0] if closed else Q[1]))
    d = f"M{f(x0)} {f(y0)}"
    for i in (range(n) if closed else range(1, n)):
        p0 = (pts[-1] if i == 0 else Q[i - 1]) if closed else Q[i - 1]
        p1, p2, p3 = Q[i], Q[i + 1], Q[i + 2]
        c1 = P(p1[0] + (p2[0] - p0[0]) * k / 3, p1[1] + (p2[1] - p0[1]) * k / 3)
        c2 = P(p2[0] - (p3[0] - p1[0]) * k / 3, p2[1] - (p3[1] - p1[1]) * k / 3)
        e = P(*p2)
        d += f" C{f(c1[0])} {f(c1[1])} {f(c2[0])} {f(c2[1])} {f(e[0])} {f(e[1])}"
    return d + (" Z" if closed else "")


def wobble(pts, amp, step=12, seed=1, closed=False):
    r = random.Random(seed)
    out = []
    m = len(pts) if closed else len(pts) - 1
    for i in range(m):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n = max(1, int(math.dist(a, b) / step))
        for j in range(n):
            t = j / n
            out.append((a[0] + (b[0] - a[0]) * t + r.uniform(-amp, amp), a[1] + (b[1] - a[1]) * t + r.uniform(-amp, amp)))
    if not closed:
        out.append(pts[-1])
    return out


def text(x, y, s, size, col=INK, weight="normal", font=SERIF, anchor="middle", rot=0, halo=True, italic=False):
    X, Y = P(x, y)
    tr = f' transform="rotate({rot} {f(X)} {f(Y)})"' if rot else ""
    h = f' stroke="{PAPER0}" stroke-width="3.5" paint-order="stroke"' if halo else ""
    it = ' font-style="italic"' if italic else ""
    return (f'<text x="{f(X)}" y="{f(Y)}" text-anchor="{anchor}" font-family="{font}" font-size="{size}" '
            f'font-weight="{weight}"{it} fill="{col}"{h}{tr}>{s}</text>')


# ------------------------------------------------------------------ địa hình vùng (toạ độ trang 0..1120 x 0..660)
MAP_R = 760   # bản đồ chiếm tới x = 760, cột ghi chép bên phải
COAST = [(78, 48), (60, 140), (44, 240), (36, 330), (58, 400), (104, 440), (88, 500), (124, 562), (205, 606),
         (325, 626), (450, 620), (560, 636), (660, 628), (760, 636)]
RIDGE = [(40, 128), (150, 136), (262, 166), (382, 188), (500, 212), (620, 236), (760, 254)]
RIVER = [(242, 172), (258, 238), (248, 300), (262, 372), (240, 448), (252, 522), (244, 618)]

# 18 điểm: (loại, x, y, tên)
PTS = {
    "A1": ("glade", 640, 470, "Đồi Pháo"), "A2": ("glade", 560, 400, "Bãi Tàn Pháo"), "A3": ("glade", 470, 345, "Rẫy Ngòi Nổ"),
    "B1": ("glade", 640, 585, "Bến Cánh Hoa"), "B2": ("glade", 545, 555, "Bãi Vỏ Hạt"), "B3": ("glade", 455, 505, "Đầm Đom Đóm"),
    "G": ("gate", 365, 430, "Miệng Pháo"),
    "A4": ("glade", 300, 335, "Vườn Tro"), "A5": ("glade", 205, 285, "Dốc Pháo Hoa"), "A6": ("glade", 135, 215, "Mỏm Sao Băng"),
    "B4": ("glade", 300, 505, "Gò Pháo Câm"), "B5": ("glade", 195, 545, "Rừng Ngòi Cháy"), "B6": ("glade", 128, 478, "Vịnh Khói Hồng"),
    "C": ("chef", 88, 335, "Đài Pháo Cuối"),
    "K1": ("camp", 555, 478, "Trại Tia Lửa"), "K2": ("camp", 192, 410, "Trại Gốc Đào"),
    "V": ("cave", 500, 252, "Hang Bầu Pháo"), "E": ("event", 330, 250, "Mỏ Thuốc Súng"),
}
VILLAGE = (722, 600)
TRAILS = [("VIL", "A1"), ("VIL", "B1"), ("A1", "A2"), ("A2", "A3"), ("A3", "G"), ("B1", "B2"), ("B2", "B3"), ("B3", "G"),
          ("G", "A4"), ("A4", "A5"), ("A5", "A6"), ("A6", "C"), ("G", "B4"), ("B4", "B5"), ("B5", "B6"), ("B6", "C")]
SIDES = [("A2", "K1"), ("K1", "B2"), ("A5", "K2"), ("K2", "B5"), ("A3", "V"), ("A4", "E")]
# nhãn đặt lệch để không đè đường (dx, dy, neo)
LAB = {"A1": (14, -10, "start"), "A2": (14, -8, "start"), "A3": (12, -12, "start"), "B1": (0, 24, "middle"),
       "B2": (0, 24, "middle"), "B3": (-12, 22, "end"), "G": (0, 34, "middle"), "A4": (12, -12, "start"),
       "A5": (14, -6, "start"), "A6": (14, -6, "start"), "B4": (0, 24, "middle"), "B5": (0, 24, "middle"),
       "B6": (14, 4, "start"), "C": (0, -26, "middle"), "K1": (14, 4, "start"), "K2": (14, 4, "start"),
       "V": (0, -18, "middle"), "E": (0, -18, "middle")}
NOTES = [(612, 506, "pháo nổ thành chữ trên trời?!", -4), (340, 222, "thợ mỏ già, kể chuyện đêm cuối", 0),
         (150, 640, "khói hồng ăn được, hơi cay", -3), (420, 160, "→ đèo sang vùng CAY", -6)]

# ------------------------------------------------------------------ SVG
o = []
w = o.append
w(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
w("<defs>")
w(f'<linearGradient id="pp" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{PAPER0}"/><stop offset="1" stop-color="{PAPER1}"/></linearGradient>')
for nm, x1 in (("gutL", 1), ("gutR", 0)):
    w(f'<linearGradient id="{nm}" x1="{x1}" y1="0" x2="{1 - x1}" y2="0"><stop offset="0" stop-color="#1c2638" stop-opacity="0.32"/>'
      f'<stop offset="0.4" stop-color="#1c2638" stop-opacity="0.06"/><stop offset="1" stop-color="#1c2638" stop-opacity="0"/></linearGradient>')
w('<linearGradient id="lea" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="#26324a"/><stop offset="0.5" stop-color="#1a2236"/>'
  '<stop offset="1" stop-color="#10141f"/></linearGradient>')
w(f'<pattern id="sea" width="14" height="10" patternUnits="userSpaceOnUse"><path d="M0 7 q3.5 -3.5 7 0 t7 0" fill="none" '
  f'stroke="{INK2}" stroke-opacity="0.38" stroke-width="0.9"/></pattern>')
w(f'<pattern id="pencil" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(-30)">'
  f'<line x1="0" y1="0" x2="0" y2="6" stroke="{INK2}" stroke-opacity="0.18" stroke-width="1"/></pattern>')
land = [(0, 0), (78, 0)] + COAST + [(MAP_R, 0)]
coast_w = wobble(COAST, 1.8, 10, 3)
w(f'<clipPath id="mapclip"><rect x="{OX + 20}" y="{OY + 20}" width="{MAP_R - 20}" height="{PH - 40}"/></clipPath>')
w(f'<clipPath id="land"><path d="{smooth([(MAP_R, 0), (78, 0)] + coast_w + [(MAP_R, 660)], True, 0.0)}"/></clipPath>')
w("</defs>")

# bìa + giấy
w(f'<rect width="{W}" height="{H}" rx="14" fill="url(#lea)"/>')
w(f'<rect x="5" y="5" width="{W - 10}" height="{H - 10}" rx="10" fill="none" stroke="#9fb3cc" stroke-width="2"/>')
for i in range(4):
    g = EDGE - 6 + i * 1.6
    w(f'<rect x="{f(g)}" y="{f(g)}" width="{f(W - 2 * g)}" height="{f(H - 2 * g)}" rx="2" fill="{"#e6ebf1" if i % 2 == 0 else "#b9c4d2"}"/>')
w(f'<rect x="{OX}" y="{OY}" width="{PW * 2}" height="{PH}" fill="url(#pp)"/>')
for _ in range(260):
    w(f'<circle cx="{f(OX + rnd.random() * PW * 2)}" cy="{f(OY + rnd.random() * PH)}" r="{f(rnd.uniform(0.4, 1.5))}" '
      f'fill="{INK2}" fill-opacity="{rnd.uniform(0.04, 0.1):.2f}"/>')
# kẻ dòng mờ ở cột ghi chép
for y in range(120, PH - 30, 26):
    w(f'<line x1="{OX + 800}" y1="{OY + y}" x2="{OX + 1090}" y2="{OY + y}" stroke="#9fb3cc" stroke-opacity="0.25"/>')

# ---- bản đồ
w('<g clip-path="url(#mapclip)">')
w(f'<rect x="{OX}" y="{OY}" width="{MAP_R}" height="{PH}" fill="url(#sea)"/>')
w(f'<path d="{smooth(wobble(COAST, 2, 10, 4))}" fill="none" stroke="#8fc6e8" stroke-opacity="0.5" stroke-width="24"/>')
w('<g clip-path="url(#land)">')
w(f'<rect x="{OX}" y="{OY}" width="{MAP_R}" height="{PH}" fill="{PAPER0}"/>')
# màu nước vùng Nổ (dưới vách), vùng Cay phía trên để bút chì (chưa đi)
for (x, y, r_) in ((420, 450, 230), (220, 420, 170), (600, 520, 150), (150, 280, 110)):
    pts = [(x + math.cos(a) * r_ * rnd.uniform(0.8, 1.08), y + math.sin(a) * r_ * 0.75 * rnd.uniform(0.8, 1.08))
           for a in [k / 14 * math.tau for k in range(14)]]
    w(f'<path d="{smooth(pts, True)}" fill="{COL}" fill-opacity="0.26"/>')
ridge_top = [(40, 0), (760, 0)] + list(reversed(RIDGE))
w(f'<path d="{smooth([(760, 0), (40, 0)] + RIDGE, True, 0.0)}" fill="url(#pencil)"/>')
w("</g>")
# vách đá: răng cưa núi dọc RIDGE + gạch bóng
rw = wobble(RIDGE, 1.5, 9, 7)
w(f'<path d="{smooth(rw)}" fill="none" stroke="{INK}" stroke-width="2.2"/>')
for i in range(0, len(rw) - 1, 2):
    x, y = rw[i]
    h_ = rnd.uniform(14, 24)
    X, Y = P(x, y)
    w(f'<path d="M{f(X - 9)} {f(Y)} L{f(X)} {f(Y - h_)} L{f(X + 9)} {f(Y)}" fill="#e9eef5" stroke="{INK}" stroke-width="1.3"/>')
    for k in range(3):
        w(f'<line x1="{f(X + 1 + k * 2.5)}" y1="{f(Y - h_ + 5 + k * 4)}" x2="{f(X + 5 + k * 2.5)}" y2="{f(Y - 1)}" stroke="{INK}" stroke-width="0.8"/>')
w(text(250, 92, "CAY", 22, "#c06a5a", "bold", SERIF, "middle", 0, False))
w(text(250, 108, "(chưa đi: vẽ chì)", 11, INK2, "normal", NOTE, "middle", 0, False))
# suối Ngòi
w(f'<path d="{smooth(wobble(RIVER, 1.2, 9, 5))}" fill="none" stroke="#5aa9d6" stroke-width="6" stroke-linecap="round"/>')
w(f'<path d="{smooth(wobble(RIVER, 1.2, 9, 5))}" fill="none" stroke="{INK}" stroke-width="1" stroke-opacity="0.5" stroke-dasharray="1 0"/>')
w(text(268, 400, "Suối Ngòi", 11, "#2f6f9a", "normal", SERIF, "start", 78, True, True))
# bờ biển
w(f'<path d="{smooth(coast_w)}" fill="none" stroke="{INK}" stroke-width="2.4"/>')
w(f'<path d="{smooth(wobble(COAST, 3, 10, 9))}" fill="none" stroke="{INK}" stroke-opacity="0.3" stroke-width="1"/>')


# ---- rừng anh đào, hố pháo (tránh điểm, chữ, suối)
def far(x, y, d):
    for k, v in PTS.items():
        if (x - v[1]) ** 2 + (y - v[2]) ** 2 < d * d:
            return False
        dx, dy, an = LAB[k]
        lx = v[1] + dx + (40 if an == "start" else (-40 if an == "end" else 0))
        if abs(x - lx) < 48 and abs(y - (v[2] + dy - 4)) < 12:
            return False
    for rx, ry in RIVER:
        if (x - rx) ** 2 + (y - ry) ** 2 < 22 * 22:
            return False
    if (x - VILLAGE[0]) ** 2 + (y - VILLAGE[1]) ** 2 < 40 * 40:
        return False
    for nx, ny, _, _ in NOTES:
        if abs(x - nx) < 100 and abs(y - ny) < 14:
            return False
    return True


def inside_land(x, y):
    # dưới vách và trong bờ
    ry = min(RIDGE, key=lambda p: abs(p[0] - x))[1]
    if y < ry + 14:
        return False
    cy_ = [p for p in COAST]
    for i in range(len(cy_) - 1):
        a, b = cy_[i], cy_[i + 1]
        if min(a[1], b[1]) <= y <= max(a[1], b[1]) and a[1] != b[1]:
            cx_ = a[0] + (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1])
            if x < cx_ + 12:
                return False
    if y > 600 and x < 760:
        sy = min(COAST, key=lambda p: abs(p[0] - x))[1]
        if y > sy - 12:
            return False
    return True


trees = []
tries = 0
while len(trees) < 46 and tries < 4000:
    tries += 1
    x, y = rnd.uniform(60, 750), rnd.uniform(150, 625)
    if inside_land(x, y) and far(x, y, 22) and all((x - a) ** 2 + (y - b) ** 2 > 20 * 20 for a, b in trees):
        trees.append((x, y))
trees.sort(key=lambda p: p[1])
for x, y in trees:
    X, Y = P(x, y)
    s = rnd.uniform(6, 9)
    w(f'<path d="M{f(X)} {f(Y + s)} V{f(Y)}" stroke="{INK}" stroke-width="1.3"/>'
      f'<path d="M{f(X - s)} {f(Y)} q0 -{f(s)} {f(s)} -{f(s)} q{f(s)} 0 {f(s)} {f(s)} q-{f(s)} {f(s * 0.5)} -{f(s * 2)} 0z" '
      f'fill="{COL}" fill-opacity="0.8" stroke="{INK}" stroke-width="1.2"/>')
# hố pháo quanh Bãi Tàn Pháo / Gò Pháo Câm
for (x, y) in ((600, 385), (585, 425), (520, 380), (330, 545), (270, 470)):
    if not far(x, y, 16):
        continue
    X, Y = P(x, y)
    w(f'<ellipse cx="{f(X)}" cy="{f(Y)}" rx="8" ry="5" fill="#c9b8c0" stroke="{INK}" stroke-width="1.2"/>')
    for k in range(6):
        a = k / 6 * math.tau
        w(f'<line x1="{f(X + math.cos(a) * 10)}" y1="{f(Y + math.sin(a) * 7)}" x2="{f(X + math.cos(a) * 14)}" '
          f'y2="{f(Y + math.sin(a) * 10)}" stroke="#f77622" stroke-width="1.2"/>')


# ---- đường đi
def node_xy(k):
    return VILLAGE if k == "VIL" else (PTS[k][1], PTS[k][2])


def curve(a, b, bend=0.1):
    (x1, y1), (x2, y2) = P(*a), P(*b)
    mx, my = (x1 + x2) / 2 + (y2 - y1) * bend, (y1 + y2) / 2 - (x2 - x1) * bend
    return f"M{f(x1)} {f(y1)} Q{f(mx)} {f(my)} {f(x2)} {f(y2)}"


for a, b in TRAILS:
    w(f'<path d="{curve(node_xy(a), node_xy(b))}" fill="none" stroke="{INK}" stroke-width="2.2" stroke-dasharray="6 4" stroke-linecap="round"/>')
for a, b in SIDES:
    w(f'<path d="{curve(node_xy(a), node_xy(b), -0.06)}" fill="none" stroke="{INK}" stroke-opacity="0.6" stroke-width="1.5" stroke-dasharray="1.5 4" stroke-linecap="round"/>')
# cầu gỗ qua suối (vẽ 2 nét song song)
for (x, y, ang) in ((252, 312, 28), (247, 523, -12), (250, 400, 0)):
    X, Y = P(x, y)
    w(f'<g transform="rotate({ang} {f(X)} {f(Y)})"><line x1="{f(X - 9)}" y1="{f(Y - 4)}" x2="{f(X + 9)}" y2="{f(Y - 4)}" stroke="{INK}" stroke-width="1.6"/>'
      f'<line x1="{f(X - 9)}" y1="{f(Y + 4)}" x2="{f(X + 9)}" y2="{f(Y + 4)}" stroke="{INK}" stroke-width="1.6"/></g>')
# lối sang vùng kề (Đường Ghép)
for (x1, y1, x2, y2, s, sx, sy) in ((205, 285, 185, 150, "", 0, 0), (470, 345, 455, 205, "", 0, 0), (722, 600, 760, 560, "→ SÉT", 720, 548)):
    w(f'<path d="{curve((x1, y1), (x2, y2), 0.05)}" fill="none" stroke="#c9922a" stroke-width="2.4" stroke-dasharray="1 5" stroke-linecap="round"/>')
    if s:
        w(text(sx, sy, s, 13, "#8a6a12", "bold", SERIF, "end", 0))
w("</g>")


# ---- ký hiệu điểm
def mark(kind, x, y):
    X, Y = P(x, y)
    if kind == "glade":
        return (f'<circle cx="{f(X)}" cy="{f(Y)}" r="8" fill="{PAPER0}" stroke="{INK}" stroke-width="2"/>'
                f'<circle cx="{f(X)}" cy="{f(Y)}" r="4" fill="{DK}"/>')
    if kind == "camp":
        return (f'<path d="M{f(X - 8)} {f(Y + 7)} l16 0" stroke="{INK}" stroke-width="1.8"/>'
                f'<path d="M{f(X - 6)} {f(Y + 7)} l12 -4 m-12 0 l12 4" stroke="{INK}" stroke-width="1.3"/>'
                f'<path d="M{f(X)} {f(Y - 10)} q7 6 4 13 h-8 q-3 -7 4 -13z" fill="#f77622" stroke="{INK}" stroke-width="1.3"/>')
    if kind == "cave":
        return (f'<path d="M{f(X - 12)} {f(Y + 8)} q0 -19 12 -19 q12 0 12 19z" fill="{INK2}" stroke="{INK}" stroke-width="1.8"/>'
                f'<path d="M{f(X - 5)} {f(Y + 8)} q0 -10 5 -10 q5 0 5 10z" fill="#10141f"/>')
    if kind == "event":
        return (f'<circle cx="{f(X)}" cy="{f(Y)}" r="10" fill="{GOLD}" stroke="{INK}" stroke-width="1.8"/>'
                f'<text x="{f(X)}" y="{f(Y + 5)}" text-anchor="middle" font-family="{SERIF}" font-size="15" font-weight="bold" fill="{INK}">?</text>')
    if kind == "gate":
        return (f'<path d="M{f(X - 15)} {f(Y + 11)} v-14 l7 -7 l8 5 l8 -5 l7 7 v14z" fill="{COL}" stroke="{INK}" stroke-width="2"/>'
                f'<path d="M{f(X - 5)} {f(Y + 11)} v-8 h10 v8" fill="#10141f"/>')
    if kind == "chef":
        return (f'<circle cx="{f(X)}" cy="{f(Y)}" r="18" fill="{COL}" stroke="{INK}" stroke-width="2.2"/>'
                f'<circle cx="{f(X)}" cy="{f(Y)}" r="14" fill="none" stroke="{INK}" stroke-width="0.8" stroke-dasharray="2 2"/>'
                f'<path d="M{f(X - 8)} {f(Y + 5)} v-6 q0 -7 5 -6 q3 -6 6 0 q5 -1 5 6 v6z" fill="#ffffff" stroke="{INK}" stroke-width="1.3"/>'
                f'<rect x="{f(X - 8)}" y="{f(Y + 5)}" width="16" height="4" fill="#ffffff" stroke="{INK}" stroke-width="1.3"/>')
    return ""


w('<g clip-path="url(#mapclip)">')
for k, (kind, x, y, nm) in PTS.items():
    w(mark(kind, x, y))
# làng (góc dưới phải)
X, Y = P(*VILLAGE)
for dx, dy, sc in ((-16, 2, 1.0), (0, -8, 1.25), (16, 2, 1.0)):
    hx, hy = X + dx, Y + dy
    w(f'<rect x="{f(hx - 6 * sc)}" y="{f(hy - 1)}" width="{f(12 * sc)}" height="{f(9 * sc)}" fill="#ffffff" stroke="{INK}" stroke-width="1.4"/>'
      f'<path d="M{f(hx - 8 * sc)} {f(hy - 1)} L{f(hx)} {f(hy - 9 * sc)} L{f(hx + 8 * sc)} {f(hy - 1)}z" fill="{INK2}" stroke="{INK}" stroke-width="1.4"/>')
w(text(VILLAGE[0] - 30, VILLAGE[1] + 26, "Làng", 14, INK, "bold"))
# nhãn điểm
for k, (kind, x, y, nm) in PTS.items():
    dx, dy, an = LAB[k]
    bold = "bold" if kind in ("chef", "gate") else "normal"
    w(text(x + dx, y + dy, nm, 13 if kind in ("chef", "gate") else 12, INK, bold, SERIF, an))
w(text(PTS["G"][1], PTS["G"][2] + 48, "Molten Blast Cherry", 10.5, DK, "normal", SERIF, "middle", 0, True, True))
w(text(PTS["C"][1], PTS["C"][2] + 34, "Bếp Trưởng Pháo", 10.5, DK, "normal", SERIF, "middle", 0, True, True))
w(text(PTS["V"][1], PTS["V"][2] + 24, "Rocket Gourd", 10, DK, "normal", SERIF, "middle", 0, True, True))
for x, y, s, rot in NOTES:
    w(text(x, y, s, 11.5, INK2, "normal", NOTE, "middle", rot))
w("</g>")
# khung mực quanh bản đồ + tên vùng
w(f'<rect x="{OX + 20}" y="{OY + 20}" width="{MAP_R - 20}" height="{PH - 40}" fill="none" stroke="{INK}" stroke-width="2"/>')
w(f'<rect x="{OX + 25}" y="{OY + 25}" width="{MAP_R - 30}" height="{PH - 50}" fill="none" stroke="{INK}" stroke-width="0.8"/>')
w(f'<rect x="{OX + 470}" y="{OY + 40}" width="270" height="56" fill="{PAPER0}" stroke="{INK}" stroke-width="1.5"/>')
w(text(605, 68, "RỪNG ANH ĐÀO PHÁO", 20, DK, "bold", SERIF, "middle", 0, False))
w(text(605, 86, "vùng Nổ · 18 điểm", 12, INK2, "normal", SERIF, "middle", 0, False, True))
# la bàn nhỏ
cx_, cy_ = OX + 715, OY + 140
w(f'<g stroke="{INK}" stroke-width="1.3" fill="none"><circle cx="{cx_}" cy="{cy_}" r="16"/>'
  f'<path d="M{cx_} {cy_ - 22} l4 19 l-4 3 l-4 -3z" fill="{INK}"/><path d="M{cx_} {cy_ + 22} l4 -19 l-4 -3 l-4 3z" fill="{PAPER0}"/></g>')
w(text(715, 112, "B", 11, INK, "bold", SERIF, "middle", 0, False))

# ------------------------------------------------------------------ cột ghi chép (trang phải)
x0 = 800
w(text(x0, 70, "Ghi chép", 24, INK, "bold", SERIF, "start", -2, False))
w(f'<path d="M{OX + x0} {OY + 80} q70 5 140 -3" fill="none" stroke="{INK}" stroke-width="1.3"/>')


def card(y, title, lines, glyph):
    s = [f'<rect x="{OX + x0}" y="{OY + y}" width="290" height="{30 + 18 * len(lines)}" fill="#fbfcfd" stroke="{INK2}" stroke-width="1"/>']
    s.append(glyph(OX + x0 + 24, OY + y + 26))
    s.append(text(x0 + 46, y + 22, title, 14, INK, "bold", SERIF, "start", 0, False))
    for i, ln in enumerate(lines):
        s.append(text(x0 + 46, y + 42 + i * 18, ln, 12, INK2, "normal", NOTE if i == len(lines) - 1 else SERIF, "start", 0, False))
    return "".join(s)


def g_chef(X, Y):
    return (f'<circle cx="{X}" cy="{Y}" r="14" fill="{COL}" stroke="{INK}" stroke-width="1.6"/>'
            f'<path d="M{X - 7} {Y + 4} v-5 q0 -6 4 -5 q3 -5 6 0 q4 -1 4 5 v5z" fill="#fff" stroke="{INK}" stroke-width="1.1"/>'
            f'<rect x="{X - 7}" y="{Y + 4}" width="14" height="3" fill="#fff" stroke="{INK}" stroke-width="1.1"/>')


def g_gate(X, Y):
    return (f'<circle cx="{X}" cy="{Y + 2}" r="11" fill="#e43b44" stroke="{INK}" stroke-width="1.6"/>'
            f'<path d="M{X} {Y - 9} q4 -6 9 -5" fill="none" stroke="{INK}" stroke-width="1.5"/>'
            f'<circle cx="{X + 10}" cy="{Y - 14}" r="2.5" fill="#f77622"/>')


def g_cave(X, Y):
    return (f'<path d="M{X - 9} {Y + 10} q-3 -14 9 -20 q12 6 9 20z" fill="#8bb46a" stroke="{INK}" stroke-width="1.5"/>'
            f'<path d="M{X} {Y - 10} v-6 l5 3" fill="none" stroke="{INK}" stroke-width="1.3"/>')


def g_ing(X, Y):
    return (f'<circle cx="{X - 4}" cy="{Y + 3}" r="7" fill="#e43b44" stroke="{INK}" stroke-width="1.3"/>'
            f'<circle cx="{X + 6}" cy="{Y + 5}" r="6" fill="#e43b44" stroke="{INK}" stroke-width="1.3"/>'
            f'<path d="M{X - 4} {Y - 4} q4 -10 10 -10 q-2 6 0 15" fill="none" stroke="{INK}" stroke-width="1.2"/>')


w(card(100, "Bếp Trưởng Pháo", ["Đài Pháo Cuối, mỏm tây", "Bom hẹn giờ, mưa pháo", "\"Một lần cuối, cho đẹp...\""], g_chef))
w(card(200, "Gác cổng: Molten Blast Cherry", ["Miệng Pháo, giữa vùng", "Dập ngòi · giữ 2 bếp", "nóng! mang găng"], g_gate))
w(card(300, "Hang Bầu Pháo", ["mini boss Rocket Gourd", "chuyền ngòi cho nhau"], g_cave))
w(card(382, "Nguyên liệu", ["Blast Cherry · khắp rừng", "Blast Coal · gần hố pháo", "hiếm: rơi từ elite"], g_ing))
# ô đánh dấu đã đi
w(text(x0, 498, "Đã đi", 14, INK, "bold", SERIF, "start", 0, False))
for i in range(18):
    bx, by = OX + x0 + 54 + (i % 9) * 26, OY + 486 + (i // 9) * 24
    w(f'<rect x="{bx}" y="{by}" width="14" height="14" fill="#fff" stroke="{INK}" stroke-width="1.2"/>')
w(text(x0, 546, "0 / 18", 12, INK2, "normal", NOTE, "start", 0, False))
# bản đồ nhỏ định vị (đảo, vùng Nổ tô màu)
ISL = [(470, 615), (360, 622), (250, 600), (150, 552), (88, 475), (62, 385), (74, 296), (102, 210), (160, 132),
       (250, 82), (350, 66), (440, 92), (520, 66), (620, 54), (720, 66), (820, 60), (915, 88), (990, 145),
       (1035, 222), (1045, 308), (1022, 396), (1040, 470), (1000, 548), (920, 598), (810, 620), (700, 608),
       (610, 630), (535, 612)]
sc, mx, my = 0.11, OX + 975, OY + 560
pts = " ".join(f"{f(mx + x * sc)},{f(my + y * sc)}" for x, y in ISL)
w(f'<polygon points="{pts}" fill="#fbfcfd" stroke="{INK}" stroke-width="1.2"/>')
w(f'<circle cx="{f(mx + 270 * sc)}" cy="{f(my + 480 * sc)}" r="{f(150 * sc)}" fill="{COL}" fill-opacity="0.8" stroke="{INK}" stroke-width="1"/>')
w(f'<ellipse cx="{f(mx + 583 * sc)}" cy="{f(my + 318 * sc)}" rx="{f(70 * sc)}" ry="{f(58 * sc)}" fill="#cfe3f1" stroke="{INK}" stroke-width="0.8"/>')
w(text(1035, 552, "bạn ở đây", 11, INK2, "normal", NOTE, "middle", -3, False))
# băng keo + vết ố
w(f'<rect x="{OX + 1000}" y="{OY + 548}" width="44" height="12" fill="#c0cbdc" fill-opacity="0.6" transform="rotate(8 {OX + 1022} {OY + 554})"/>')
w(f'<circle cx="{OX + 1060}" cy="{OY + 70}" r="28" fill="none" stroke="{INK2}" stroke-opacity="0.13" stroke-width="5"/>')

# gáy
w(f'<rect x="{OX + PW - 60}" y="{OY}" width="60" height="{PH}" fill="url(#gutL)"/>')
w(f'<rect x="{OX + PW}" y="{OY}" width="60" height="{PH}" fill="url(#gutR)"/>')
w(f'<line x1="{OX + PW}" y1="{OY}" x2="{OX + PW}" y2="{OY + PH}" stroke="#1c2638" stroke-opacity="0.4" stroke-width="1.5"/>')
w("</svg>")

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("\n".join(o), encoding="utf-8")
print(OUT, len(PTS), "points")
