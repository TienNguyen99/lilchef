"""Phác thảo boss bằng SVG trước khi đưa PixelLab làm ảnh tham chiếu (không tốn lượt tới khi chốt kiểu).

Mỗi bản phác: khung 128px (2.7x đầu bếp 48px), dáng phẳng 2 tông, viền mực, bảng màu Endesga 32;
kèm hình đầu bếp 48px để so cỡ và 4 tư thế chính cho hoạt ảnh (đứng, lấy đà, đập, gục).

Chạy:  python tools/sketch_boss_svg.py  ->  docs/boss_sketch/molten_blast_cherry.svg (+ ref_128.svg từng tư thế)
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "boss_sketch"
INK = "#181425"
LAVA_D, LAVA, LAVA_L = "#a22633", "#e43b44", "#f77622"
GLOW, SPARK = "#feae34", "#fee761"
CRUST, CRUST_L = "#3e2731", "#733e39"
STEM = "#3e8948"


def cherry(pose: str) -> str:
    """Molten Blast Cherry trong khung 128x128. pose: idle / windup / slam / down."""
    # thân: quả anh đào bom tròn, vỏ nham thạch nứt, chân rễ ngắn; không mặt (quái thực vật)
    sx, sy, dy = 1.0, 1.0, 0.0
    if pose == "windup":
        sx, sy, dy = 0.9, 1.12, -6      # vươn cao, hít lửa
    elif pose == "slam":
        sx, sy, dy = 1.16, 0.84, 9      # dẹt xuống khi đập đất
    elif pose == "down":
        sx, sy, dy = 1.1, 0.8, 14       # gục, nứt lớn
    cx, cy = 64, 70 + dy
    rx, ry = 44 * sx, 42 * sy
    s = []
    # bóng
    s.append(f'<ellipse cx="64" cy="118" rx="{40 * sx}" ry="7" fill="{INK}" fill-opacity="0.25"/>')
    # chân rễ
    for lx in (-22, -6, 10, 26):
        if pose == "down":
            break
        s.append(f'<path d="M{cx + lx} {cy + ry - 6} q{2 if lx > 0 else -2} 12 {6 if lx > 0 else -6} 16" fill="none" '
                 f'stroke="{CRUST}" stroke-width="6" stroke-linecap="round"/>')
        s.append(f'<path d="M{cx + lx} {cy + ry - 6} q{2 if lx > 0 else -2} 12 {6 if lx > 0 else -6} 16" fill="none" '
                 f'stroke="{INK}" stroke-width="1.5" stroke-linecap="round" stroke-opacity="0.6"/>')
    # thân vỏ
    s.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{CRUST_L}" stroke="{INK}" stroke-width="3"/>')
    s.append(f'<ellipse cx="{cx + 6}" cy="{cy + 6}" rx="{rx * 0.82}" ry="{ry * 0.8}" fill="{CRUST}"/>')
    # vết nứt dung nham (sáng hơn khi lấy đà / gục)
    hot = LAVA_L if pose in ("windup", "down") else LAVA
    cracks = [
        f"M{cx - 30 * sx} {cy - 10 * sy} l14 6 l8 -10 l12 8 l10 -4",
        f"M{cx - 20 * sx} {cy + 20 * sy} l10 -8 l12 6 l10 -10 l14 4",
        f"M{cx + 4} {cy - 34 * sy} l-4 14 l8 8 l-2 12",
    ]
    if pose == "down":
        cracks.append(f"M{cx - 40 * sx} {cy} l20 2 l10 10 l16 -6 l20 4")
    for d in cracks:
        s.append(f'<path d="{d}" fill="none" stroke="{hot}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>')
        s.append(f'<path d="{d}" fill="none" stroke="{GLOW}" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>')
    # vệt sáng vỏ (2 tông, không gradient)
    s.append(f'<path d="M{cx - rx * 0.7} {cy - ry * 0.3} q{rx * 0.2} {-ry * 0.5} {rx * 0.6} {-ry * 0.6}" fill="none" '
             f'stroke="#b86f50" stroke-width="5" stroke-linecap="round"/>')
    # cuống + ngòi nổ
    top = cy - ry
    lean = {"idle": 6, "windup": -4, "slam": 12, "down": 18}[pose]
    s.append(f'<path d="M{cx} {top + 4} q{lean * 0.5} -14 {lean} -22" fill="none" stroke="{STEM}" stroke-width="6" stroke-linecap="round"/>')
    s.append(f'<path d="M{cx} {top + 4} q{lean * 0.5} -14 {lean} -22" fill="none" stroke="{INK}" stroke-width="1.5" stroke-linecap="round"/>')
    s.append(f'<path d="M{cx + 2} {top + 2} q10 -8 18 -2 q-8 6 -18 2z" fill="#63c74d" stroke="{INK}" stroke-width="1.5"/>')
    fx, fy = cx + lean, top - 18
    if pose != "down":
        big = 1.6 if pose == "windup" else 1.0
        s.append(f'<circle cx="{fx}" cy="{fy}" r="{5 * big}" fill="{GLOW}" stroke="{INK}" stroke-width="1.2"/>')
        for k in range(6):
            import math
            a = k / 6 * math.tau
            s.append(f'<line x1="{fx + math.cos(a) * 6 * big:.1f}" y1="{fy + math.sin(a) * 6 * big:.1f}" '
                     f'x2="{fx + math.cos(a) * 11 * big:.1f}" y2="{fy + math.sin(a) * 11 * big:.1f}" stroke="{SPARK}" stroke-width="2"/>')
    else:
        s.append(f'<path d="M{fx} {fy} q4 -6 0 -12 q-4 -6 2 -10" fill="none" stroke="#8b9bb4" stroke-width="2"/>')  # khói tắt
    # đập: vòng xung kích dưới đất
    if pose == "slam":
        s.append(f'<ellipse cx="64" cy="118" rx="58" ry="9" fill="none" stroke="{LAVA_L}" stroke-width="3"/>')
        for x in (10, 22, 106, 118):
            s.append(f'<path d="M{x} 116 l3 -10 l3 10" fill="{GLOW}" stroke="{INK}" stroke-width="1"/>')
    return "".join(s)


def chef48(x, y):
    """Đầu bếp 48px (bóng dáng, không mặt) để so cỡ."""
    return (f'<g transform="translate({x} {y})">'
            f'<ellipse cx="24" cy="46" rx="11" ry="3" fill="{INK}" fill-opacity="0.25"/>'
            f'<rect x="15" y="22" width="18" height="20" rx="4" fill="#ffffff" stroke="{INK}" stroke-width="1.5"/>'
            f'<circle cx="24" cy="16" r="7" fill="#e8b796" stroke="{INK}" stroke-width="1.5"/>'
            f'<path d="M15 12 q0 -10 9 -9 q9 -1 9 9 z" fill="#ffffff" stroke="{INK}" stroke-width="1.5"/>'
            f'<rect x="17" y="40" width="5" height="6" fill="#3a4466"/><rect x="26" y="40" width="5" height="6" fill="#3a4466"/></g>')


def sheet() -> str:
    W, H = 760, 300
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" '
         f'font-family="\'Times New Roman\', serif">',
         f'<rect width="{W}" height="{H}" fill="#f3f5f8"/>']
    poses = [("idle", "đứng thở"), ("windup", "lấy đà, ngòi bùng"), ("slam", "đập đất"), ("down", "gục (stagger)")]
    for i, (p, lab) in enumerate(poses):
        x = 20 + i * 150
        s.append(f'<rect x="{x}" y="40" width="128" height="128" fill="none" stroke="#9fb3cc" stroke-dasharray="4 3"/>')
        s.append(f'<g transform="translate({x} 40)">{cherry(p)}</g>')
        s.append(f'<text x="{x + 64}" y="186" text-anchor="middle" font-size="14" fill="#26324a">{lab}</text>')
    # so cỡ với đầu bếp
    s.append(f'<g transform="translate(620 40)"><rect width="128" height="128" fill="none" stroke="#9fb3cc" stroke-dasharray="4 3"/>'
             f'{cherry("idle")}</g>')
    s.append(chef48(632, 120))
    s.append('<text x="684" y="186" text-anchor="middle" font-size="13" fill="#26324a">so với đầu bếp 48px</text>')
    s.append('<text x="20" y="26" font-size="18" font-weight="bold" fill="#26324a">Molten Blast Cherry · phác 128px (2,7× đầu bếp)</text>')
    s.append('<text x="20" y="222" font-size="13" fill="#5d6f88">Quả anh đào bom vỏ nham thạch nứt, chân rễ ngắn, ngòi nổ trên cuống. '
             'Không mặt (quái thực vật).</text>')
    s.append('<text x="20" y="242" font-size="13" fill="#5d6f88">Hoạt ảnh đề xuất (8 khung mỗi cái): đứng thở · đi lăn · lấy đà · '
             'đập đất · ném bom · gục · chết nổ tung.</text>')
    s.append('<text x="20" y="262" font-size="13" fill="#5d6f88">Bảng màu Endesga 32, 2 tông phẳng, viền mực. '
             'Bản phác này sẽ làm ảnh tham chiếu cho PixelLab.</text>')
    s.append("</svg>")
    return "".join(s)


OUT.mkdir(parents=True, exist_ok=True)
(OUT / "molten_blast_cherry.svg").write_text(sheet(), encoding="utf-8")
for p in ("idle", "windup", "slam", "down"):
    (OUT / f"molten_blast_cherry_{p}_128.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">{cherry(p)}</svg>', encoding="utf-8")
print("ok", OUT)


def screen_mock(boss_px: int) -> str:
    """Khung màn hình 16:9 (camera hiện tại thấy ~378px sprite theo chiều cao) với boss boss_px và đầu bếp 48px."""
    W, H = 800, 450
    k = H / 378.0                      # px màn hình mock / px sprite
    bs = boss_px / 128 * k
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="\'Times New Roman\', serif">',
         f'<rect width="{W}" height="{H}" fill="#5a8f5c"/>',
         f'<rect y="{H * 0.5:.0f}" width="{W}" height="{H * 0.5:.0f}" fill="#4e7f52"/>',
         f'<line x1="0" y1="{H / 2}" x2="{W}" y2="{H / 2}" stroke="#ffffff" stroke-dasharray="6 5" stroke-opacity="0.6"/>',
         f'<g transform="translate({W * 0.62 - 64 * bs:.1f} {H * 0.86 - 118 * bs:.1f}) scale({bs:.3f})">{cherry("windup")}</g>',
         f'<g transform="translate({W * 0.3:.0f} {H * 0.8 - 46 * k:.0f}) scale({k:.3f})">{chef48(0, 0)}</g>',
         f'<text x="12" y="24" font-size="17" font-weight="bold" fill="#ffffff">Boss {boss_px}px vs đầu bếp 48px · nửa màn hình = vạch đứt</text>',
         "</svg>"]
    return "".join(s)


for bp in (192, 256):
    (OUT / f"screen_{bp}.svg").write_text(screen_mock(bp), encoding="utf-8")
