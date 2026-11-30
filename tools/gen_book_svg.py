"""Vẽ Sổ Menu bằng SVG (assets/ui/svg/book_*.svg): bìa da có chỉ vàng + góc đồng, trang giấy da cũ
(gáy tối dần, đốm giấy, vết ố, khung mực có hoa văn góc), đĩa đựng món, dấu sáp khoá, mũi tên mực.
Không dùng filter (ThorVG của Godot không hỗ trợ): mọi chất liệu bằng gradient + đốm rải theo seed cố định.

Chạy: python tools/gen_book_svg.py   rồi Godot --headless --import.
"""
import math
import os
import random

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "svg")
PAGE_W, PAGE_H = 500, 600
EDGE = 26
INK = "#5a3a24"
GOLD = "#d4ab52"
GOLD_D = "#8a6526"


def svg(w, h, body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<defs>{defs}</defs>{body}</svg>')


def speckles(rng, x0, y0, w, h, n, col, amin, amax, rmin=0.4, rmax=1.6):
    out = []
    for _ in range(n):
        out.append(f'<circle cx="{x0 + rng.random() * w:.1f}" cy="{y0 + rng.random() * h:.1f}" '
                   f'r="{rng.uniform(rmin, rmax):.2f}" fill="{col}" fill-opacity="{rng.uniform(amin, amax):.2f}"/>')
    return "".join(out)


def curl(col, sw=1.4):
    """Hoa văn góc trên trái (mực): móc cong + lá + chấm."""
    return (f'<g fill="none" stroke="{col}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">'
            f'<path d="M4 34 C4 16 16 4 34 4"/>'
            f'<path d="M10 24 C10 15 15 10 24 10"/>'
            f'<path d="M14 14 C20 18 25 22 30 30"/>'
            f'<path d="M20 18 c-1 -6 3 -9 8 -9 c0 5 -3 8 -8 9z"/>'
            f'<path d="M18 20 c-6 -1 -9 3 -9 8 c5 0 8 -3 9 -8z"/>'
            f'<circle cx="9" cy="9" r="2.2" fill="{col}"/></g>')


def four_corners(g, x0, y0, x1, y1):
    return (f'<g transform="translate({x0},{y0})">{g}</g>'
            f'<g transform="translate({x1},{y0}) scale(-1,1)">{g}</g>'
            f'<g transform="translate({x0},{y1}) scale(1,-1)">{g}</g>'
            f'<g transform="translate({x1},{y1}) scale(-1,-1)">{g}</g>')


# ---------------------------------------------------------------- trang giấy
def page(right: bool) -> str:
    rng = random.Random(7 if right else 11)
    w, h = PAGE_W, PAGE_H
    defs = (
        '<radialGradient id="pp" cx="0.55" cy="0.42" r="0.75">'
        '<stop offset="0" stop-color="#f4e8ca"/><stop offset="0.7" stop-color="#ead8b0"/>'
        '<stop offset="1" stop-color="#d9c08e"/></radialGradient>'
        '<linearGradient id="gut" x1="0" y1="0" x2="1" y2="0">'
        '<stop offset="0" stop-color="#5a3518" stop-opacity="0.42"/>'
        '<stop offset="0.35" stop-color="#5a3518" stop-opacity="0.12"/>'
        '<stop offset="1" stop-color="#5a3518" stop-opacity="0"/></linearGradient>'
        '<linearGradient id="out" x1="1" y1="0" x2="0" y2="0">'
        '<stop offset="0" stop-color="#6b4420" stop-opacity="0.22"/>'
        '<stop offset="1" stop-color="#6b4420" stop-opacity="0"/></linearGradient>'
    )
    b = [f'<rect width="{w}" height="{h}" fill="url(#pp)"/>']
    # thớ giấy: vệt ngang rất mờ
    for _ in range(46):
        y = rng.uniform(4, h - 4)
        x = rng.uniform(0, w * 0.6)
        b.append(f'<line x1="{x:.0f}" y1="{y:.1f}" x2="{x + rng.uniform(60, 220):.0f}" y2="{y + rng.uniform(-1, 1):.1f}" '
                 f'stroke="#a8875a" stroke-opacity="{rng.uniform(0.04, 0.09):.2f}" stroke-width="0.8"/>')
    b.append(speckles(rng, 0, 0, w, h, 320, "#7a5634", 0.06, 0.22))
    b.append(speckles(rng, 0, 0, w, h, 60, "#fff8e6", 0.25, 0.5, 0.6, 1.4))
    # vết ố tròn (đáy cốc trà) + một mảng ố loang
    for _ in range(2):
        cx, cy, r = rng.uniform(120, 400), rng.uniform(120, 500), rng.uniform(26, 42)
        a0 = rng.uniform(0, 6.28)
        a1 = a0 + rng.uniform(3.6, 5.6)
        x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
        x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
        b.append(f'<path d="M{x0:.1f} {y0:.1f} A{r:.1f} {r:.1f} 0 1 1 {x1:.1f} {y1:.1f}" fill="none" '
                 f'stroke="#9a7442" stroke-opacity="0.13" stroke-width="2.6"/>')
    b.append(f'<ellipse cx="{rng.uniform(80, 420):.0f}" cy="{rng.uniform(420, 560):.0f}" rx="60" ry="34" '
             f'fill="#b08a52" fill-opacity="0.07"/>')
    # gáy tối dần (trang phải: gáy bên trái) + mép ngoài sẫm nhẹ
    b.append(f'<rect width="70" height="{h}" fill="url(#gut)"/>')
    b.append(f'<rect x="{w - 26}" width="26" height="{h}" fill="url(#out)"/>')
    b.append(f'<rect y="0" width="{w}" height="10" fill="#6b4420" fill-opacity="0.08"/>')
    b.append(f'<rect y="{h - 10}" width="{w}" height="10" fill="#6b4420" fill-opacity="0.1"/>')
    # khung mực đôi + hoa văn góc
    b.append(f'<rect x="20" y="20" width="{w - 40}" height="{h - 40}" fill="none" stroke="{INK}" stroke-opacity="0.55" stroke-width="1.5"/>')
    b.append(f'<rect x="26" y="26" width="{w - 52}" height="{h - 52}" fill="none" stroke="{INK}" stroke-opacity="0.3" stroke-width="0.9"/>')
    b.append(f'<g opacity="0.6">{four_corners(curl(INK), 14, 14, w - 14, h - 14)}</g>')
    body = "".join(b)
    if not right:
        body = f'<g transform="translate({w},0) scale(-1,1)">{body}</g>'
    return svg(w, h, body, defs)


# ---------------------------------------------------------------- bìa
def leather_defs():
    return ('<linearGradient id="lea" x1="0" y1="0" x2="0.3" y2="1">'
            '<stop offset="0" stop-color="#6a3020"/><stop offset="0.5" stop-color="#55231a"/>'
            '<stop offset="1" stop-color="#3c1711"/></linearGradient>'
            f'<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1">'
            f'<stop offset="0" stop-color="#f0d27a"/><stop offset="0.5" stop-color="{GOLD}"/>'
            f'<stop offset="1" stop-color="{GOLD_D}"/></linearGradient>')


def brass_corner():
    return ('<g><path d="M0 0 L46 0 L46 7 L7 7 L7 46 L0 46 Z" fill="url(#gold)" stroke="#4a3010" stroke-width="1.2"/>'
            '<path d="M7 7 L30 7 C18 11 11 18 7 30 Z" fill="url(#gold)" stroke="#4a3010" stroke-width="1"/>'
            '<circle cx="13" cy="13" r="2.6" fill="#fff0b8" stroke="#4a3010" stroke-width="0.9"/></g>')


def back_cover() -> str:
    """Bìa sau mở phẳng: viền da quanh hai trang, gáy giữa, mép xấp giấy."""
    rng = random.Random(3)
    w, h = PAGE_W * 2 + EDGE * 2, PAGE_H + EDGE * 2
    b = [f'<rect width="{w}" height="{h}" rx="14" fill="url(#lea)"/>']
    b.append(speckles(rng, 0, 0, w, h, 900, "#1e0a06", 0.15, 0.4, 0.5, 1.8))
    b.append(speckles(rng, 0, 0, w, h, 260, "#a8644a", 0.12, 0.3, 0.5, 1.4))
    b.append(f'<rect x="5" y="5" width="{w - 10}" height="{h - 10}" rx="10" fill="none" stroke="url(#gold)" stroke-width="2"/>')
    b.append(f'<rect x="10" y="10" width="{w - 20}" height="{h - 20}" rx="7" fill="none" stroke="{GOLD}" '
             f'stroke-opacity="0.6" stroke-width="1" stroke-dasharray="5 4"/>')
    # xấp giấy lộ ra quanh trang (dày 6px), kẻ vài lớp
    for i in range(4):
        o = EDGE - 6 + i * 1.6
        b.append(f'<rect x="{o:.1f}" y="{o:.1f}" width="{w - 2 * o:.1f}" height="{h - 2 * o:.1f}" rx="2" '
                 f'fill="{"#e6d3a8" if i % 2 == 0 else "#c9b07e"}"/>')
    # gáy
    cx = w / 2
    b.append(f'<rect x="{cx - 12}" y="0" width="24" height="{h}" fill="#2c100b" fill-opacity="0.75"/>')
    for y in (EDGE * 0.5, h - EDGE * 0.5):
        b.append(f'<line x1="{cx - 12}" y1="{y}" x2="{cx + 12}" y2="{y}" stroke="url(#gold)" stroke-width="3"/>')
    b.append(four_corners(brass_corner(), 0, 0, w, h))
    return svg(w, h, "".join(b), leather_defs())


def front_cover() -> str:
    """Bìa trước (đậy trang phải khi mở sách): da, chỉ vàng, huy hiệu chuông bạc + dao thìa bắt chéo."""
    rng = random.Random(5)
    w, h = PAGE_W + EDGE, PAGE_H + EDGE * 2
    b = [f'<rect width="{w}" height="{h}" rx="12" fill="url(#lea)"/>']
    b.append(speckles(rng, 0, 0, w, h, 520, "#1e0a06", 0.15, 0.4, 0.5, 1.8))
    b.append(speckles(rng, 0, 0, w, h, 150, "#a8644a", 0.12, 0.3, 0.5, 1.4))
    b.append(f'<rect x="0" y="0" width="22" height="{h}" fill="#2c100b" fill-opacity="0.7"/>')
    for i in range(5):
        y = 70 + i * (h - 140) / 4
        b.append(f'<rect x="2" y="{y - 4:.0f}" width="18" height="8" rx="2" fill="url(#gold)" opacity="0.85"/>')
    b.append(f'<rect x="34" y="16" width="{w - 50}" height="{h - 32}" rx="6" fill="none" stroke="url(#gold)" stroke-width="2.2"/>')
    b.append(f'<rect x="42" y="24" width="{w - 66}" height="{h - 48}" rx="4" fill="none" stroke="{GOLD}" '
             f'stroke-opacity="0.65" stroke-width="1" stroke-dasharray="5 4"/>')
    b.append(f'<g opacity="0.9">{four_corners(curl(GOLD, 1.8), 40, 22, w - 10, h - 22)}</g>')
    cx, cy = (w + 22) / 2, h * 0.47
    # dao + thìa bắt chéo sau chuông
    b.append(f'<g transform="translate({cx},{cy})" stroke="#4a3010" stroke-width="1.4" fill="url(#gold)">'
             f'<g transform="rotate(-38)"><rect x="-5" y="-150" width="10" height="70" rx="3"/>'
             f'<path d="M-9 -80 L9 -80 L6 70 C6 82 -6 82 -6 70 Z"/></g>'
             f'<g transform="rotate(38)"><ellipse cx="0" cy="-118" rx="18" ry="28"/>'
             f'<path d="M-5 -92 L5 -92 L4 80 C4 88 -4 88 -4 80 Z"/></g></g>')
    # chuông (cloche) + đĩa
    b.append(f'<g transform="translate({cx},{cy + 20})" stroke="#4a3010" stroke-width="1.6">'
             f'<ellipse cx="0" cy="34" rx="112" ry="16" fill="url(#gold)"/>'
             f'<path d="M-92 30 C-92 -50 92 -50 92 30 Z" fill="url(#gold)"/>'
             f'<path d="M-66 8 C-58 -28 -24 -42 6 -42" fill="none" stroke="#fff3c4" stroke-opacity="0.8" stroke-width="5" stroke-linecap="round"/>'
             f'<circle cx="0" cy="-48" r="11" fill="url(#gold)"/></g>')
    # khung nhãn tên sách (chữ do game vẽ đè lên)
    b.append(f'<rect x="{cx - 150}" y="{h * 0.74:.0f}" width="300" height="58" rx="6" fill="#2c100b" fill-opacity="0.55" '
             f'stroke="url(#gold)" stroke-width="2"/>')
    for s in (-1, 1):
        x = cx + s * 168
        b.append(f'<path d="M{x} {h * 0.74 + 29:.0f} l{-s * 10} -8 l{-s * 10} 8 l{s * 10} 8 z" fill="url(#gold)"/>')
    return svg(w, h, "".join(b), leather_defs())


# ---------------------------------------------------------------- đĩa, dấu sáp, mũi tên
def plate(d: int, selected: bool) -> str:
    c = d / 2
    rim = GOLD if selected else "#8a6a48"
    return svg(d, d,
               f'<ellipse cx="{c}" cy="{c + d * 0.05:.1f}" rx="{c - 2}" ry="{c - 3}" fill="#3a2414" fill-opacity="0.18"/>'
               f'<circle cx="{c}" cy="{c}" r="{c - 4}" fill="#fbf4e2" stroke="{rim}" stroke-width="{3 if selected else 2}"/>'
               f'<circle cx="{c}" cy="{c}" r="{c * 0.68:.1f}" fill="#f1e6cc" stroke="#b49a72" stroke-opacity="0.7" stroke-width="1.2"/>'
               f'<path d="M{c * 0.42:.1f} {c * 0.62:.1f} A{c * 0.8:.1f} {c * 0.8:.1f} 0 0 1 {c * 0.9:.1f} {c * 0.28:.1f}" '
               f'fill="none" stroke="#ffffff" stroke-opacity="0.8" stroke-width="{max(2, d / 30):.1f}" stroke-linecap="round"/>'
               + (f'<circle cx="{c}" cy="{c}" r="{c - 1.5}" fill="none" stroke="{GOLD}" stroke-opacity="0.5" stroke-width="1.5" '
                  f'stroke-dasharray="3 3"/>' if selected else ""))


def seal() -> str:
    """Dấu sáp đỏ in hình chuông: món chưa nếm."""
    d = 48
    c = d / 2
    pts = []
    for i in range(18):
        a = i / 18 * math.tau
        r = c - 2 - (2.5 if i % 2 else 0)
        pts.append(f"{c + r * math.cos(a):.1f},{c + r * math.sin(a):.1f}")
    return svg(d, d,
               f'<polygon points="{" ".join(pts)}" fill="#a52a22" stroke="#5a120e" stroke-width="1.2"/>'
               f'<circle cx="{c}" cy="{c}" r="{c - 9}" fill="#8e1f19" stroke="#c9483c" stroke-width="1.2"/>'
               f'<g transform="translate({c},{c + 3})" fill="#d4675a">'
               f'<path d="M-9 3 C-9 -7 9 -7 9 3 Z"/><rect x="-11" y="3" width="22" height="2.4" rx="1"/>'
               f'<circle cx="0" cy="-7" r="1.8"/></g>'
               f'<path d="M{c - 12} {c - 10} A14 14 0 0 1 {c + 4} {c - 15}" fill="none" stroke="#e38074" '
               f'stroke-opacity="0.8" stroke-width="2" stroke-linecap="round"/>')


def arrow(up: bool) -> str:
    col = "#4b7a2c" if up else "#a33224"
    path = "M12 3 L21 15 L15 15 L15 21 L9 21 L9 15 L3 15 Z" if up else "M12 21 L21 9 L15 9 L15 3 L9 3 L9 9 L3 9 Z"
    return svg(24, 24, f'<path d="{path}" fill="{col}" stroke="#2c1a10" stroke-width="1.2" stroke-linejoin="round"/>')


def rule() -> str:
    """Đường kẻ mực có hoa văn giữa (ngăn mục)."""
    w, h = 400, 16
    c = w / 2
    return svg(w, h,
               f'<g stroke="{INK}" stroke-opacity="0.6" fill="none" stroke-linecap="round">'
               f'<path d="M8 8 L{c - 26} 8" stroke-width="1.3"/><path d="M{c + 26} 8 L{w - 8} 8" stroke-width="1.3"/>'
               f'<path d="M{c - 26} 8 C{c - 18} 1 {c - 8} 1 {c} 8 C{c + 8} 15 {c + 18} 15 {c + 26} 8" stroke-width="1.5"/>'
               f'<path d="M{c - 26} 8 C{c - 18} 15 {c - 8} 15 {c} 8 C{c + 8} 1 {c + 18} 1 {c + 26} 8" stroke-width="1.5"/></g>'
               f'<circle cx="{c}" cy="8" r="2.4" fill="{INK}" fill-opacity="0.7"/>'
               f'<circle cx="6" cy="8" r="1.8" fill="{INK}" fill-opacity="0.6"/><circle cx="{w - 6}" cy="8" r="1.8" fill="{INK}" fill-opacity="0.6"/>')


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    files = {
        "book_page_l.svg": page(False),
        "book_page_r.svg": page(True),
        "book_back.svg": back_cover(),
        "book_front.svg": front_cover(),
        "book_plate.svg": plate(72, False),
        "book_plate_sel.svg": plate(72, True),
        "book_plate_big.svg": plate(140, True),
        "book_seal.svg": seal(),
        "book_up.svg": arrow(True),
        "book_down.svg": arrow(False),
        "book_rule.svg": rule(),
    }
    for name, s in files.items():
        with open(os.path.join(OUT, name), "w", encoding="utf-8", newline="\n") as f:
            f.write(s)
        print("wrote", name)


if __name__ == "__main__":
    main()
