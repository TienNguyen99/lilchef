"""Sinh khung HUD dạng SVG (hoa văn bếp) vào assets/ui/svg/.

Khung 9-slice: góc có hoa văn (cành lá thơm + hạt tiêu + móc đồng), cạnh trơn để kéo/lặp.
Chạy: python tools/gen_hud_svg.py   rồi Godot --headless --import.
"""
import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "svg")

WOOD_A = "#3b2719"
WOOD_B = "#24160f"
INK = "#140b07"
COPPER = "#c98a4b"
COPPER_HI = "#f0c27e"
STITCH = "#f3dfb5"
LEAF = "#86b45e"
LEAF_DK = "#4f7a37"
PEPPER = "#d9553a"


def defs(uid: str) -> str:
    return f"""<defs>
<linearGradient id="wood{uid}" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{WOOD_A}"/><stop offset="1" stop-color="{WOOD_B}"/>
</linearGradient>
<linearGradient id="cu{uid}" x1="0" y1="0" x2="1" y2="1">
<stop offset="0" stop-color="{COPPER_HI}"/><stop offset="0.55" stop-color="{COPPER}"/><stop offset="1" stop-color="#8a5a2c"/>
</linearGradient>
</defs>"""


def sprig(s: float = 1.0) -> str:
    """Hoa văn góc (đặt ở góc trên trái, các góc khác xoay/lật): móc đồng cong + cành lá + hạt tiêu."""
    return f"""<g transform="scale({s})">
<path d="M6 30 C6 14 14 6 30 6" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>
<path d="M6 30 C6 14 14 6 30 6" fill="none" stroke="url(#cuX)" stroke-width="3.2" stroke-linecap="round"/>
<circle cx="6" cy="32" r="3.2" fill="url(#cuX)" stroke="{INK}" stroke-width="1.4"/>
<circle cx="32" cy="6" r="3.2" fill="url(#cuX)" stroke="{INK}" stroke-width="1.4"/>
<path d="M12 12 C17 15 21 19 25 25" fill="none" stroke="{LEAF_DK}" stroke-width="1.6" stroke-linecap="round"/>
<path d="M16 15 c-1 -6 3 -9 7 -9 c0 5 -3 8 -7 9z" fill="{LEAF}" stroke="{INK}" stroke-width="1.1"/>
<path d="M15 16 c-6 -1 -9 3 -9 7 c5 0 8 -3 9 -7z" fill="{LEAF}" stroke="{INK}" stroke-width="1.1"/>
<path d="M21 21 c1 -5 5 -6 8 -5 c-1 4 -4 6 -8 5z" fill="{LEAF_DK}" stroke="{INK}" stroke-width="1"/>
<circle cx="11.5" cy="11.5" r="3" fill="{PEPPER}" stroke="{INK}" stroke-width="1.2"/>
<circle cx="10.6" cy="10.4" r="0.9" fill="#ffd2b8"/>
</g>"""


def corners(w: float, h: float, uid: str) -> str:
    g = sprig(1.35).replace("cuX", "cu" + uid)
    return (f'<g>{g}</g>'
            f'<g transform="translate({w},0) scale(-1,1)">{g}</g>'
            f'<g transform="translate(0,{h}) scale(1,-1)">{g}</g>'
            f'<g transform="translate({w},{h}) scale(-1,-1)">{g}</g>')


def panel(w: int, h: int, r: int, uid: str, alpha: float = 0.93) -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
{defs(uid)}
<rect x="3" y="3" width="{w-6}" height="{h-6}" rx="{r}" fill="url(#wood{uid})" fill-opacity="{alpha}" stroke="{INK}" stroke-width="4"/>
<rect x="6" y="6" width="{w-12}" height="{h-12}" rx="{r-3}" fill="none" stroke="url(#cu{uid})" stroke-width="2.4"/>
<rect x="9.5" y="9.5" width="{w-19}" height="{h-19}" rx="{r-6}" fill="none" stroke="{INK}" stroke-width="1.2" stroke-opacity="0.8"/>
<rect x="13" y="13" width="{w-26}" height="{h-26}" rx="{max(r-9, 2)}" fill="none" stroke="{STITCH}" stroke-opacity="0.42" stroke-width="1.4" stroke-dasharray="5 4"/>
{corners(w, h, uid)}
</svg>"""


def ring(d: int, uid: str) -> str:
    c = d / 2
    leaves = []
    for a in (135, 45):   # hai cành lá ở chân vòng
        rad = math.radians(a)
        x, y = c + math.cos(rad) * (c - 8), c + math.sin(rad) * (c - 8)
        flip = -1 if a > 90 else 1
        leaves.append(f'<g transform="translate({x:.1f},{y:.1f}) scale({flip},1) rotate(20)">'
                      f'<path d="M0 0 c6 -10 16 -10 20 -6 c-4 8 -12 10 -20 6z" fill="{LEAF}" stroke="{INK}" stroke-width="1.3"/>'
                      f'<path d="M2 0 c4 4 12 6 18 2 c-4 8 -12 8 -18 -2z" fill="{LEAF_DK}" stroke="{INK}" stroke-width="1.2"/>'
                      f'<circle cx="-2" cy="2" r="3.4" fill="{PEPPER}" stroke="{INK}" stroke-width="1.2"/></g>')
    # mũ đầu bếp nhỏ trên đỉnh vòng
    hat = (f'<g transform="translate({c},{9})">'
           f'<path d="M-11 6 c-7 0 -8 -10 -1 -10 c1 -6 10 -7 12 -2 c3 -5 12 -3 11 3 c6 1 5 9 -1 9z" fill="#fbf3e2" stroke="{INK}" stroke-width="1.6"/>'
           f'<rect x="-9" y="6" width="18" height="6" rx="1.5" fill="#efe2c6" stroke="{INK}" stroke-width="1.6"/></g>')
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{d}" height="{d}" viewBox="0 0 {d} {d}">
{defs(uid)}
<circle cx="{c}" cy="{c}" r="{c-4}" fill="url(#wood{uid})" fill-opacity="0.9" stroke="{INK}" stroke-width="4"/>
<circle cx="{c}" cy="{c}" r="{c-8}" fill="none" stroke="url(#cu{uid})" stroke-width="5"/>
<circle cx="{c}" cy="{c}" r="{c-11.5}" fill="none" stroke="{INK}" stroke-width="1.4"/>
<circle cx="{c}" cy="{c}" r="{c-16}" fill="none" stroke="{STITCH}" stroke-opacity="0.4" stroke-width="1.4" stroke-dasharray="5 4"/>
{''.join(leaves)}
{hat}
</svg>"""


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    files = {
        "hud_panel.svg": panel(144, 144, 16, "p"),
        "hud_plaque.svg": panel(144, 92, 14, "q", 0.9),
        "hud_map.svg": ring(196, "m"),
    }
    for name, svg in files.items():
        with open(os.path.join(OUT, name), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg)
        print("wrote", name)


if __name__ == "__main__":
    main()
