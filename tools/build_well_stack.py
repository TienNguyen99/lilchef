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

STONE = [(123, 129, 129), (116, 122, 124), (134, 141, 141), (100, 100, 108)]
STONE_TOP = (174, 180, 175)
MORTAR = (54, 49, 64)
WATER = (34, 52, 66)
WATER_HI = (70, 98, 110)
WOOD = (116, 66, 66)
WOOD_LT = (138, 84, 73)
WOOD_DK = (72, 38, 53)
SHINGLE = [(161, 108, 81), (185, 139, 103), (138, 84, 73)]
SHINGLE_EDGE = (95, 51, 60)
ROPE = (200, 162, 113)
IRON = (79, 72, 87)

W, L, H = 40, 40, 58
CX = CY = 19.5


def h(*a) -> float:
    return (math.sin(sum(v * k for v, k in zip(a, (12.9898, 78.233, 37.719)))) * 43758.5453) % 1.0


def build() -> VoxelVolume:
    v = VoxelVolume(W, L, H)
    # thành giếng: các hàng đá so le, mạch vữa tối
    R, RI = 13.0, 9.0
    for z in range(0, 15):
        course = z // 4
        for y in range(L):
            for x in range(W):
                d = math.hypot(x - CX, y - CY)
                if not (RI <= d <= R):
                    continue
                ang = (math.atan2(y - CY, x - CX) / (2 * math.pi) + 0.5) * 22 + course * 0.5
                stone = int(ang)
                if z % 4 == 3 or ang - stone < 0.09:
                    col = MORTAR
                else:
                    col = STONE[int(h(stone, course) * 4)]
                v.set(x, y, z, col)
    # miệng giếng: vành đá phẳng sáng hơn
    for z in (15, 16):
        for y in range(L):
            for x in range(W):
                d = math.hypot(x - CX, y - CY)
                if 8.5 <= d <= 13.8:
                    ang = (math.atan2(y - CY, x - CX) / (2 * math.pi) + 0.5) * 16
                    col = MORTAR if ang - int(ang) < 0.1 and z == 16 else (STONE_TOP if z == 16 else STONE[2])
                    v.set(x, y, z, col)
    # mặt nước sâu bên trong
    v.cyl_z(CX, CY, 8.6, 9, 9, WATER)
    for (x, y) in ((16, 17), (17, 17), (22, 21), (23, 21)):
        v.set(x, y, 9, WATER_HI)
    # hai cột gỗ (vân gỗ dọc)
    for px in (3, 34):
        for z in range(13, 45):
            for x in range(px, px + 3):
                for y in range(18, 22):
                    v.set(x, y, z, WOOD_LT if x == px else (WOOD_DK if (y == 21 or (z + x) % 9 == 0) else WOOD))
    # trục quay ngang + tay quay
    v.cyl_x(CY, 35, 1.3, 2, 38, WOOD_DK)
    v.box(39, 39, 19, 20, 29, 35, WOOD)
    v.box(39, 39, 15, 19, 29, 30, WOOD_LT)
    # dây thừng (2 px, tránh nhấp nháy khi xoay) và thùng gỗ
    v.box(19, 20, 19, 20, 26, 34, ROPE)
    v.cyl_z(CX, CY, 3.4, 20, 25, WOOD)
    v.cyl_z(CX, CY, 2.4, 23, 25, None, fill=False)
    v.cyl_z(CX, CY, 3.5, 22, 22, IRON)
    v.cyl_z(CX, CY, 2.4, 23, 23, WATER)
    # mái ngói gỗ hai mái, nóc chạy theo trục x
    for z in range(44, 56):
        half = 17.5 - (z - 44) * 1.45
        if half < 1.0:
            break
        for y in range(L):
            dy = abs(y - CY)
            if not (half - 2.4 <= dy <= half):
                continue
            row = int((half - dy + (z - 44) * 1.45) / 2.2)
            for x in range(0, W):
                stag = (x + row * 2) // 4
                col = SHINGLE[int(h(stag, row, z // 2) * 3)]
                if (x + row * 2) % 4 == 0:
                    col = SHINGLE_EDGE
                if x in (0, W - 1) or dy > half - 0.6 and z == 44:
                    col = SHINGLE_EDGE
                v.set(x, y, z, col)
    v.box(0, W - 1, 19, 20, 55, 56, WOOD_DK)   # xà nóc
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
