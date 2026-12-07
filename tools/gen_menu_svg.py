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


def plate_cells(R=12):
    import math
    base, band = {}, set()
    n = 2 * R
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - R, y + 0.5 - R
            r = math.hypot(dx, dy)
            if r > R:
                continue
            if r > R - 1:
                base[(x, y)] = INK
            elif r > R - 3.2:
                # vành sứ: sáng trên trái, tối dưới phải, chấm hoa văn 8 hướng
                a = math.degrees(math.atan2(dy, dx)) % 360
                c = MIST if dx + dy < -2 else (STEEL if dx + dy > 6 else SLATE)
                if r < R - 1.6 and r > R - 2.6 and min(a % 45, 45 - a % 45) < 4:
                    c = WHITE
                base[(x, y)] = c
            elif r > R - 4.2:
                band.add((x, y))
                base[(x, y)] = INK
            else:
                base[(x, y)] = WELL
    return base, band, n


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
