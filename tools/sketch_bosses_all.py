"""Phác thảo 13 boss (7 boss chính 256px, 6 boss gác cổng 192px) giữ dáng sprite cũ, để duyệt rồi làm ảnh tham chiếu PixelLab.

Màn hình game cao ~378px sprite: 256px chạm nửa màn hình, 192px khoảng 1/2 tới 2/5.
Mặt giữ như sprite cũ: quái động vật có mắt; thực vật / đồ vật không mặt.

Chạy:  python tools/sketch_bosses_all.py  ->  docs/boss_sketch/all_bosses.svg + ref/<id>.svg
"""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "boss_sketch"
INK = "#181425"
G = 246  # mặt đất trong khung 256


def e(cx, cy, rx, ry, fill, sw=3, extra=""):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{INK}" stroke-width="{sw}" {extra}/>'


def p(d, fill="none", sw=3, stroke=INK, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'


def shadow(cx, rx):
    return f'<ellipse cx="{cx}" cy="{G}" rx="{rx}" ry="{rx * 0.14:.1f}" fill="{INK}" fill-opacity="0.25"/>'


def eye(x, y, r=5, glow=None):
    if glow:
        return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{glow}" stroke="{INK}" stroke-width="1.5"/>'
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="{INK}"/>'
            f'<circle cx="{x - r * 0.35:.1f}" cy="{y - r * 0.35:.1f}" r="{r * 0.35:.1f}" fill="#ffffff"/>')


def bolt(x, y, k=1.0, c="#fee761"):
    return p(f"M{x} {y} l{8 * k} {-14 * k} l{-2 * k} {10 * k} l{9 * k} {-3 * k} l{-10 * k} {16 * k} l{2 * k} {-10 * k}z", c, 1.5)


def flame(x, y, h, c1="#f77622", c2="#fee761"):
    return (p(f"M{x - h * 0.4} {y} q{-h * 0.1} {-h * 0.6} {h * 0.4} {-h} q{h * 0.5} {h * 0.4} {h * 0.4} {h}z", c1, 2)
            + p(f"M{x - h * 0.18} {y} q0 {-h * 0.35} {h * 0.18} {-h * 0.55} q{h * 0.22} {h * 0.25} {h * 0.18} {h * 0.55}z", c2, 0))


# ---------- 7 boss chính (khung 256) ----------

def molten_blast_cherry():
    s = [shadow(128, 96)]
    for lx in (-50, -18, 18, 50):
        sg = 1 if lx > 0 else -1
        s.append(p(f"M{128 + lx} 200 q{4 * sg} 24 {14 * sg} 40", "none", 12, "#3e2731"))
    s.append(e(128, 138, 98, 92, "#733e39", 5))
    s.append(f'<ellipse cx="140" cy="150" rx="78" ry="72" fill="#3e2731"/>')
    for d in ("M50 118 l30 12 l18 -22 l26 16 l22 -8", "M70 186 l22 -16 l26 12 l22 -20 l30 8", "M136 56 l-8 30 l16 18 l-4 26"):
        s.append(p(d, "none", 11, "#e43b44") + p(d, "none", 4, "#feae34"))
    s.append(p("M58 112 q18 -44 70 -56", "none", 9, "#b86f50"))
    s.append(p("M128 50 q8 -26 20 -40", "none", 11, "#3e8948") + p("M134 46 q22 -16 38 -4 q-16 12 -38 4z", "#63c74d", 2))
    s.append(f'<circle cx="148" cy="10" r="9" fill="#feae34" stroke="{INK}" stroke-width="2"/>')
    for k in range(8):
        a = k / 8 * math.tau
        s.append(f'<line x1="{148 + math.cos(a) * 12:.1f}" y1="{10 + math.sin(a) * 12:.1f}" x2="{148 + math.cos(a) * 20:.1f}" '
                 f'y2="{10 + math.sin(a) * 20:.1f}" stroke="#fee761" stroke-width="3"/>')
    return "".join(s)


def abyssal_squid():
    s = [shadow(128, 110)]
    for i, (x, sg) in enumerate([(70, -1), (92, -1), (114, -1), (142, 1), (164, 1), (186, 1)]):
        reach = 30 + (i % 3) * 12
        d = f"M{x} 150 q{sg * 10} 50 {sg * reach} 80 q{sg * 14} 10 {sg * 4} -18"
        s.append(p(d, "none", 22, INK) + p(d, "none", 17, "#265c42") + p(d, "none", 4, "#3e8948"))
    s.append(p("M128 8 q74 10 70 108 q-4 46 -70 50 q-66 -4 -70 -50 q-4 -98 70 -108z", "#3e8948", 5))
    s.append(p("M150 20 q42 24 40 92 q-6 34 -50 44 q36 -30 10 -136z", "#265c42", 0))
    for x, y, r in [(128, 22, 6), (96, 60, 5), (160, 60, 5), (110, 100, 7), (150, 104, 6), (128, 134, 5)]:
        s.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#c0cbdc" stroke="{INK}" stroke-width="1.5"/>')
    s.append(f'<circle cx="128" cy="76" r="18" fill="#c0cbdc" stroke="{INK}" stroke-width="3"/>')
    return "".join(s)


def _bull(body, belly, horn, eyes, extra_back=""):
    s = [shadow(128, 108)]
    for x in (64, 92, 168, 196):
        s.append(p(f"M{x} 196 l0 44", "none", 18, INK) + p(f"M{x} 196 l0 40", "none", 13, body))
    s.append(p("M212 140 q30 -6 34 -40", "none", 6, INK) + p("M246 100 l-8 -14 l14 4z", INK, 2))
    s.append(e(140, 160, 84, 52, body, 5))
    s.append(f'<ellipse cx="140" cy="186" rx="60" ry="20" fill="{belly}"/>')
    s.append(extra_back)
    s.append(e(66, 150, 44, 40, body, 5))
    s.append(e(54, 172, 30, 20, belly, 3))
    for sg in (-1, 1):
        s.append(p(f"M{66 + sg * 28} 122 q{sg * 34} -6 {sg * 40} -40 q{-sg * 4} 26 {-sg * 26} 40z", horn, 3))
    s.append(eyes)
    return "".join(s)


def storm_bull():
    back = (p("M110 104 q-10 -30 26 -30 q10 -22 40 -8 q30 -6 30 26 q16 12 -4 26z", "#3e8948", 3)
            + p("M140 92 q16 -10 28 4 q-8 14 -24 6", "none", 3, "#265c42") + bolt(206, 60, 1.6) + bolt(24, 84, 1.3))
    return _bull("#262b44", "#e8b796", "#feae34", eye(52, 150) + eye(82, 150), back)


def roaring_magma_bull():
    back = "".join(flame(x, 116 - (i % 2) * 6, 44 + (i % 3) * 10, "#e43b44", "#feae34") for i, x in enumerate(range(70, 210, 22)))
    cracks = "".join(p(d, "none", 6, "#f77622") + p(d, "none", 2, "#fee761") for d in
                     ("M100 150 l20 10 l14 -12 l22 8", "M150 176 l18 -10 l20 6 l16 -12", "M40 140 l14 8 l10 -8"))
    return _bull("#262b44", "#3e2731", "#c0cbdc", eye(52, 148, 6, "#ff0044") + eye(82, 148, 6, "#ff0044"), back + cracks)


def ice_cream_bear():
    s = [shadow(128, 92)]
    for x in (92, 164):
        s.append(e(x, 228, 26, 18, "#c0cbdc", 4))
    s.append(e(128, 168, 82, 74, "#ffffff", 5))
    s.append(e(128, 184, 50, 44, "#e8b796", 3))
    for sg in (-1, 1):
        s.append(e(128 + sg * 86, 150, 24, 40, "#ffffff", 4))
    s.append(e(128, 84, 56, 48, "#ffffff", 5))
    for sg in (-1, 1):
        s.append(e(128 + sg * 44, 46, 14, 14, "#ffffff", 4))
    s.append(e(128, 100, 22, 16, "#e8b796", 3) + f'<ellipse cx="128" cy="94" rx="7" ry="5" fill="{INK}"/>')
    s.append(eye(108, 78) + eye(148, 78))
    s.append(p("M84 54 q44 -40 88 0 q-8 18 -16 4 q-10 16 -22 0 q-12 18 -24 0 q-12 14 -26 -4z", "#f6757a", 4))
    s.append(e(128, 18, 20, 16, "#feae34", 3) + f'<circle cx="128" cy="2" r="6" fill="#e43b44" stroke="{INK}" stroke-width="2"/>')
    return "".join(s)


def cloud_whale():
    s = [shadow(128, 100)]
    for x, y, r in [(50, 214, 30), (96, 224, 36), (150, 222, 34), (200, 212, 28)]:
        s.append(e(x, y, r, r * 0.7, "#ffffff", 3))
    s.append(p("M26 132 q10 -66 110 -70 q90 -2 96 70 q-6 54 -100 56 q-96 -2 -106 -56z", "#c0cbdc", 5))
    s.append(p("M30 146 q40 36 110 36 q70 0 90 -36 q-10 46 -94 50 q-86 -4 -106 -50z", "#ffffff", 0))
    for x in range(70, 200, 16):
        s.append(p(f"M{x} 160 l0 18", "none", 2, "#8b9bb4"))
    s.append(p("M226 120 q24 -30 26 -52 q-10 14 -22 10 q4 24 -16 32z", "#c0cbdc", 4))
    s.append(eye(80, 120, 7))
    s.append(p("M132 60 q-6 -20 4 -34 M140 58 q8 -18 22 -24", "none", 4, "#0099db"))
    return "".join(s)


def hollow_gourmand():
    s = [shadow(128, 100)]
    s.append(p("M40 150 q0 70 30 90 l20 -14 l16 18 l22 -16 l20 18 l22 -16 l20 16 l20 -14 q30 -20 30 -82z", "#181425", 3))
    for x, y in [(90, 190), (128, 210), (166, 186), (110, 170), (150, 220)]:
        s.append(f'<circle cx="{x}" cy="{y}" r="3" fill="#2ce8f5"/>')
    s.append(p("M24 150 q4 -110 104 -114 q100 4 104 114z", "#c0cbdc", 5))
    s.append(p("M150 44 q66 20 74 100 l-30 0 q-4 -64 -44 -100z", "#8b9bb4", 0))
    s.append(p("M54 120 q14 -50 54 -64", "none", 8, "#ffffff"))
    s.append(f'<rect x="16" y="146" width="224" height="14" rx="6" fill="#8b9bb4" stroke="{INK}" stroke-width="4"/>')
    s.append(e(128, 30, 14, 9, "#c0cbdc", 4))
    s.append(p("M8 200 l30 -60 q10 -10 8 6 l-24 58z", "#c0cbdc", 3) + p("M10 202 l-6 24", "none", 8, "#5a6988"))
    s.append(p("M248 196 l-26 -54 M236 140 l0 -14 M228 144 l-4 -14 M244 138 l4 -14", "none", 4, "#c0cbdc")
             + p("M248 198 l6 26", "none", 8, "#5a6988"))
    return "".join(s)


# ---------- 6 boss gác cổng (khung 192, vẽ trong toạ độ 256 rồi thu 0.75 khi xuất ref) ----------

def rocket_gourd():
    s = [shadow(128, 80)]
    for sg in (-1, 1):
        s.append(p(f"M{128 + sg * 30} 214 q{sg * 20} 10 {sg * 34} 30 M{128 + sg * 50} 140 q{sg * 30} -6 {sg * 50} 10", "none", 7, "#733e39"))
    s.append(p("M128 40 q34 0 34 46 q50 30 46 92 q-6 46 -80 46 q-74 0 -80 -46 q-4 -62 46 -92 q0 -46 34 -46z", "#f77622", 5))
    for y in (110, 150, 186):
        s.append(p(f"M{70 if y > 120 else 92} {y} q58 14 {116 if y > 120 else 72} 0", "none", 3, "#be4a2f"))
    s.append(f'<rect x="64" y="128" width="128" height="12" fill="#3e2731" stroke="{INK}" stroke-width="2"/>')
    for x in (46, 182):
        s.append(f'<rect x="{x}" y="80" width="28" height="80" rx="6" fill="#e43b44" stroke="{INK}" stroke-width="4"/>'
                 + f'<rect x="{x}" y="100" width="28" height="10" fill="#ffffff"/>' + flame(x + 14, 168, -26))
    s.append(p("M128 42 q-4 -20 14 -30", "none", 7, "#3e2731") + flame(144, 14, 26))
    return "".join(s)


def brine_urchin_bloom():
    s = [shadow(128, 92)]
    for k in range(16):
        a = k / 16 * math.tau
        r1, r2 = 30, 104 if k % 2 == 0 else 80
        x1, y1 = 128 + math.cos(a) * r1, 140 + math.sin(a) * r1 * 0.9
        x2, y2 = 128 + math.cos(a) * r2, 140 + math.sin(a) * r2 * 0.9
        nx, ny = -math.sin(a) * 14, math.cos(a) * 14
        s.append(p(f"M{x1 + nx:.1f} {y1 + ny:.1f} L{x2:.1f} {y2:.1f} L{x1 - nx:.1f} {y1 - ny:.1f}z",
                   "#ffffff" if k % 2 == 0 else "#c0cbdc", 3))
    for k in range(10):
        a = k / 10 * math.tau + 0.3
        s.append(p(f"M{128 + math.cos(a) * 26:.1f} {140 + math.sin(a) * 24:.1f} L{128 + math.cos(a) * 54:.1f} {140 + math.sin(a) * 50:.1f}",
                   "none", 4, "#5a6988"))
    s.append(e(128, 140, 30, 28, "#c0cbdc", 4) + e(120, 132, 10, 8, "#ffffff", 0))
    return "".join(s)


def thunder_hive():
    s = [shadow(128, 70)]
    s.append(p("M0 30 q60 -10 120 6 q60 14 136 -6", "none", 16, INK) + p("M0 30 q60 -10 120 6 q60 14 136 -6", "none", 11, "#3e2731"))
    s.append(p("M128 34 l0 22", "none", 6, "#3e2731"))
    rows = [(60, 30), (84, 52), (112, 68), (142, 76), (172, 72), (200, 58), (222, 36)]
    s.append(p("M128 50 q86 30 74 120 q-8 60 -74 64 q-66 -4 -74 -64 q-12 -90 74 -120z", "#feae34", 5))
    for y, hw in rows:
        s.append(p(f"M{128 - hw} {y} q{hw} 14 {hw * 2} 0", "none", 4, "#f77622"))
    s.append(e(128, 176, 14, 12, INK, 2))
    for x, y, k in [(30, 120, 2.0), (214, 160, 1.6), (60, 210, 1.4), (230, 90, 1.2)]:
        s.append(bolt(x, y, k))
    for x, y in [(40, 70), (210, 120), (100, 220)]:
        s.append(e(x, y, 8, 6, "#fee761", 2) + p(f"M{x - 6} {y - 6} q-6 -8 2 -10 M{x + 4} {y - 6} q4 -10 10 -4", "#ffffff", 1.5))
    return "".join(s)


def bellows_golem():
    s = [shadow(128, 96)]
    for x in (92, 164):
        s.append(f'<rect x="{x - 20}" y="190" width="40" height="52" rx="8" fill="#3a4466" stroke="{INK}" stroke-width="4"/>')
    s.append(p("M58 96 l140 0 l14 70 q-10 34 -84 34 q-74 0 -84 -34z", "#5a6988", 5))
    for sg in (-1, 1):
        x = 128 + sg * 92
        s.append(f'<rect x="{x - 22}" y="86" width="44" height="40" rx="10" fill="#3a4466" stroke="{INK}" stroke-width="4"/>')
        s.append(f'<rect x="{x - 18}" y="126" width="36" height="66" rx="10" fill="#5a6988" stroke="{INK}" stroke-width="4"/>')
        s.append(e(x, 204, 22, 16, "#3a4466", 4))
        s.append(p(f"M{128 + sg * 30} 90 l{sg * 26} -38 l{sg * 10} 30z", "#3a4466", 3))
    s.append(e(128, 140, 28, 28, "#f77622", 4) + e(128, 140, 14, 14, "#fee761", 0))
    s.append(f'<rect x="102" y="46" width="52" height="48" rx="10" fill="#3a4466" stroke="{INK}" stroke-width="4"/>')
    s.append(eye(116, 68, 5, "#feae34") + eye(140, 68, 5, "#feae34"))
    return "".join(s)


def frost_flan_colossus():
    s = [shadow(128, 100)]
    s.append(p("M40 236 l18 -170 q70 -20 140 0 l18 170 q-88 20 -176 0z", "#f77622", 5))
    s.append(p("M150 70 q30 4 48 0 l18 166 q-30 8 -50 8z", "#be4a2f", 0))
    s.append(p("M58 66 q70 -22 140 0 q4 34 -10 30 q-6 30 -18 0 q-10 40 -26 0 q-14 34 -26 -2 q-14 44 -28 0 q-12 30 -24 2 q-14 6 -8 -30z",
               "#ffffff", 4))
    s.append(e(128, 62, 70, 16, "#ffffff", 4))
    for x, y in [(70, 140), (186, 160), (110, 200)]:
        s.append(p(f"M{x} {y} l0 -14 M{x - 7} {y - 7} l14 0 M{x - 5} {y - 12} l10 10 M{x + 5} {y - 12} l-10 10", "none", 2, "#2ce8f5"))
    s.append(p("M40 236 q-10 -20 6 -24 M216 236 q10 -20 -6 -24", "none", 4, "#c0cbdc"))
    return "".join(s)


def meringue_wyrm():
    s = [shadow(128, 90)]
    d = "M60 236 q-50 -20 -20 -60 q30 -36 90 -20 q70 18 90 -24 q14 -40 -30 -50"
    s.append(p(d, "none", 46, INK) + p(d, "none", 40, "#ffffff") + p(d, "none", 10, "#e8b796", extra='stroke-opacity="0.8"'))
    s.append(p("M60 236 q40 6 70 -10", "none", 30, INK) + p("M60 236 q40 6 70 -10", "none", 24, "#ffffff"))
    s.append(p("M120 54 q50 -40 100 -6 q12 14 -4 24 q-40 18 -90 10 q-20 -8 -6 -28z", "#ffffff", 5))
    s.append(p("M150 48 q-20 -30 -10 -46 q14 14 22 40 M186 40 q10 -30 34 -36 q-8 22 -20 42", "#f77622", 3))
    s.append(p("M120 70 q-20 6 -30 -4 M112 60 q-18 -10 -24 -26", "none", 4, "#e8b796"))
    s.append(eye(184, 52, 6))
    s.append(p("M226 78 q8 10 2 22", "none", 3))
    return "".join(s)


BOSSES = [  # id, tên, cỡ px, hoạt ảnh chính
    ("molten_blast_cherry", "Molten Blast Cherry", 256, "thở · lăn · lấy đà · đập · ném bom · gục · nổ"),
    ("abyssal_squid", "Abyssal Squid", 256, "thở · quẫy · vươn xúc tu · ghim · phun mực · gục · chìm"),
    ("storm_bull", "Storm Bull", 256, "thở · đi · cào đất · húc lao · sét · choáng · ngã"),
    ("roaring_magma_bull", "Roaring Magma Bull", 256, "thở · đi · gầm · húc lửa · dậm · choáng · ngã"),
    ("ice_cream_bear", "Ice Cream Bear", 256, "thở · đi · vả · ném viên kem · dậm · gục · tan chảy"),
    ("cloud_whale", "Cloud Whale", 256, "bơi · lặn mây · phun nước · quẫy đuôi · gió · gục · tan"),
    ("hollow_gourmand", "Hollow Gourmand", 256, "lơ lửng · mở nắp · dao nĩa chém · nuốt · gọi món · gục · vỡ"),
    ("rocket_gourd", "Rocket Gourd", 192, "thở · đi · bắn tên lửa · bay nhảy · gục · nổ"),
    ("brine_urchin_bloom", "Brine Urchin Bloom", 192, "thở · khép · bung gai · xoay · gục · héo"),
    ("thunder_hive", "Thunder Hive", 192, "đung đưa · ong bay ra · xích sét · rung · rơi · vỡ"),
    ("bellows_golem", "Bellows Golem", 192, "thở · đi · đấm · thổi bễ · quá nhiệt · gục · sụp"),
    ("frost_flan_colossus", "Frost Flan Colossus", 192, "rung rinh · trượt · đông cứng · dậm · gục · tan"),
    ("meringue_wyrm", "Meringue Wyrm", 192, "uốn · trườn · thổi gió · quất · cuộn · gục · tan"),
]


def chef48():
    return (f'<ellipse cx="24" cy="46" rx="11" ry="3" fill="{INK}" fill-opacity="0.25"/>'
            f'<rect x="15" y="22" width="18" height="20" rx="4" fill="#ffffff" stroke="{INK}" stroke-width="1.5"/>'
            f'<circle cx="24" cy="16" r="7" fill="#e8b796" stroke="{INK}" stroke-width="1.5"/>'
            f'<path d="M15 12 q0 -10 9 -9 q9 -1 9 9 z" fill="#ffffff" stroke="{INK}" stroke-width="1.5"/>'
            f'<rect x="17" y="40" width="5" height="6" fill="#3a4466"/><rect x="26" y="40" width="5" height="6" fill="#3a4466"/>')


def sheet():
    cols, cw, ch = 5, 250, 300
    W, H = cols * cw + 20, 3 * ch + 70
    k = 0.8  # px sheet / px sprite
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="\'Times New Roman\', serif">',
         f'<rect width="{W}" height="{H}" fill="#f3f5f8"/>',
         '<text x="16" y="30" font-size="22" font-weight="bold" fill="#26324a">13 boss · phác cỡ thật so với đầu bếp 48px '
         '(boss chính 256px ≈ nửa màn hình, gác cổng 192px)</text>',
         '<text x="16" y="54" font-size="14" fill="#5d6f88">Giữ dáng và mặt như sprite cũ. Mỗi con ~7 hoạt ảnh × 8 khung, vẽ hướng nhìn thẳng.</text>']
    for i, (bid, name, px, anim) in enumerate(BOSSES):
        x0, y0 = 10 + (i % cols) * cw, 66 + (i // cols) * ch
        box = 256 * k
        sc = px / 256 * k
        s.append(f'<rect x="{x0 + 4}" y="{y0}" width="{cw - 8}" height="{ch - 8}" rx="8" fill="#e2e7ee"/>')
        s.append(f'<line x1="{x0 + 8}" y1="{y0 + 10 + box}" x2="{x0 + cw - 8}" y2="{y0 + 10 + box}" stroke="#9fb3cc"/>')
        bx = x0 + cw - 12 - 256 * sc
        s.append(f'<g transform="translate({bx:.1f} {y0 + 10 + box - 256 * sc:.1f}) scale({sc:.3f})">{globals()[bid]()}</g>')
        s.append(f'<g transform="translate({x0 + 10} {y0 + 10 + box - 48 * k:.1f}) scale({k})">{chef48()}</g>')
        s.append(f'<text x="{x0 + 14}" y="{y0 + box + 34}" font-size="15" font-weight="bold" fill="#26324a">{name} · {px}px</text>')
        s.append(f'<text x="{x0 + 14}" y="{y0 + box + 54}" font-size="10.5" fill="#5d6f88" textLength="{cw - 30}" lengthAdjust="spacingAndGlyphs">{anim}</text>')
    s.append("</svg>")
    return "".join(s)


if __name__ == "__main__":
    (OUT / "ref").mkdir(parents=True, exist_ok=True)
    (OUT / "all_bosses.svg").write_text(sheet(), encoding="utf-8")
    for bid, _, px, _ in BOSSES:
        (OUT / "ref" / f"{bid}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 256 256">{globals()[bid]()}</svg>',
            encoding="utf-8")
    print("ok", len(BOSSES))
