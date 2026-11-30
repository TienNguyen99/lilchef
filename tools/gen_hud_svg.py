"""Sinh khung HUD dạng SVG đơn sắc (nền tối + nét kem, hoa văn lá ở góc) vào assets/ui/svg/.

Khung 9-slice: góc có hoa văn (cành lá thơm + hạt tiêu + móc cong), cạnh trơn để kéo/lặp.
Chạy: python tools/gen_hud_svg.py   rồi Godot --headless --import.
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "svg")

FILL = "#1c1512"     # nền tối
LINE = "#efdcb8"     # một màu duy nhất cho viền + hoa văn
FILL_ALPHA = 0.82


def sprig(s: float = 1.0) -> str:
    """Hoa văn góc (góc trên trái; các góc khác lật): móc cong + cành lá + hạt tiêu, chỉ nét, không tô."""
    return f"""<g transform="scale({s})" fill="none" stroke="{LINE}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">
<path d="M7 28 C7 14 14 7 28 7"/>
<path d="M12 12 C17 15 21 19 25 25"/>
<path d="M16 15 c-1 -6 3 -9 7 -9 c0 5 -3 8 -7 9z"/>
<path d="M15 16 c-6 -1 -9 3 -9 7 c5 0 8 -3 9 -7z"/>
<circle cx="11" cy="11" r="2.2" fill="{LINE}"/>
</g>"""


def corners(w: float, h: float) -> str:
    g = sprig(1.35)
    return (f'<g>{g}</g>'
            f'<g transform="translate({w},0) scale(-1,1)">{g}</g>'
            f'<g transform="translate(0,{h}) scale(1,-1)">{g}</g>'
            f'<g transform="translate({w},{h}) scale(-1,-1)">{g}</g>')


def panel(w: int, h: int, r: int) -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
<rect x="2" y="2" width="{w-4}" height="{h-4}" rx="{r}" fill="{FILL}" fill-opacity="{FILL_ALPHA}"/>
<rect x="5" y="5" width="{w-10}" height="{h-10}" rx="{r-3}" fill="none" stroke="{LINE}" stroke-width="1.6"/>
<rect x="11" y="11" width="{w-22}" height="{h-22}" rx="{max(r-8, 2)}" fill="none" stroke="{LINE}" stroke-opacity="0.35" stroke-width="1.2" stroke-dasharray="4 4"/>
{corners(w, h)}
</svg>"""


def slot(w: int, r: int) -> str:
    """Ô vuông trơn (dụng cụ, bước chuỗi, nguyên liệu): nền tối + viền kem, không hoa văn; tô màu bằng modulate."""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{w}" viewBox="0 0 {w} {w}">
<rect x="1.5" y="1.5" width="{w-3}" height="{w-3}" rx="{r}" fill="{FILL}" fill-opacity="{FILL_ALPHA}"/>
<rect x="3.5" y="3.5" width="{w-7}" height="{w-7}" rx="{r-2}" fill="none" stroke="{LINE}" stroke-width="1.6"/>
</svg>"""


def ring(d: int) -> str:
    c = d / 2
    hat = (f'<g transform="translate({c},{10})" fill="{FILL}" stroke="{LINE}" stroke-width="1.6" stroke-linejoin="round">'
           f'<path d="M-11 6 c-7 0 -8 -10 -1 -10 c1 -6 10 -7 12 -2 c3 -5 12 -3 11 3 c6 1 5 9 -1 9z"/>'
           f'<rect x="-9" y="6" width="18" height="6" rx="1.5"/></g>')
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{d}" height="{d}" viewBox="0 0 {d} {d}">
<circle cx="{c}" cy="{c}" r="{c-3}" fill="{FILL}" fill-opacity="{FILL_ALPHA}"/>
<circle cx="{c}" cy="{c}" r="{c-6}" fill="none" stroke="{LINE}" stroke-width="1.6"/>
<circle cx="{c}" cy="{c}" r="{c-12}" fill="none" stroke="{LINE}" stroke-opacity="0.35" stroke-width="1.2" stroke-dasharray="4 4"/>
{hat}
</svg>"""


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    files = {
        "hud_panel.svg": panel(144, 144, 16),
        "hud_plaque.svg": panel(144, 92, 14),
        "hud_map.svg": ring(196),
        "hud_slot.svg": slot(48, 7),
    }
    for name, svg in files.items():
        with open(os.path.join(OUT, name), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg)
        print("wrote", name)


if __name__ == "__main__":
    main()
