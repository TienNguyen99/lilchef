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


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, rows in GLYPHS.items():
        (OUT / f"{name}.svg").write_text(svg(rows), encoding="utf-8")
        (OUT / f"{name}_s.svg").write_text(svg(rows, 2), encoding="utf-8")   # bản nhỏ cho thanh HUD
    print("ok", len(GLYPHS))


if __name__ == "__main__":
    main()
