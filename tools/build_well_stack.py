"""Giếng làng dạng sprite stack (fake 3D): dựng khối voxel rồi xuất dải lát (ground slice bên trái).

Bảng màu lấy từ bản PixelLab art_src/stack/well_views_raw.png (đá xám tím, gỗ nâu đỏ, ngói gỗ).
1 voxel = 0.036 m trong game (scripts/world/voxel_stack.gd dựng mesh từ dải lát).

    python tools/build_well_stack.py
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path.home() / ".claude/skills/sprite-stacking/scripts"))
from articulate import VoxelVolume  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/world/stacks"

STONE = [(134, 141, 141), (116, 122, 124)]
STONE_TOP = (146, 152, 150)
MORTAR = (54, 49, 64)
WATER = (34, 52, 66)
WATER_HI = (70, 98, 110)
WOOD = (116, 66, 66)
WOOD_LT = (138, 84, 73)
WOOD_DK = (72, 38, 53)
SHINGLE = [(185, 139, 103), (161, 108, 81)]
SHINGLE_EDGE = (95, 51, 60)
ROPE = (200, 162, 113)
IRON = (79, 72, 87)

W, L, H = 40, 40, 58
CX = CY = 19.5


def h(*a) -> float:
    return (math.sin(sum(v * k for v, k in zip(a, (12.9898, 78.233, 37.719)))) * 43758.5453) % 1.0


def build() -> VoxelVolume:
    """Mảng màu sạch: mỗi vật liệu 2 tông + 1 tông mép tối; sáng / tối theo mặt do VoxelStack tô."""
    v = VoxelVolume(W, L, H)
    # thành giếng: 3 hàng đá to so le, mạch vữa tối
    R, RI = 12.5, 9.0
    for z in range(0, 15):
        course = z // 5
        for y in range(L):
            for x in range(W):
                d = math.hypot(x - CX, y - CY)
                if not (RI <= d <= R):
                    continue
                ang = (math.atan2(y - CY, x - CX) / (2 * math.pi) + 0.5) * 14 + course * 0.5
                stone = int(ang)
                if z % 5 == 4 or ang - stone < 0.1:
                    col = MORTAR
                else:
                    col = STONE[(stone + course) % 2]
                v.set(x, y, z, col)
    # miệng giếng: vành đá phẳng sáng
    v.cyl_z(CX, CY, 13.2, 15, 16, STONE_TOP, r_in=8.5)
    v.cyl_z(CX, CY, 8.6, 10, 10, WATER)
    # hai cột gỗ vuông 3x3, chân cắm vào vành
    for px in (5, 32):
        v.box(px, px + 2, 18, 20, 13, 42, WOOD)
    # trục quay + tay quay
    v.box(3, 36, 19, 20, 34, 35, WOOD_DK)
    v.box(37, 37, 19, 20, 28, 35, WOOD_DK)
    v.box(37, 39, 19, 20, 28, 29, WOOD_LT)
    # dây (2 px) và thùng gỗ đai sắt
    v.box(19, 20, 19, 20, 27, 33, ROPE)
    v.cyl_z(CX, CY, 3.2, 20, 26, WOOD)
    v.cyl_z(CX, CY, 3.3, 23, 23, IRON)
    v.cyl_z(CX, CY, 2.2, 25, 26, None, fill=False)
    # mái ngói hai mái, nóc theo trục x, chìa ra 2 px mỗi đầu cột
    z = 43
    half = 13.5
    while half >= 1.0:
        row = (z - 43) // 2
        for y in range(L):
            dy = abs(y - CY)
            if half - 2.2 <= dy <= half:
                for x in range(2, W - 2):
                    col = SHINGLE[row % 2]
                    if (z - 43) % 2 == 0 and dy > half - 1.2:
                        col = SHINGLE_EDGE   # mép dưới hàng ngói
                    elif (x + row * 3) % 6 == 0:
                        col = SHINGLE_EDGE   # khe giữa hai tấm ngói, so le theo hàng
                    v.set(x, y, z, col)
        z += 1
        half -= 1.15
    v.box(2, W - 3, 19, 20, z, z, WOOD_DK)   # xà nóc
    return v


def main() -> None:
    v = build()
    vol = v.to_rgba_volume()
    zs, ys, xs = np.nonzero(v.occ)
    vol = vol[: zs.max() + 1, ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]
    # dải lát: ảnh lát z xếp ngang, mỗi lát nhìn từ trên xuống, +y (trước) hướng xuống ảnh
    strip = np.concatenate(list(vol), axis=1)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(strip).save(OUT / "well_slices.png")
    print("well_slices.png", vol.shape[2], "x", vol.shape[1], "x", vol.shape[0], "slices, voxels", int(v.occ.sum()))


if __name__ == "__main__":
    main()
