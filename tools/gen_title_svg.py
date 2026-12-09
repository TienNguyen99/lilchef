"""Sinh bộ SVG đơn sắc cho màn hình bắt đầu Lilchef — Style 1A (Sứ Khắc Nét · Đêm).

Xuất vào: assets/ui/title/ (tỉ lệ chuẩn cho viewport 1920x1080, tương thích 100% ThorVG / Godot 4.7).
Chạy lại: python tools/gen_title_svg.py
"""
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "ui" / "title"
INK = "#eae4d7"  # Trắng ngà gốm sứ (dùng trên nền #151826)


def pt(cx, cy, r, ang):
    return cx + math.cos(ang) * r, cy + math.sin(ang) * r


def fmt(x, y):
    return f"{x:.2f} {y:.2f}"


def svg_doc(w, h, body):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {w} {h}" fill="none">\n'
        + "\n".join(body)
        + "\n</svg>\n"
    )


def gen_plate_crest():
    """Đĩa sứ 10 cánh + cánh phụ xen kẽ + chấm vành + vân men rạn gốm tự nhiên (560x560, R=264)."""
    W = H = 560
    cx = cy = 280.0
    R = 264.0
    REP = 10
    s = []

    # Các vòng đồng tâm lòng đĩa & vành đĩa
    s.append(f'<circle cx="{cx}" cy="{cy}" r="{R * 0.59:.2f}" stroke="{INK}" stroke-opacity="0.50" stroke-width="2.1"/>')
    s.append(f'<circle cx="{cx}" cy="{cy}" r="{R * 0.63:.2f}" stroke="{INK}" stroke-opacity="0.22" stroke-width="1.5"/>')
    s.append(f'<circle cx="{cx}" cy="{cy}" r="{R:.2f}" stroke="{INK}" stroke-opacity="0.24" stroke-width="1.5"/>')

    # 10 cánh hoa sứ chính + 10 cánh phụ xen kẽ + chấm ngọc vành ngoài
    for i in range(REP):
        deg = i * (360.0 / REP)
        # Cánh chính
        x0, y0 = R * 0.63, -R * 0.11
        qx, qy = R * 0.84, -R * 0.08
        tx, ty = R * 0.94, 0.0
        s.append(
            f'<g transform="translate({cx} {cy}) rotate({deg:.2f})">'
            f'<path d="M{x0:.2f} {y0:.2f} Q{qx:.2f} {qy:.2f} {tx:.2f} {ty:.2f} '
            f'Q{qx:.2f} {-qy:.2f} {x0:.2f} {-y0:.2f}" '
            f'stroke="{INK}" stroke-opacity="0.58" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<line x1="{R * 0.64:.2f}" y1="0" x2="{R * 0.89:.2f}" y2="0" '
            f'stroke="{INK}" stroke-opacity="0.28" stroke-width="1.35" stroke-linecap="round"/>'
            f'<circle cx="{R * 0.97:.2f}" cy="0" r="3.0" fill="{INK}" fill-opacity="0.62"/>'
            f'</g>'
        )
        # Cánh phụ xen giữa
        deg2 = deg + 180.0 / REP
        sx0, sy0 = R * 0.63, -R * 0.055
        sqx, sqy = R * 0.74, -R * 0.04
        stx, sty = R * 0.80, 0.0
        s.append(
            f'<g transform="translate({cx} {cy}) rotate({deg2:.2f})">'
            f'<path d="M{sx0:.2f} {sy0:.2f} Q{sqx:.2f} {sqy:.2f} {stx:.2f} {sty:.2f} '
            f'Q{sqx:.2f} {-sqy:.2f} {sx0:.2f} {-sy0:.2f}" '
            f'stroke="{INK}" stroke-opacity="0.34" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<circle cx="{R * 0.88:.2f}" cy="0" r="2.1" fill="{INK}" fill-opacity="0.40"/>'
            f'</g>'
        )

    # Vân men rạn gốm sứ tự nhiên (bất đối xứng, không chia 6 lát đều)
    def cr(pts):
        coords = [f"{cx + dx * R:.2f} {cy + dy * R:.2f}" for dx, dy in pts]
        return "M" + " L".join(coords)

    cracks = [
        [(-0.82, -0.18), (-0.61, -0.08), (-0.42, -0.16), (-0.24, -0.06)],
        [(-0.61, -0.08), (-0.54, 0.14)],
        [(0.56, 0.24), (0.74, 0.12), (0.89, 0.18)],
    ]
    for c in cracks:
        s.append(
            f'<path d="{cr(c)}" stroke="{INK}" stroke-opacity="0.36" '
            f'stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        )
    return svg_doc(W, H, s)


def gen_cutlery_left():
    """Nĩa bàn tiệc nét mảnh đặt bên trái đĩa (64x260)."""
    W, H = 64, 260
    fx, fy = 32.0, 130.0
    h = 231.0
    s = [
        f'<g stroke="{INK}" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">',
        f'  <line x1="{fx - 10.5:.2f}" y1="{fy - h * 0.5:.2f}" x2="{fx - 10.5:.2f}" y2="{fy - h * 0.22:.2f}"/>',
        f'  <line x1="{fx:.2f}" y1="{fy - h * 0.5:.2f}" x2="{fx:.2f}" y2="{fy - h * 0.22:.2f}"/>',
        f'  <line x1="{fx + 10.5:.2f}" y1="{fy - h * 0.5:.2f}" x2="{fx + 10.5:.2f}" y2="{fy - h * 0.22:.2f}"/>',
        f'  <path d="M{fx - 10.5:.2f} {fy - h * 0.22:.2f} Q{fx - 10.5:.2f} {fy - h * 0.10:.2f} {fx:.2f} {fy - h * 0.06:.2f} '
        f'Q{fx + 10.5:.2f} {fy - h * 0.10:.2f} {fx + 10.5:.2f} {fy - h * 0.22:.2f}"/>',
        f'  <line x1="{fx:.2f}" y1="{fy - h * 0.06:.2f}" x2="{fx:.2f}" y2="{fy + h * 0.5:.2f}"/>',
        f'  <circle cx="{fx:.2f}" cy="{fy + h * 0.48:.2f}" r="4.5"/>',
        '</g>',
    ]
    return svg_doc(W, H, s)


def gen_cutlery_right():
    """Dao đầu bếp nét mảnh đặt bên phải đĩa, lưỡi hướng vào trong (64x260)."""
    W, H = 64, 260
    kx, ky = 32.0, 130.0
    h = 231.0
    s = [
        f'<g stroke="{INK}" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">',
        f'  <path d="M{kx + 6:.2f} {ky + h * 0.5:.2f} L{kx + 6:.2f} {ky - h * 0.5:.2f} '
        f'Q{kx - 15:.2f} {ky - h * 0.36:.2f} {kx - 12:.2f} {ky + h * 0.06:.2f} L{kx + 6:.2f} {ky + h * 0.06:.2f}"/>',
        f'  <line x1="{kx + 1.5:.2f}" y1="{ky + h * 0.11:.2f}" x2="{kx + 10.5:.2f}" y2="{ky + h * 0.11:.2f}"/>',
        '</g>',
    ]
    return svg_doc(W, H, s)


def gen_steam_wisp(height_px, phase=0.0):
    """Một làn khói đơn mảnh (24x60) để Godot animate lệch pha từng sợi."""
    W, H = 24, 60
    cx = 12.0
    y_bot = 54.0
    pts = []
    for k in range(17):
        u = k / 16.0
        px = cx + math.sin(u * math.tau + phase) * 4.8
        py = y_bot - u * height_px
        pts.append(f"{px:.2f} {py:.2f}")
    d = "M" + " L".join(pts)
    return svg_doc(W, H, [
        f'<path d="{d}" stroke="{INK}" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>'
    ])


def gen_steam_crown():
    """Cụm 3 làn khói tĩnh gọn (96x60) nếu muốn dùng 1 node duy nhất."""
    W, H = 96, 60
    s = []
    for idx, (dx, h, ph) in enumerate(((-24.0, 30.0, -1.3), (0.0, 42.0, 0.0), (24.0, 30.0, 1.3))):
        pts = []
        for k in range(17):
            u = k / 16.0
            px = 48.0 + dx + math.sin(u * math.tau + ph) * 4.8
            py = 52.0 - u * h
            pts.append(f"{px:.2f} {py:.2f}")
        s.append(f'<path d="M{" L".join(pts)}" stroke="{INK}" stroke-width="2.0" stroke-linecap="round"/>')
    return svg_doc(W, H, s)


def gen_divider_saucer():
    """Đường phân cách mảnh + biểu tượng đĩa sứ nhìn ngang ở giữa (480x32)."""
    W, H = 480, 32
    cx, cy = 240.0, 16.0
    s = [
        f'<line x1="4" y1="{cy}" x2="{cx - 36}" y2="{cy}" stroke="{INK}" stroke-opacity="0.45" stroke-width="1.5" stroke-linecap="round"/>',
        f'<line x1="{cx + 36}" y1="{cy}" x2="{W - 4}" y2="{cy}" stroke="{INK}" stroke-opacity="0.45" stroke-width="1.5" stroke-linecap="round"/>',
        f'<path d="M{cx - 18:.2f} {cy - 1.5:.2f} Q{cx:.2f} {cy + 12:.2f} {cx + 18:.2f} {cy - 1.5:.2f}" '
        f'stroke="{INK}" stroke-opacity="0.82" stroke-width="2.0" stroke-linecap="round"/>',
        f'<line x1="{cx - 22.5:.2f}" y1="{cy - 1.5:.2f}" x2="{cx + 22.5:.2f}" y2="{cy - 1.5:.2f}" '
        f'stroke="{INK}" stroke-opacity="0.82" stroke-width="2.0" stroke-linecap="round"/>',
    ]
    return svg_doc(W, H, s)


def gen_cursor_fork():
    """Con trỏ nĩa nhỏ nằm ngang chĩa sang phải (40x20) đặt bên trái mục đang chọn."""
    W, H = 40, 20
    cy = 10.0
    s = [
        f'<g stroke="{INK}" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round">',
        f'  <line x1="5" y1="{cy}" x2="23" y2="{cy}"/>',
        f'  <line x1="23" y1="{cy - 5.25:.2f}" x2="34" y2="{cy - 5.25:.2f}"/>',
        f'  <line x1="23" y1="{cy}" x2="34" y2="{cy}"/>',
        f'  <line x1="23" y1="{cy + 5.25:.2f}" x2="34" y2="{cy + 5.25:.2f}"/>',
        f'  <line x1="23" y1="{cy - 5.25:.2f}" x2="23" y2="{cy + 5.25:.2f}"/>',
        '</g>',
    ]
    return svg_doc(W, H, s)


def gen_cursor_spoon():
    """Con trỏ muỗng nhỏ nằm ngang hướng sang trái (40x20) đặt bên phải mục đang chọn."""
    W, H = 40, 20
    cy = 10.0
    s = [
        f'<g stroke="{INK}" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round">',
        f'  <line x1="35" y1="{cy}" x2="18.5" y2="{cy}"/>',
        f'  <ellipse cx="11.75" cy="{cy}" rx="6.75" ry="4.2"/>',
        '</g>',
    ]
    return svg_doc(W, H, s)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    files = {
        "plate_crest.svg": gen_plate_crest(),
        "cutlery_left.svg": gen_cutlery_left(),
        "cutlery_right.svg": gen_cutlery_right(),
        "steam_crown.svg": gen_steam_crown(),
        "steam_wisp_0.svg": gen_steam_wisp(30.0, -1.3),
        "steam_wisp_1.svg": gen_steam_wisp(42.0, 0.0),
        "steam_wisp_2.svg": gen_steam_wisp(30.0, 1.3),
        "divider_saucer.svg": gen_divider_saucer(),
        "cursor_fork.svg": gen_cursor_fork(),
        "cursor_spoon.svg": gen_cursor_spoon(),
    }
    for name, content in files.items():
        (OUT / name).write_text(content, encoding="utf-8")
        print(f"wrote {OUT / name}")


if __name__ == "__main__":
    main()
