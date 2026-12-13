"""Khối lát (sprite stack) cho các vật trong làng: dựng voxel bằng code rồi xuất dải lát
assets/world/stacks/<tên>_slices.png (lát mặt đất bên trái, mỗi lát nhìn từ trên xuống, phía trước = +y = xuống ảnh).

Quy ước chung (để cả làng đồng bộ):
- 1 voxel = 0.036 m (bằng pixel sprite). Mỗi vật liệu 2 tông + 1 tông mép tối, không nhiễu từng voxel.
- Sáng / tối, viền tối do scripts/world/voxel_stack.gd tô lúc chạy, không vẽ bóng vào màu.
- Thứ hai số in ra là số lát: điền vào thuộc tính slices của node.

    python tools/build_stacks.py            # tất cả
    python tools/build_stacks.py pot gate   # vài vật
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path.home() / ".claude/skills/sprite-stacking/scripts"))
from articulate import VoxelVolume  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "assets/world/stacks"

# bảng màu chung của làng
STONE = [(134, 141, 141), (116, 122, 124)]
STONE_TOP = (146, 152, 150)
MORTAR = (54, 49, 64)
WOOD = [(138, 84, 73), (116, 66, 66)]
WOOD_LT = (161, 108, 81)
WOOD_DK = (72, 38, 53)
BARK = [(96, 62, 52), (80, 50, 46)]
ROPE = (200, 162, 113)
IRON = (79, 72, 87)
IRON_LT = (120, 116, 128)
STEEL = (176, 184, 190)
PAPER = (226, 214, 180)
INK = (72, 38, 53)
CLOTH = [(178, 58, 52), (146, 40, 44)]
GOLD = (232, 182, 72)
GLOW = (255, 214, 120)
LEAF = [(92, 148, 64), (72, 124, 56), (56, 100, 52)]
LEAF_HI = (128, 176, 78)
SOUP = (88, 170, 150)
EMBER = (242, 120, 52)


def ring(v, cx, cy, r, z0, z1, col_fn, r_in=0.0):
    for z in range(z0, z1 + 1):
        for y in range(v.L):
            for x in range(v.W):
                d = math.hypot(x - cx, y - cy)
                if r_in <= d <= r:
                    c = col_fn(x, y, z, math.atan2(y - cy, x - cx))
                    if c is not None:
                        v.set(x, y, z, c)


def stone_courses(n, course_h):
    def f(x, y, z, a):
        course = z // course_h
        t = (a / (2 * math.pi) + 0.5) * n + course * 0.5
        if z % course_h == course_h - 1 or t - int(t) < 0.1:
            return MORTAR
        return STONE[(int(t) + course) % 2]
    return f


def log_x(v, x0, x1, cy, cz, r):
    """Khúc gỗ nằm theo trục x: vỏ 2 tông theo dải dọc, hai đầu lõi sáng có vòng tuổi."""
    for x in range(x0, x1 + 1):
        for y in range(v.L):
            for z in range(v.H):
                d = math.hypot(y - cy, z - cz)
                if d > r:
                    continue
                if x in (x0, x1):
                    c = WOOD_LT if int(d) % 3 else WOOD[0]
                else:
                    c = BARK[int((math.atan2(z - cz, y - cy) + 4) * 2.2) % 2]
                v.set(x, y, z, c)


def post(v, x, y, z0, z1, w=3, col=None):
    v.box(x, x + w - 1, y, y + w - 1, z0, z1, col or WOOD[0])


# ---------------------------------------------------------------- vật


def pot():
    """Nồi làng: vạc gang trên vòng đá bếp, củi cháy, nước dùng xanh ngọc."""
    v = VoxelVolume(46, 46, 30)
    c = 22.5
    ring(v, c, c, 21, 0, 4, stone_courses(18, 5), r_in=15)
    v.cyl_z(c, c, 15, 0, 1, (60, 46, 50))
    for i in range(5):   # củi hướng tâm
        a = i * 2 * math.pi / 5 + 0.3
        for t in range(4, 15):
            x, y = c + math.cos(a) * t, c + math.sin(a) * t
            for dz in (2, 3):
                v.set(x, y, dz, BARK[t % 2])
    for (x, y) in ((20, 20), (25, 21), (22, 25), (19, 24), (24, 18)):
        v.box(x, x + 1, y, y + 1, 3, 5, EMBER, emissive=True)
    # thân vạc: cầu dẹt, đai sắt, miệng loe
    for z in range(5, 25):
        zz = (z - 13) / 10.5
        r = 14.5 * math.sqrt(max(0.0, 1 - zz * zz)) if z < 22 else 12.5
        r = max(r, 6)
        col = IRON_LT if z in (17, 18) else IRON
        v.cyl_z(c, c, r, z, z, col)
    v.cyl_z(c, c, 13.5, 23, 24, IRON_LT)
    v.cyl_z(c, c, 11.5, 22, 24, None, fill=False)
    v.cyl_z(c, c, 11.5, 22, 22, SOUP)
    for (x, y) in ((19, 21), (20, 21), (26, 25), (24, 19)):
        v.set(x, y, 22, (160, 220, 200))
    v.box(6, 8, 21, 23, 18, 21, IRON_LT)   # quai
    v.box(37, 39, 21, 23, 18, 21, IRON_LT)
    return v


def bench():
    """Ghế gỗ: nửa khúc gỗ mặt phẳng trên hai gốc kê."""
    v = VoxelVolume(44, 12, 14)
    for sx in (5, 33):
        v.box(sx, sx + 5, 3, 8, 0, 5, BARK[0])
        v.box(sx, sx + 5, 3, 8, 5, 5, WOOD_LT)
    log_x(v, 1, 42, 5.5, 8.5, 4.6)
    v.box(1, 42, 1, 10, 11, 13, None, fill=False)
    v.box(2, 41, 2, 9, 10, 10, WOOD_LT)
    return v


def lantern():
    """Cột đèn gỗ: cánh tay chìa ra, lồng đèn sắt kính vàng."""
    v = VoxelVolume(22, 10, 58)
    post(v, 3, 3, 0, 52, 4, WOOD[1])
    v.box(1, 8, 1, 8, 0, 2, STONE[1])     # chân đá
    v.box(3, 17, 4, 5, 50, 52, WOOD[0])   # tay
    v.box(14, 15, 4, 5, 46, 49, ROPE)     # móc
    v.box(11, 18, 1, 8, 44, 45, IRON)     # nắp
    v.box(12, 17, 2, 7, 36, 43, GLOW, emissive=True)
    for x in (11, 18):
        for y in (1, 8):
            v.box(x, x, y, y, 35, 44, IRON)
    v.box(11, 18, 1, 8, 34, 35, IRON)
    return v


def board():
    """Bảng đơn hàng: tấm ván trên hai cột, mái ván nhỏ che, giấy ghim."""
    v = VoxelVolume(44, 12, 52)
    for x in (3, 38):
        post(v, x, 5, 0, 46)
    v.box(2, 41, 6, 7, 16, 40, WOOD[0])
    for z in range(16, 41):
        if z % 6 == 0:
            v.box(2, 41, 6, 7, z, z, WOOD[1])   # mạch ván
    for (x0, z0, w, h) in ((6, 30, 8, 8), (17, 32, 9, 7), (29, 29, 8, 9), (9, 19, 9, 8), (23, 20, 8, 7)):
        v.box(x0, x0 + w - 1, 8, 8, z0, z0 + h - 1, PAPER)
        for zz in range(z0 + 2, z0 + h - 1, 2):
            v.box(x0 + 1, x0 + w - 3, 8, 8, zz, zz, INK)
        v.set(x0 + w // 2, 9, z0 + h - 1, CLOTH[0])   # đinh ghim
    v.box(0, 43, 3, 10, 47, 48, WOOD[1])   # mái ván
    v.box(0, 43, 5, 8, 49, 49, WOOD_DK)
    return v


def rack():
    """Giá vũ khí: khung gỗ, thanh ngang, kiếm / giáo / đao dựng nghiêng."""
    v = VoxelVolume(46, 12, 52)
    for x in (2, 41):
        post(v, x, 4, 0, 38)
    v.box(2, 43, 4, 6, 30, 32, WOOD[1])
    v.box(2, 43, 3, 8, 6, 8, WOOD[1])
    # giáo
    v.box(11, 12, 6, 7, 3, 47, WOOD_LT)
    v.box(10, 13, 6, 7, 44, 49, STEEL)
    v.box(11, 12, 6, 7, 50, 51, STEEL)
    # kiếm
    v.box(21, 22, 6, 7, 9, 41, STEEL)
    v.box(18, 25, 6, 7, 9, 10, GOLD)
    v.box(21, 22, 6, 7, 3, 8, WOOD_DK)
    # đao bản to
    v.box(30, 33, 6, 7, 12, 40, STEEL)
    v.box(34, 34, 6, 7, 30, 40, STEEL)
    v.box(29, 35, 6, 7, 11, 11, GOLD)
    v.box(31, 32, 6, 7, 3, 10, WOOD_DK)
    return v


def gate():
    """Cổng làng bộ lạc: hai cột gỗ tròn đầu vót, xà kép buộc dây, cờ treo giữa."""
    v = VoxelVolume(116, 16, 100)
    for cx in (16, 99):   # trùng hộp va chạm ±1.5 m của expedition_gate.tscn
        for z in range(0, 94):
            r = 5.5 if z < 88 else 5.5 - (z - 88) * 0.9
            v.cyl_z(cx, 8, r, z, z, BARK[(z // 7) % 2])
        v.cyl_z(cx, 8, 6.5, 60, 61, ROPE)
        v.cyl_z(cx, 8, 6.5, 75, 76, ROPE)
        v.cyl_z(cx, 8, 7.5, 0, 3, STONE[0])
    log_x(v, 4, 111, 8, 80, 4.2)
    log_x(v, 9, 106, 8, 70, 3.0)
    for cx in (40, 58, 76):   # dây buộc giữa hai xà
        v.box(cx, cx + 1, 5, 11, 70, 80, ROPE)
    # cờ vải đỏ treo dưới xà, mép răng cưa, hoạ tiết vàng
    for x in range(46, 70):
        bottom = 44 + (3 if (x // 3) % 2 else 0)
        for z in range(bottom, 67):
            col = CLOTH[0] if (x - 46) % 12 < 11 else CLOTH[1]
            if 52 <= z <= 60 and abs(x - 57.5) + abs(z - 56) < 6:
                col = GOLD
            v.box(x, x, 8, 9, z, z, col)
    return v


def sign():
    """Biển chỉ đường: cột gỗ, hai tấm mũi tên chỉ hai hướng."""
    v = VoxelVolume(34, 24, 50)
    post(v, 15, 10, 0, 46, 4)
    for (z, d, yy) in ((36, 1, 11), (27, -1, 12)):
        for x in range(0, 34):
            dx = (x - 17) * d
            if -12 <= dx <= 15:
                half = 3 if dx < 11 else 3 - (dx - 11)
                if half >= 0:
                    v.box(x, x, yy, yy + 1, z - half, z + half, WOOD_LT if dx < 13 else WOOD[0])
        v.box(10, 22, yy + 2, yy + 2, z, z, INK)
    return v


def banner():
    """Cờ làng: sào cao, vải đỏ đuôi én, hoạ tiết vàng."""
    v = VoxelVolume(24, 8, 76)
    post(v, 2, 3, 0, 72, 3, WOOD[1])
    v.box(1, 5, 2, 6, 73, 75, GOLD)
    for x in range(5, 23):
        for z in range(38, 70):
            if z < 46 and abs(x - 14) < (46 - z):   # đuôi én
                continue
            col = CLOTH[0] if (x // 3) % 2 == 0 else CLOTH[1]
            if 54 <= z <= 62 and 10 <= x <= 18:
                col = GOLD if (x + z) % 2 == 0 or abs(x - 14) < 2 else col
            v.box(x, x, 3, 4, z, z, col)
    return v


def oak():
    """Cây cổ thụ giữa làng: thân to rễ loe, tán là cụm khối lá tròn 3 tông, có lỗ hở."""
    W, H = 84, 96
    v = VoxelVolume(W, W, H)
    c = W / 2
    for z in range(0, 46):
        r = 6.5 + max(0, 6 - z) * 1.3
        for y in range(W):
            for x in range(W):
                d = math.hypot(x - c, y - c)
                if d <= r:
                    a = math.atan2(y - c, x - c)
                    v.set(x, y, z, BARK[int((a + 4) * 3) % 2])
    # cành chính
    for (dx, dy, dz) in ((14, 4, 20), (-12, 8, 18), (2, -14, 22)):
        v.tube((c, c, 34), (c + dx, c + dy, 34 + dz), 2.6, BARK[0])
    rng = np.random.default_rng(7)
    blobs = [(c, c, 66, 24)] + [
        (c + math.cos(a) * 20, c + math.sin(a) * 20, 58 + rng.uniform(-4, 6), 15 + rng.uniform(0, 4))
        for a in np.linspace(0, 2 * math.pi, 7, endpoint=False)
    ] + [(c + 6, c - 4, 82, 13)]
    zz, yy, xx = np.mgrid[0:H, 0:W, 0:W]
    for i, (bx, by, bz, r) in enumerate(blobs):
        d = np.sqrt((xx - bx) ** 2 + (yy - by) ** 2 + ((zz - bz) * 1.15) ** 2)
        m = d <= r
        base = np.array(LEAF[i % 2], dtype=np.uint8)
        v.occ |= m
        v.rgb[m] = base
        # mặt trên mỗi cụm sáng hơn, đáy cụm tối: cụm lá đọc rõ từng khối
        top = m & (zz > bz + r * 0.45)
        v.rgb[top] = LEAF_HI
        bot = m & (zz < bz - r * 0.35)
        v.rgb[bot] = LEAF[2]
    return v


def _leaf_blobs(v, blobs, W, H):
    zz, yy, xx = np.mgrid[0:H, 0:W, 0:W]
    for i, (bx, by, bz, r) in enumerate(blobs):
        d = np.sqrt((xx - bx) ** 2 + (yy - by) ** 2 + ((zz - bz) * 1.15) ** 2)
        m = d <= r
        v.occ |= m
        v.rgb[m] = np.array(LEAF[i % 2], dtype=np.uint8)
        v.rgb[m & (zz > bz + r * 0.45)] = LEAF_HI
        v.rgb[m & (zz < bz - r * 0.35)] = LEAF[2]


def oak_small():
    """Cây nhỏ cho rừng fill: thân ngắn, tán 5 cụm."""
    W, H = 56, 64
    v = VoxelVolume(W, W, H)
    c = W / 2
    for z in range(0, 28):
        r = 4.2 + max(0, 4 - z) * 1.0
        for y in range(W):
            for x in range(W):
                if math.hypot(x - c, y - c) <= r:
                    v.set(x, y, z, BARK[int((math.atan2(y - c, x - c) + 4) * 3) % 2])
    rng = np.random.default_rng(11)
    blobs = [(c, c, 44, 16)] + [
        (c + math.cos(a) * 13, c + math.sin(a) * 13, 38 + rng.uniform(-3, 4), 10 + rng.uniform(0, 3))
        for a in np.linspace(0.4, 2 * math.pi + 0.4, 5, endpoint=False)]
    _leaf_blobs(v, blobs, W, H)
    return v


def bush():
    """Bụi thấp 3 cụm lá, ngồi sát đất."""
    W, H = 30, 20
    v = VoxelVolume(W, W, H)
    _leaf_blobs(v, [(15, 15, 8, 9), (9, 17, 6, 6.5), (21, 12, 6, 6.5)], W, H)
    return v


def rock():
    """Tảng đá tròn dẹt: mặt trên sáng, đáy tối, hai tông lệch nhau theo vệt."""
    W, H = 22, 12
    v = VoxelVolume(W, W, H)
    zz, yy, xx = np.mgrid[0:H, 0:W, 0:W]
    d = np.sqrt(((xx - 11) / 10.0) ** 2 + ((yy - 11) / 8.5) ** 2 + (zz / 9.0) ** 2)
    m = d <= 1.0
    v.occ |= m
    v.rgb[m] = np.array(STONE[0], dtype=np.uint8)
    v.rgb[m & (((xx + zz) // 4) % 2 == 1)] = STONE[1]
    v.rgb[m & (zz >= 6)] = STONE_TOP
    return v


MODELS = {"oak_small": oak_small, "bush": bush, "rock": rock, "pot": pot, "bench": bench, "lantern": lantern, "board": board, "rack": rack,
          "gate": gate, "sign": sign, "banner": banner, "oak": oak}



# ---------------------------------------------------------------- đợt 2: trạm (ghép từ đồ vật, thời bộ lạc chưa có nhà)

CLAY = [(196, 110, 72), (170, 88, 60)]
SACK = [(222, 200, 160), (196, 172, 132)]
HAY = [(232, 196, 96), (206, 166, 70)]
COAL = [(52, 50, 66), (38, 36, 50)]
WATER_C = (80, 160, 210)
PUMPKIN = [(232, 120, 44), (206, 96, 36)]
APPLE = (196, 48, 52)
GREEN = [(92, 160, 72), (70, 132, 60)]
FIRE = (255, 170, 60)


def barrel(v, cx, cy, z0, r=6, h=13):
    for z in range(z0, z0 + h):
        t = (z - z0) / (h - 1)
        rr = r - 1.2 * (2 * t - 1) ** 2   # bụng phình
        col = IRON if (z - z0) in (2, h - 3) else WOOD[(z // 2) % 2 if False else 0]
        v.cyl_z(cx, cy, rr, z, z, col)
    v.cyl_z(cx, cy, r - 1.5, z0 + h - 1, z0 + h - 1, WOOD_LT)


def sack(v, cx, cy, z0, r=5, h=9, tone=0):
    for z in range(z0, z0 + h):
        t = (z - z0) / h
        rr = r * (1 - max(0.0, t - 0.55) * 1.6)
        v.cyl_z(cx, cy, max(rr, 1.5), z, z, SACK[tone])
    v.box(cx - 1, cx, cy - 1, cy, z0 + h, z0 + h + 1, ROPE)


def crate(v, x0, y0, z0, s=10):
    v.box(x0, x0 + s - 1, y0, y0 + s - 1, z0, z0 + s - 1, WOOD[0])
    for e in (0, s - 1):
        v.box(x0 + e, x0 + e, y0, y0 + s - 1, z0, z0 + s - 1, WOOD_DK)
        v.box(x0, x0 + s - 1, y0 + e, y0 + e, z0, z0 + s - 1, WOOD_DK)
    v.box(x0 + 1, x0 + s - 2, y0 + 1, y0 + s - 2, z0 + s - 1, z0 + s - 1, WOOD_LT)


def jar(v, cx, cy, z0, r=5, h=12, tone=0):
    for z in range(z0, z0 + h):
        t = (z - z0) / (h - 1)
        rr = r * (0.7 + 0.5 * math.sin(math.pi * min(t * 1.25, 1.0))) if t < 0.85 else r * 0.55
        v.cyl_z(cx, cy, rr, z, z, CLAY[tone])
    v.cyl_z(cx, cy, r * 0.35, z0 + h - 1, z0 + h - 1, WOOD_DK)


def woodpile(v, x0, x1, y0, rows=3, r=3.2):
    for row in range(rows):
        n = rows - row
        for i in range(n):
            cy = y0 + r + i * 2 * r + row * r
            log_x(v, x0, x1, cy, r + row * 2 * r * 0.86, r)


def basket(v, cx, cy, z0, r, fill, h=6):
    v.cyl_z(cx, cy, r, z0, z0 + h - 1, ROPE)
    v.cyl_z(cx, cy, r, z0 + 2, z0 + 2, WOOD[0])
    for y in range(int(cy - r), int(cy + r) + 1):
        for x in range(int(cx - r), int(cx + r) + 1):
            d = math.hypot(x - cx, y - cy)
            if d < r - 1:
                bump = int(2.5 * math.sqrt(max(0.0, 1 - (d / r) ** 2)))
                for z in range(z0 + h - 1, z0 + h + bump):
                    v.set(x, y, z, fill[(x // 2 + y // 2) % len(fill)])


def pumpkin(v, cx, cy, r=4):
    for z in range(0, int(r * 1.5)):
        t = z / (r * 1.5)
        rr = r * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + 0.6
        for y in range(int(cy - rr), int(cy + rr) + 1):
            for x in range(int(cx - rr), int(cx + rr) + 1):
                if math.hypot(x - cx, y - cy) <= rr:
                    a = math.atan2(y - cy, x - cx)
                    v.set(x, y, z, PUMPKIN[int((a + 4) * 1.6) % 2])
    v.box(cx, cx, cy, cy, int(r * 1.5), int(r * 1.5) + 1, GREEN[1])


S = 1.45   # cỡ trạm so với bản đầu (thêm voxel, không phóng pixel)


def k(x):
    return int(round(x * S))


def kitchen():
    """Bếp: lò đất nung vòm có ống khói, củi chất, vại sành, chậu rau thơm, ghế đẩu."""
    v = VoxelVolume(k(84), k(56), k(72))
    woodpile(v, k(2), k(22), k(14), rows=4, r=3.2 * S)
    v.box(k(26), k(58), k(16), k(46), 0, k(8), STONE[1])
    v.box(k(26), k(58), k(16), k(46), k(8), k(8), STONE_TOP)
    z0, z1 = k(9), k(34)
    for z in range(z0, z1):
        t = (z - z0) / (z1 - z0)
        v.cyl_z(k(42), k(31), k(15) * math.sqrt(max(0.0, 1 - t * t)), z, z, CLAY[(z // 5) % 2])
    v.box(k(36), k(48), k(44), k(47), k(9), k(20), (40, 26, 30))
    v.box(k(38), k(46), k(46), k(47), k(10), k(14), FIRE, emissive=True)
    v.box(k(39), k(45), k(26), k(33), k(30), k(52), CLAY[1])
    v.box(k(38), k(46), k(25), k(34), k(52), k(54), STONE[1])
    v.anchor = (k(42), k(29.5), k(55))   # miệng ống khói
    jar(v, k(64), k(44), 0, 6 * S, k(14))
    jar(v, k(74), k(38), 0, 4 * S, k(9), 1)
    for (cx, cy) in ((68, 22), (77, 27)):
        v.cyl_z(k(cx), k(cy), 4 * S, 0, k(5), CLAY[0])
        v.cyl_z(k(cx), k(cy), 3.5 * S, k(6), k(9), GREEN[(cx // 7) % 2])
    v.cyl_z(k(14), k(46), 4 * S, k(7), k(8), WOOD_LT)
    for (x, y) in ((12, 44), (16, 44), (12, 48), (16, 48)):
        v.box(k(x), k(x) + 1, k(y), k(y) + 1, 0, k(6), WOOD[1])
    return v


def pantry():
    """Kho: thùng gỗ, bao tải, kiện rơm, hòm, vại."""
    v = VoxelVolume(k(84), k(56), k(50))
    barrel(v, k(12), k(36), 0, 7 * S, k(16))
    barrel(v, k(24), k(44), 0, 6 * S, k(13))
    for (x0, z0) in ((40, 0), (54, 0), (47, 12)):
        X, Z = k(x0), k(z0)
        v.box(X, X + k(13), k(16), k(30), Z, Z + k(11), HAY[0])
        for f in (4, 8):
            v.box(X, X + k(13), k(16), k(30), Z + k(f), Z + k(f), HAY[1])
    sack(v, k(28), k(22), 0, 6 * S, k(12))
    sack(v, k(20), k(14), 0, 5 * S, k(10), 1)
    sack(v, k(36), k(40), 0, 5 * S, k(9))
    crate(v, k(56), k(36), 0, k(11))
    crate(v, k(68), k(40), 0, k(9))
    crate(v, k(58), k(38), k(11), k(8))
    jar(v, k(46), k(46), 0, 5 * S, k(12))
    return v


def forge():
    """Lò rèn: đe trên gốc cây, bếp than đá xếp, xô nước tôi, củi, đuốc."""
    v = VoxelVolume(k(84), k(56), k(66))
    v.box(k(4), k(30), k(10), k(34), 0, k(14), STONE[0])
    v.box(k(8), k(26), k(14), k(34), k(8), k(14), None, fill=False)
    v.box(k(8), k(26), k(14), k(30), k(8), k(9), COAL[0])
    for (x, y) in ((12, 18), (17, 22), (22, 19), (14, 25), (20, 27)):
        v.box(k(x), k(x) + 2, k(y), k(y) + 2, k(9), k(10), EMBER, emissive=True)
    v.box(k(4), k(30), k(10), k(34), k(14), k(14), STONE_TOP)
    # ống khói đá phía sau bếp
    v.box(k(10), k(22), k(10), k(18), k(14), k(44), STONE[1])
    v.box(k(9), k(23), k(9), k(19), k(44), k(46), STONE_TOP)
    v.anchor = (k(16), k(14), k(47))
    for z in range(0, k(12)):
        v.cyl_z(k(40), k(16), k(9) - z * 0.7, z, z, COAL[z % 2])
    v.cyl_z(k(52), k(40), 7 * S, 0, k(10), BARK[0])
    v.cyl_z(k(52), k(40), 6 * S, k(10), k(10), WOOD_LT)
    v.box(k(45), k(59), k(37), k(43), k(14), k(18), IRON)
    v.box(k(48), k(56), k(38), k(42), k(11), k(13), IRON)
    v.box(k(59), k(64), k(39), k(41), k(16), k(18), IRON)
    v.box(k(45), k(59), k(37), k(43), k(18), k(18), IRON_LT)
    v.cyl_z(k(34), k(46), 5 * S, 0, k(9), WOOD[0])
    v.cyl_z(k(34), k(46), 5.2 * S, k(3), k(3), IRON)
    v.cyl_z(k(34), k(46), 4 * S, k(9), k(9), WATER_C)
    woodpile(v, k(64), k(82), k(8), rows=3, r=3.2 * S)
    v.box(k(76), k(77) + 1, k(40), k(41) + 1, 0, k(30), WOOD[1])
    v.box(k(75), k(78) + 1, k(39), k(42) + 1, k(30), k(34), FIRE, emissive=True)
    return v


def market():
    """Chợ: sạp gỗ có mái vải sọc, giỏ táo + rau, xe đẩy, bí ngô, cờ chợ."""
    v = VoxelVolume(k(84), k(56), k(70))
    for (x, y) in ((6, 12), (54, 12), (6, 34), (54, 34)):
        post(v, k(x), k(y), 0, k(46) if y == 12 else k(40), 4)
    v.box(k(6), k(56), k(12), k(36), k(18), k(20), WOOD[0])
    v.box(k(6), k(56), k(12), k(36), k(20), k(20), WOOD_LT)
    for y in range(k(8), k(42)):
        z = k(48) - (y - k(8)) * 0.28
        for x in range(k(4), k(59)):
            v.set(x, y, int(z), CLOTH[0] if (x // k(6)) % 2 == 0 else PAPER)
    basket(v, k(18), k(22), k(21), 6 * S, [APPLE, (220, 80, 70)])
    basket(v, k(34), k(26), k(21), 6 * S, GREEN + [(140, 190, 80)])
    basket(v, k(47), k(20), k(21), 5 * S, [PUMPKIN[0], (240, 170, 60)])
    v.box(k(62), k(80), k(30), k(44), k(8), k(9), WOOD[0])
    v.box(k(62), k(80), k(30), k(30), k(9), k(13), WOOD[1])
    v.box(k(62), k(80), k(44), k(44), k(9), k(13), WOOD[1])
    v.cyl_x(k(28), k(6), 5.5 * S, k(69), k(70), WOOD_DK)
    v.cyl_x(k(46), k(6), 5.5 * S, k(69), k(70), WOOD_DK)
    for (x, y) in ((66, 34), (72, 38), (76, 34)):
        v.box(k(x), k(x + 3), k(y), k(y + 3), k(10), k(13), GREEN[(x // 6) % 2])
    for (x, y, r) in ((14, 46, 4), (24, 50, 5), (33, 46, 3.5)):
        pumpkin(v, k(x), k(y), r * S)
    post(v, k(74), k(8), 0, k(66), 3, WOOD[1])
    for x in range(k(64), k(74)):
        for z in range(k(46), k(64)):
            if z < k(50) and abs(x - k(69)) < k(50) - z:
                continue
            v.box(x, x, k(8), k(8) + 1, z, z, CLOTH[(x // 4) % 2])
    return v


def herb_rack():
    """Giàn phơi thảo dược: khung gỗ, các bó lá treo."""
    v = VoxelVolume(36, 8, 44)
    post(v, 1, 3, 0, 40)
    post(v, 32, 3, 0, 40)
    v.box(1, 34, 3, 5, 38, 40, WOOD[1])
    for i, x in enumerate(range(6, 31, 6)):
        v.box(x, x, 4, 4, 32, 37, ROPE)
        v.box(x - 1, x + 1, 3, 5, 22, 31, GREEN[i % 2])
    return v


def table():
    """Bàn kê ván."""
    v = VoxelVolume(36, 22, 22)
    for (x, y) in ((3, 3), (30, 3), (3, 16), (30, 16)):
        v.box(x, x + 2, y, y + 2, 0, 17, WOOD[1])
    v.box(1, 34, 1, 20, 18, 20, WOOD[0])
    v.box(1, 34, 1, 20, 20, 20, WOOD_LT)
    jar(v, 10, 10, 21, 3, 6)
    return v


MODELS.update({"kitchen": kitchen, "pantry": pantry, "forge": forge, "market": market,
               "herb_rack": herb_rack, "table": table})

def export(name, v):
    vol = v.to_rgba_volume()
    zs, ys, xs = np.nonzero(v.occ)
    vol = vol[: zs.max() + 1, ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]
    strip = np.concatenate(list(vol), axis=1)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(strip).save(OUT / f"{name}_slices.png")
    msg = f"{name}_slices.png  slices={vol.shape[0]}  {vol.shape[2]}x{vol.shape[1]}"
    a = getattr(v, "anchor", None)
    if a:   # điểm khói: x, cao, z theo mét so với tâm đáy khối
        w, l = vol.shape[2], vol.shape[1]
        mx = (a[0] - xs.min() - w / 2) * 0.036
        mz = (a[1] - ys.min() - l / 2) * 0.036
        msg += f"  smoke=Vector3({mx:.2f}, {a[2] * 0.036:.2f}, {mz:.2f})"
    print(msg)


if __name__ == "__main__":
    for n in sys.argv[1:] or MODELS:
        export(n, MODELS[n]())
