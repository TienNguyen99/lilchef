"""Hoa văn cảnh báo (telegraph) theo vùng/boss/quái: SVG ô lặp 32x32, nét trắng trên nền trong suốt.
Shader cảnh báo nhân với màu (vàng/đỏ/xanh lá/xanh ngọc/tím, xem data/combat/bestiary.json -> telegraph.colors),
nên một hoa văn dùng được cho mọi màu. Nét 1-2 px, không khử răng cưa (shape-rendering crispEdges) cho khớp pixel art.
    python -I tools/gen_telegraph_svg.py   -> assets/telegraph/<id>.svg
"""
import math, os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "telegraph")
W = "#ffffff"


def svg(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32" shape-rendering="crispEdges">\n'
            + body + "\n</svg>\n")


def rect(x, y, w=1, h=1, o=1.0):
    return '<rect x="%g" y="%g" width="%g" height="%g" fill="%s" fill-opacity="%g"/>' % (x, y, w, h, W, o)


def poly(pts, o=1.0, sw=0, fill=True):
    p = " ".join("%g,%g" % q for q in pts)
    if fill:
        return '<polygon points="%s" fill="%s" fill-opacity="%g"/>' % (p, W, o)
    return '<polyline points="%s" fill="none" stroke="%s" stroke-width="%g" stroke-opacity="%g"/>' % (p, W, sw, o)


def circ(cx, cy, r, sw=0, o=1.0):
    if sw:
        return '<circle cx="%g" cy="%g" r="%g" fill="none" stroke="%s" stroke-width="%g" stroke-opacity="%g"/>' % (cx, cy, r, W, sw, o)
    return '<circle cx="%g" cy="%g" r="%g" fill="%s" fill-opacity="%g"/>' % (cx, cy, r, W, o)


def line(x1, y1, x2, y2, sw=2, o=1.0):
    return '<line x1="%g" y1="%g" x2="%g" y2="%g" stroke="%s" stroke-width="%g" stroke-opacity="%g"/>' % (x1, y1, x2, y2, W, sw, o)


def star4(cx, cy, r, o=1.0):   # tia lửa 4 cánh kiểu pixel
    return rect(cx - 0.5, cy - r, 1, 2 * r, o) + rect(cx - r, cy - 0.5, 2 * r, 1, o) + rect(cx - 1, cy - 1, 2, 2, o)


P = {}
# vạch chéo mặc định (lặp liền mép)
P["hatch"] = line(-8, 40, 40, -8, 3) + line(-24, 40, 24, -8, 3) + line(8, 40, 56, -8, 3)
P["cherry_spark"] = star4(8, 8, 4) + star4(24, 22, 3, 0.8) + rect(22, 6, 2, 2, 0.7) + rect(5, 24, 2, 2, 0.7) + rect(15, 15, 1, 1, 0.6)
P["corn_kernel"] = "".join(rect(2 + 8 * i, 2 + 8 * j, 4, 5, 0.75) for i in range(4) for j in range(2)) + poly([(0, 26), (8, 20), (14, 26), (22, 20), (32, 26)], 1, 2, False)
P["chili_flame"] = "".join(poly([(x, 30), (x + 3, 18), (x + 5, 24), (x + 7, 10), (x + 10, 30)]) for x in (1, 17)) + rect(12, 4, 2, 4, 0.6) + rect(28, 2, 2, 3, 0.6)
P["spore_dots"] = circ(8, 8, 3) + circ(23, 12, 2, o=0.8) + circ(14, 24, 2.5, o=0.9) + circ(27, 27, 1.2, o=0.6) + circ(4, 20, 1.2, o=0.6) + circ(16, 15, 6, 1, 0.4)
P["firework_burst"] = "".join(line(16, 16, 16 + 13 * math.cos(a), 16 + 13 * math.sin(a), 2, 0.9) for a in [k * math.pi / 4 for k in range(8)]) + circ(16, 16, 3) + "".join(rect(16 + 14 * math.cos(a) - 1, 16 + 14 * math.sin(a) - 1, 2, 2) for a in [k * math.pi / 4 + 0.39 for k in range(8)])
P["rocket_chevron"] = poly([(2, 4), (14, 16), (2, 28)], 1, 4, False) + poly([(18, 4), (30, 16), (18, 28)], 0.6, 4, False)
P["coral_bubble"] = circ(9, 9, 5, 2) + circ(24, 20, 3.5, 2, 0.85) + circ(12, 26, 2, 1, 0.7) + rect(7, 6, 2, 2) + rect(23, 18, 1, 1)
P["urchin_spike"] = circ(16, 16, 3) + "".join(line(16 + 4 * math.cos(a), 16 + 4 * math.sin(a), 16 + 14 * math.cos(a), 16 + 14 * math.sin(a), 1.5, 0.9) for a in [k * math.pi / 4 for k in range(8)])
P["tentacle_sucker"] = "".join(circ(x, y, 4, 2) + circ(x, y, 1.5, o=0.8) for x, y in ((8, 8), (24, 24))) + circ(24, 8, 2.5, 1.5, 0.6) + circ(8, 24, 2.5, 1.5, 0.6)
hexs = ""
for cx, cy in ((8, 4), (24, 4), (16, 18), (0, 18), (32, 18), (8, 32), (24, 32)):
    hexs += poly([(cx + 7 * math.cos(math.pi / 3 * k + math.pi / 6), cy + 7 * math.sin(math.pi / 3 * k + math.pi / 6)) for k in range(7)], 0.75, 1.5, False)
P["thunder_hex"] = hexs + poly([(18, 10), (13, 18), (18, 18), (13, 26)], 1, 2, False)
hoof = lambda x, y, o: poly([(x, y), (x + 3, y - 6), (x + 5, y)], o) + poly([(x + 6, y), (x + 8, y - 6), (x + 11, y)], o)
P["hoofprint"] = hoof(3, 12, 1) + hoof(18, 28, 0.85) + rect(20, 6, 8, 1, 0.5) + rect(2, 22, 6, 1, 0.5)
P["lava_crack"] = poly([(0, 8), (8, 11), (12, 6), (20, 14), (26, 10), (32, 8)], 1, 2, False) + poly([(12, 6), (14, 0)], 0.8, 1.5, False) + poly([(20, 14), (18, 24), (24, 32)], 1, 2, False) + poly([(18, 24), (8, 28), (0, 26)], 0.7, 1.5, False)
P["rivet_plate"] = rect(0, 0, 32, 1, 0.7) + rect(0, 16, 32, 1, 0.7) + rect(15, 0, 1, 16, 0.7) + rect(0, 16, 1, 16, 0.7) + "".join(rect(x, y, 2, 2) for x, y in ((3, 3), (11, 3), (19, 3), (27, 3), (4, 19), (12, 19), (20, 19), (28, 19)))
snow = ""
for a in [k * math.pi / 3 for k in range(6)]:
    ex, ey = 16 + 12 * math.cos(a), 16 + 12 * math.sin(a)
    snow += line(16, 16, ex, ey, 2)
    mx, my = 16 + 7 * math.cos(a), 16 + 7 * math.sin(a)
    snow += line(mx, my, mx + 4 * math.cos(a + 0.8), my + 4 * math.sin(a + 0.8), 1.5, 0.8) + line(mx, my, mx + 4 * math.cos(a - 0.8), my + 4 * math.sin(a - 0.8), 1.5, 0.8)
P["frost_crystal"] = snow
sw = [(16 + (2 + t * 1.2) * math.cos(t * 0.9), 16 + (2 + t * 1.2) * math.sin(t * 0.9)) for t in range(12)]
P["cream_swirl"] = poly(sw, 1, 2.5, False) + rect(2, 2, 3, 3, 0.6) + rect(27, 27, 3, 3, 0.6)
P["wind_streak"] = poly([(0, 8), (10, 6), (20, 8), (26, 6)], 1, 2, False) + poly([(6, 20), (16, 18), (26, 20), (32, 18)], 0.8, 2, False) + poly([(26, 6), (28, 3), (25, 2)], 0.8, 1.5, False) + rect(0, 28, 10, 1, 0.5)
P["cloud_scallop"] = "".join('<path d="M%g %g a5 5 0 0 1 10 0" fill="none" stroke="%s" stroke-width="2"/>' % (x, y, W) for x, y in ((1, 10), (11, 10), (21, 10), (-4, 26), (6, 26), (16, 26), (26, 26)))
P["plate_rim"] = circ(16, 16, 11, 2) + circ(16, 16, 7, 1, 0.6) + line(3, 29, 11, 21, 2, 0.8) + rect(2, 18, 1, 5, 0.8) + rect(4, 18, 1, 5, 0.8) + line(21, 11, 29, 3, 2, 0.8)

os.makedirs(OUT, exist_ok=True)
for k, v in P.items():
    open(os.path.join(OUT, k + ".svg"), "w", encoding="utf-8").write(svg(v))
print(len(P), "patterns")
