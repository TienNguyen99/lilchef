"""Thư viện vẽ pixel art bằng code cho Lilchef (dùng trong tools/gen_*.py).

Gói các kỹ thuật pixel art chuẩn (xem .claude/skills/pixel-art/SKILL.md):
- ramp(): dải màu 5 bậc có lệch sắc (bóng ngả xanh/tím, sáng ngả vàng/cam, bão hoà cao ở giữa)
- shade_disc / shade_ellipse: tô khối tròn theo hướng sáng trên-trái, cel shading 3-4 bậc, không "pillow"
- selout(): viền chọn lọc — viền tối ở phía bóng, viền ấm/nhạt hơn ở phía sáng
- dither(): Bayer 2x2/4x4 cho chuyển màu thô (dùng ít)
- orphans(): tìm pixel lẻ loi (nhiễu), silhouette(): kiểm tra hình bóng đen
"""
import colorsys
import math
from PIL import Image

OUTLINE = (24, 16, 28, 255)
BAYER2 = [[0, 2], [3, 1]]
BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def _hsv(c):
    return colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)


def _rgb(h, s, v, a=255):
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, max(0, min(1, s)), max(0, min(1, v)))
    return (int(r * 255), int(g * 255), int(b * 255), a)


def ramp(base, n=5, shift=0.06, spread=0.30):
    """Dải n màu từ tối -> sáng quanh màu gốc (ở giữa).
    shift: lệch sắc mỗi bậc (bóng quay về xanh/tím ~240°, sáng quay về vàng ~60°).
    Bão hoà: cao nhất ở giữa, giảm ở hai đầu; bóng không bao giờ đen tuyền, sáng không trắng tinh."""
    h, s, v = _hsv(base)
    out = []
    mid = (n - 1) / 2
    for i in range(n):
        k = (i - mid) / mid  # -1 (tối) .. 1 (sáng)
        # đẩy sắc về hướng mát (tối) hoặc ấm (sáng) theo đường ngắn nhất
        target = 0.667 if k < 0 else 0.15
        d = ((target - h + 0.5) % 1.0) - 0.5
        hh = h + d * min(1.0, abs(k) * shift * 4)
        vv = v + k * spread
        ss = s * (1.0 - 0.25 * abs(k)) + (0.08 if k < 0 else -0.12) * abs(k)
        vv = max(0.12, min(0.97, vv))
        out.append(_rgb(hh, ss, vv))
    return out


def blank(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), c)


def shade_ellipse(img, cx, cy, rx, ry, rmp, light=(-0.6, -0.8), bands=(0.55, 0.15, -0.35), rim=True):
    """Tô hình elip theo ánh sáng `light` (vector 2D chuẩn hoá, mặc định trên-trái).
    rmp = ramp 5 màu. Ngưỡng `bands` chia vùng: cao nhất -> rmp[3]/[4] (sáng), thấp -> rmp[1]/[0] (bóng).
    Không tô kiểu gối (pillow): độ sáng tính theo pháp tuyến cầu + hướng sáng, không theo khoảng cách tới tâm."""
    lx, ly = light
    ln = math.hypot(lx, ly)
    lx, ly = lx / ln, ly / ln
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            nx = (x + 0.5 - cx) / rx
            ny = (y + 0.5 - cy) / ry
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            nz = math.sqrt(max(0.0, 1.0 - d))
            # cầu: pháp tuyến (nx, ny, nz); ánh sáng chếch từ trên-trái-trước
            lum = nx * lx * 0.8 + ny * ly * 0.8 + nz * 0.55
            if lum > bands[0] + 0.25:
                c = rmp[4]
            elif lum > bands[0]:
                c = rmp[3]
            elif lum > bands[1]:
                c = rmp[2]
            elif lum > bands[2]:
                c = rmp[1]
            else:
                c = rmp[0]
            # ánh phản xạ mép dưới-phải (sáng nhẹ trở lại ở vùng bóng sâu)
            if rim and d > 0.78 and nx * lx + ny * ly < -0.6:
                c = rmp[1]
            put(img, x, y, c)


def shade_disc(img, cx, cy, r, rmp, **kw):
    shade_ellipse(img, cx, cy, r, r, rmp, **kw)


def selout(img, light=(-0.6, -0.8), dark=OUTLINE, light_mix=0.45):
    """Viền chọn lọc 1px: pixel trống cạnh khối màu thành viền.
    Phía bóng (ngược hướng sáng): màu viền tối `dark`. Phía sáng: pha `dark` với màu khối bên trong
    (viền ấm, mềm hơn) -> sprite đỡ "dán sticker", đọc rõ khối."""
    src = img.copy()
    w, h = src.size
    lx, ly = light
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] != 0:
                continue
            best = None
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    c = src.getpixel((nx, ny))
                    if c[3] > 0:
                        # (dx,dy) chỉ từ viền vào khối; viền nằm phía sáng khi hướng ra ngoài trùng hướng sáng
                        facing = (-dx) * lx + (-dy) * ly
                        if best is None or facing > best[0]:
                            best = (facing, c)
            if best is None:
                continue
            facing, inner = best
            if facing > 0.3:
                t = light_mix
                col = tuple(int(dark[i] * (1 - t) + inner[i] * t * 0.75) for i in range(3)) + (255,)
            else:
                col = dark
            img.putpixel((x, y), col)
    return img


def dither(img, x0, y0, x1, y1, c_a, c_b, t, matrix=BAYER4):
    """Chuyển màu c_a -> c_b bằng Bayer; t (0..1) = tỉ lệ c_b. Chỉ tô lên pixel đã có màu."""
    n = len(matrix)
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            if img.getpixel((x, y))[3] == 0:
                continue
            thr = (matrix[y % n][x % n] + 0.5) / (n * n)
            put(img, x, y, c_b if t > thr else c_a)


def orphans(img):
    """Danh sách pixel lẻ loi: khác màu với cả 4 hàng xóm và không phải viền — thường là nhiễu cần dọn."""
    out = []
    w, h = img.size
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = img.getpixel((x, y))
            if c[3] == 0 or c == OUTLINE:
                continue
            nb = [img.getpixel((x + dx, y + dy)) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if all(n != c for n in nb):
                out.append((x, y))
    return out


def silhouette(img):
    """Bản đen tuyền để kiểm tra hình bóng có đọc được không."""
    s = blank(*img.size)
    for y in range(img.height):
        for x in range(img.width):
            if img.getpixel((x, y))[3] > 0:
                s.putpixel((x, y), (0, 0, 0, 255))
    return s


def preview(frames, path, scale=8, bg=(52, 44, 58, 255)):
    """Ghép các khung hình phóng to (Nearest) lên nền tối để xem nhanh."""
    w, h = frames[0].size
    out = Image.new("RGBA", (len(frames) * (w + 2) * scale, h * scale), bg)
    for i, f in enumerate(frames):
        out.alpha_composite(f.resize((w * scale, h * scale), Image.NEAREST), (i * (w + 2) * scale, 0))
    out.save(path)


def clean(img, keep=()):
    """Dọn pixel lẻ: thay bằng màu xuất hiện nhiều nhất trong 4 hàng xóm (giữ viền và màu trong `keep`)."""
    for (x, y) in orphans(img):
        c = img.getpixel((x, y))
        if c in keep:
            continue
        nb = [img.getpixel((x + dx, y + dy)) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        nb = [n for n in nb if n[3] > 0 and n != OUTLINE]
        if nb:
            img.putpixel((x, y), max(set(nb), key=nb.count))
    return img
