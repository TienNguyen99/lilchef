"""Icon Thực Đơn dạng pixel trắng viền đen (SVG) -> assets/ui/svg/menu/.

Mỗi món một hình (Khai vị lá rau, Canh bát bốc khói, Món chính nắp chuông, Món phụ đĩa hạt,
Tráng miệng bánh kem) + hình lốc xoáy cho nối giữa hai món cùng vị.
Viền đen tự sinh quanh ô trắng. Không vẽ khung chữ nhật (memory: no-textbox-ui).
Chạy lại: python tools/gen_menu_svg.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "ui" / "svg" / "menu"
P = 3  # px SVG / ô pixel
WHITE, INK = "#ffffff", "#181425"

GLYPHS = {
    "course_starter": [
        "......###.",
        "....#####.",
        "...######.",
        "..####.##.",
        "..###.###.",
        ".###.###..",
        ".##.###...",
        "..#####...",
        ".##.......",
        "##........",
    ],
    "course_soup": [
        "..#..#..#..",
        "...#..#..#.",
        "..#..#..#..",
        "...........",
        "###########",
        "###########",
        ".#########.",
        "..#######..",
        "...#####...",
    ],
    "course_main": [
        ".....#.....",
        "....###....",
        "..#######..",
        ".##.######.",
        ".#.#######.",
        "###########",
        "###########",
        "...........",
        "###########",
    ],
    "course_side": [
        "...##..##..",
        "..####.###.",
        "..####.###.",
        "...##..##..",
        ".....##....",
        "....####...",
        "#####..####",
        ".#########.",
        "..#######..",
    ],
    "course_dessert": [
        ".....#....",
        "....###...",
        "...#####..",
        "..#######.",
        ".#########",
        ".#########",
        "..#.#.#.#.",
        "..#######.",
        "...#####..",
    ],
    "whirl": [
        "..######..",
        ".#......#.",
        "#..####..#",
        "#.#....#.#",
        "#.#.##.#.#",
        "#.#..#.#.#",
        "#..##..#..",
        ".#....#...",
        "..####....",
    ],
}


def svg(rows, P=P):
    h, w = len(rows) + 2, max(len(r) for r in rows) + 2
    on = {(x + 1, y + 1) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"}
    rim = set()
    for (x, y) in on:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if q not in on:
                    rim.add(q)
    rects = [f'<rect x="{x * P}" y="{y * P}" width="{P}" height="{P}" fill="{INK}"/>' for x, y in sorted(rim)]
    rects += [f'<rect x="{x * P}" y="{y * P}" width="{P}" height="{P}" fill="{WHITE}"/>' for x, y in sorted(on)]
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * P}" height="{h * P}" '
            f'viewBox="0 0 {w * P} {h * P}" shape-rendering="crispEdges">\n' + "\n".join(rects) + "\n</svg>\n")


# ---- Đĩa sứ pixel cho Thực Đơn: lớp nền (viền mực, vành sứ chấm hoa văn, lòng đĩa) + lớp viền trong trắng
# (tô màu vị bằng modulate). Icon món 16px đặt giữa lòng đĩa ở đúng x2 / x3, không phóng lẻ.
MIST, SLATE, STEEL, WELL, GOLDDOT = "#c0cbdc", "#8b9bb4", "#5a6988", "#262b44", "#feae34"


def plate_cells(R=36):
    """Đĩa trong suốt, hoa văn lan toả, nét 1px (R ô = bán kính px): lòng đĩa tối mờ sau icon,
    vòng mực + chỉ vàng, từ vòng toả ra 10 cánh lớn (nét viền + gân) xen 10 cánh nhỏ, vòng chấm
    giữa chừng, mờ dần ra ngoài; chấm vàng ở ngọn. base {ô: (màu, alpha)}, band {ô: alpha}."""
    import math
    base, band = {}, {}
    n = 2 * R
    REP = 10
    W_IN, RING, GOLD_R = 0.58 * R, 0.62 * R, 0.665 * R
    L = R - 1.5 - GOLD_R
    def inside(u, v, width, length):
        return 0 <= v <= length and abs(u - 0.5) * 2.0 < width * (1.0 - v / length) ** 0.75
    shape = {}
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - R, y + 0.5 - R
            r = math.hypot(dx, dy)
            if r > R:
                continue
            a = math.atan2(dy, dx) % (2 * math.pi)
            if r <= W_IN:
                base[(x, y)] = ("#181425" if (r > W_IN - 2 and dy < 0) else WELL, 0.72)
                continue
            if r <= RING:
                base[(x, y)] = (INK, 1.0)
                continue
            if r <= GOLD_R:
                base[(x, y)] = (GOLDDOT, 1.0)
                continue
            v = r - GOLD_R
            fade = max(0.5, 1.0 - v / L * 0.55)
            u = (a * REP / (2 * math.pi)) % 1.0
            u2 = (u + 0.5) % 1.0
            if inside(u, v, 0.8, L) or inside(u2, v, 0.45, L * 0.55):
                shape[(x, y)] = fade
            elif abs(r - (GOLD_R + L * 0.42)) < 0.5 and int(a * R * 0.5) % 2 == 0:
                base[(x, y)] = (GOLDDOT, 0.55)                       # vòng chấm giữa chừng
    for (x, y), al in shape.items():
        nb = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
        dx, dy = x + 0.5 - R, y + 0.5 - R
        u = (math.atan2(dy, dx) % (2 * math.pi) * REP / (2 * math.pi)) % 1.0
        vein = abs(u - 0.5) * 2 * math.pi * math.hypot(dx, dy) / REP < 0.5 and math.hypot(dx, dy) < R - 4
        if any(q not in shape for q in nb) or vein:
            band[(x, y)] = al
        else:
            base.pop((x, y), None)
            band[(x, y)] = al * 0.18                              # lõi cánh gần trong suốt
    for k in range(REP):
        ang = (k + 0.5) / REP * 2 * math.pi
        for o in ((0, 0), (1, 0), (0, 1), (1, 1)):
            q = (int(R + math.cos(ang) * (R - 2)) + o[0] - 1, int(R + math.sin(ang) * (R - 2)) + o[1] - 1)
            base[q] = (GOLDDOT, 0.95)
            band.pop(q, None)
    return base, band, n


def plate_svg(P, layer, R=36):
    base, band, n = plate_cells(R)
    cells = {q: (WHITE, al) for q, al in band.items()} if layer == "band" else base
    rects = [f'<rect x="{x * P}" y="{y * P}" width="{P}" height="{P}" fill="{c}" fill-opacity="{al:.2f}"/>'
             for (x, y), (c, al) in sorted(cells.items())]
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{n * P}" height="{n * P}" '
            f'viewBox="0 0 {n * P} {n * P}" shape-rendering="crispEdges">\n' + "\n".join(rects) + "\n</svg>\n")


EXTRA = {
    # nút hoa văn vàng nối hai đĩa (thay hạt tròn)
    "knot": [
        ".#..#..#.",
        "#..###..#",
        ".#.###.#.",
        "....#....",
    ],
    "steam": [
        ".#...#...#.",
        "#...#...#..",
        ".#...#...#.",
        "..#...#...#",
        ".#...#...#.",
    ],
    "fork": [
        "#.#.#",
        "#.#.#",
        "#.#.#",
        "#####",
        ".###.",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        ".###.",
    ],
    "spoon": [
        ".###.",
        "#####",
        "#####",
        "#####",
        ".###.",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        ".###.",
    ],
}


def main_plates():
    for nm, P, R in (("", 1, 36), ("_l", 1, 54)):    # nét hoa văn 1px: 72px và 108px
        (OUT / f"plate{nm}.svg").write_text(plate_svg(P, "base", R), encoding="utf-8")
        (OUT / f"plate_band{nm}.svg").write_text(plate_svg(P, "band", R), encoding="utf-8")
    for name, rows in EXTRA.items():
        (OUT / f"{name}.svg").write_text(svg(rows, 2), encoding="utf-8")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, rows in GLYPHS.items():
        (OUT / f"{name}.svg").write_text(svg(rows), encoding="utf-8")
        (OUT / f"{name}_s.svg").write_text(svg(rows, 2), encoding="utf-8")   # bản nhỏ cho thanh HUD
    main_plates()
    print("ok", len(GLYPHS))


if __name__ == "__main__":
    main()
