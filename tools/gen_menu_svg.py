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


def plate_cells(R=18):
    """Đĩa sứ hoa văn: viền mực, môi sứ sáng, vành 12 cánh sen (lớp band, tô màu vị) xen chấm vàng,
    vòng mực + chỉ vàng ôm lòng đĩa, lòng đĩa tối có bóng trong phía trên."""
    import math
    base, band = {}, set()
    n = 2 * R
    REP = 10
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - R, y + 0.5 - R
            r = math.hypot(dx, dy)
            if r > R:
                continue
            a = math.atan2(dy, dx) % (2 * math.pi)
            lit = dx + dy < -3          # sáng trên trái
            dark = dx + dy > 7          # tối dưới phải
            if r > R - 1:
                base[(x, y)] = INK
            elif r > R - 2:
                base[(x, y)] = WHITE if lit else (SLATE if dark else MIST)     # môi sứ
            elif r > R - 6.6:
                # vành hoa văn: cánh sen nhọn hướng vào lòng đĩa, 12 lần quanh vành
                u = (a * REP / (2 * math.pi)) % 1.0          # 0..1 trong một cánh
                v = (R - 2 - r) / 4.6                       # 0 mép ngoài -> 1 mép trong
                w = abs(u - 0.5) * 2.0
                # cánh mọc từ mép trong ra ngoài, nhọn đầu; chấm vàng giữa hai cánh ở mép ngoài
                vi = 1.0 - v
                petal = w < 0.85 * (1.0 - vi) ** 1.4 + 0.04 and vi < 0.95
                vein = False
                gap = (u < 0.07 or u > 0.93) and 0.1 < v < 0.45
                c = MIST if not dark else SLATE
                if petal:
                    band.add((x, y))
                    c = INK if vein else WHITE
                elif gap:
                    c = GOLDDOT
                base[(x, y)] = c
            elif r > R - 7.6:
                base[(x, y)] = INK
            elif r > R - 8.4:
                base[(x, y)] = GOLDDOT if not dark else "#f77622"     # chỉ vàng ôm lòng đĩa
            else:
                c = WELL
                if r > R - 9.4 and dy < 0:
                    c = "#181425"                                 # bóng trong phía trên
                base[(x, y)] = c
    # cánh sen: viền thép quanh mỗi cánh cho sắc nét
    for (x, y) in list(band):
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in band and base.get(q) in (MIST, SLATE):
                base[q] = STEEL
    return base, band, n


def shadow_svg(P, R=18):
    import math
    n = 2 * R
    rects = []
    for y in range(n // 2):
        for x in range(n):
            dx, dy = (x + 0.5 - R) / R, (y + 0.5 - n / 4) / (R * 0.32)
            if dx * dx + dy * dy <= 1.0:
                rects.append(f'<rect x="{x * P}" y="{y * P}" width="{P}" height="{P}" fill="{INK}" fill-opacity="0.55"/>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{n * P}" height="{n // 2 * P}" '
            f'viewBox="0 0 {n * P} {n // 2 * P}" shape-rendering="crispEdges">\n' + "\n".join(rects) + "\n</svg>\n")


def plate_svg(P, layer):
    base, band, n = plate_cells()
    if layer == "band":
        cells = {q: WHITE for q in band}
    else:
        cells = base
    rects = [f'<rect x="{x * P}" y="{y * P}" width="{P}" height="{P}" fill="{c}"/>' for (x, y), c in sorted(cells.items())]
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
    for nm, P in (("", 2), ("_l", 3)):
        (OUT / f"plate{nm}.svg").write_text(plate_svg(P, "base"), encoding="utf-8")
        (OUT / f"plate_band{nm}.svg").write_text(plate_svg(P, "band"), encoding="utf-8")
        (OUT / f"plate_shadow{nm}.svg").write_text(shadow_svg(P), encoding="utf-8")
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
