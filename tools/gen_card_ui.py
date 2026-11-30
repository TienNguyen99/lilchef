"""Khung UI kiểu "Thẻ công thức" (pixel art, không ô vuông, không gam gỗ).
Chạy SAU tools/gen_ui.py và tools/gen_hud_svg.py: ghi đè panel, panel_ornate, button*, title_plaque (PNG x3)
và hud_panel.svg, hud_slot.svg (SVG, mỗi pixel = 4px).
Bảng màu 3 màu: nền xanh đêm, viền xám xanh, nhấn vàng bơ.
  khung: góc vát bậc thang · ô: đĩa tròn có vành · nút: vé khuyết 4 góc · tiêu đề: tab thẻ kẹp
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
PX_OUT = os.path.join(ROOT, "assets", "ui", "px")
SVG_OUT = os.path.join(ROOT, "assets", "ui", "svg")

BG = (16, 20, 31, 235)
BG2 = (24, 30, 46, 240)
LINE = (159, 179, 204, 255)
DIM = (93, 111, 136, 255)
ACC = (255, 209, 102, 255)
WHITE = (236, 242, 250, 255)


def chamfer(w, h, c):
    return lambda x, y: 0 <= x < w and 0 <= y < h and min(x, w - 1 - x) + min(y, h - 1 - y) >= c


def round_rect(w, h, r):
    def f(x, y):
        if not (0 <= x < w and 0 <= y < h):
            return False
        cx = min(max(x, r), w - 1 - r)
        cy = min(max(y, r), h - 1 - r)
        return (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.8
    return f


def concave(w, h, r):
    # vé: khuyết 1/4 hình tròn ở 4 góc
    def f(x, y):
        if not (0 <= x < w and 0 <= y < h):
            return False
        for cx, cy in ((-0.5, -0.5), (w - 0.5, -0.5), (-0.5, h - 0.5), (w - 0.5, h - 0.5)):
            if (x - cx) ** 2 + (y - cy) ** 2 < r * r:
                return False
        return True
    return f


def paint(w, h, inside, fill, line, extra=None):
    """Lưới pixel: viền = điểm trong hình có láng giềng ngoài hình"""
    g = {}
    for y in range(h):
        for x in range(w):
            if not inside(x, y):
                continue
            edge = any(not inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            g[(x, y)] = line if edge else fill
    if extra:
        extra(g)
    return g


def save_png(g, w, h, name, scale=3):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y), c in g.items():
        im.putpixel((x, y), c)
    im.resize((w * scale, h * scale), Image.NEAREST).save(os.path.join(PX_OUT, name + ".png"))


def save_svg(g, w, h, name, p=4):
    rows = []
    for (x, y), c in sorted(g.items(), key=lambda k: (k[0][1], k[0][0])):
        op = "" if c[3] == 255 else f" fill-opacity='{c[3] / 255:.2f}'"
        rows.append(f"<rect x='{x * p}' y='{y * p}' width='{p}' height='{p}' fill='#{c[0]:02x}{c[1]:02x}{c[2]:02x}'{op}/>")
    svg = (f"<svg xmlns='http://www.w3.org/2000/svg' width='{w * p}' height='{h * p}' viewBox='0 0 {w * p} {h * p}' "
           f"shape-rendering='crispEdges'>\n" + "\n".join(rows) + "\n</svg>\n")
    open(os.path.join(SVG_OUT, name + ".svg"), "w", encoding="utf-8").write(svg)


def inner_line(g, inside_inner, col):
    for k in list(g):
        x, y = k
        if inside_inner(x, y) and any(not inside_inner(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            g[k] = col


# --- bảng nhỏ (theme Panel, margin 5): góc vát 3
w = h = 16
save_png(paint(w, h, chamfer(w, h, 3), BG, LINE), w, h, "panel")


# --- bảng lớn (margin 12): góc vát bậc 5, đường viền trong mảnh, chấm vàng ở 4 góc
def ornate_extra(g):
    inner_line(g, lambda x, y: chamfer(36, 36, 4)(x - 2, y - 2), DIM)
    for x, y in ((5, 5), (34, 5), (5, 34), (34, 34)):
        g[(x, y)] = ACC
w = h = 40
save_png(paint(w, h, chamfer(w, h, 5), BG, LINE, ornate_extra), w, h, "panel_ornate")


# --- nút (margin 4): vé khuyết góc; hover sáng viền vàng; pressed tối hơn
w = h = 12
save_png(paint(w, h, concave(w, h, 2.6), BG2, LINE), w, h, "button")
save_png(paint(w, h, concave(w, h, 2.6), (40, 48, 68, 245), ACC), w, h, "button_hover")
save_png(paint(w, h, concave(w, h, 2.6), (10, 13, 20, 245), ACC), w, h, "button_pressed")


# --- tiêu đề (48x16, lề trái/phải 10, trên/dưới 5): tab thẻ kẹp, vát 2 góc trên, đáy phẳng
def tab(x, y):
    return 0 <= x < 48 and 0 <= y < 16 and (y >= 4 or min(x, 47 - x) >= 4 - y)
def tab_extra(g):
    for x in range(3, 45):
        g[(x, 15)] = ACC
save_png(paint(48, 16, tab, BG2, LINE, tab_extra), 48, 16, "title_plaque")


# --- khung HUD lớn (SVG 144px, lề 46px): góc vát bậc 4, viền trong mờ, chấm vàng góc
def hud_extra(g):
    inner_line(g, lambda x, y: chamfer(32, 32, 3)(x - 2, y - 2), DIM)
    for x, y in ((4, 4), (31, 4), (4, 31), (31, 31)):
        g[(x, y)] = ACC
w = h = 36
save_svg(paint(w, h, chamfer(w, h, 4), (17, 24, 38, 209), LINE, hud_extra), w, h, "hud_panel")


# --- ô (SVG 48px, lề 10px): đĩa tròn có vành; viền trắng để tint ăn màu
def plate_extra(g):
    inner_line(g, lambda x, y: round_rect(8, 8, 2)(x - 2, y - 2), (180, 192, 208, 150))
w = h = 12
save_svg(paint(w, h, round_rect(w, h, 3), (17, 24, 38, 209), WHITE, plate_extra), w, h, "hud_slot")
print("card ui ok")


# --- bảng tên (SVG 144x92, lề 44px): cùng kiểu khung HUD, thấp hơn
def plaque_extra(g):
    inner_line(g, lambda x, y: chamfer(32, 19, 3)(x - 2, y - 2), DIM)
    for x, y in ((4, 4), (31, 4), (4, 18), (31, 18)):
        g[(x, y)] = ACC
save_svg(paint(36, 23, chamfer(36, 23, 4), (17, 24, 38, 209), LINE, plaque_extra), 36, 23, "hud_plaque")
print("plaque ok")
