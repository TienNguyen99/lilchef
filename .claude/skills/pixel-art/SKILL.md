---
name: pixel-art
description: Draw Lilchef pixel art in code (sprites, icons, UI frames) with proper technique — hue-shifted ramps, top-left light, cel shading, selective outlines, clean clusters. Use before creating or redrawing any sprite, icon or UI texture in tools/gen_*.py. Never emoji, never AI-generated or downloaded art.
---

# Pixel art cho Lilchef (vẽ bằng code)

Mọi hình đều vẽ bằng Python + Pillow trong `tools/gen_sprites.py`, `tools/gen_icons.py`, `tools/gen_ui.py`.
Dùng thư viện `tools/pixel.py` (ramp, shade_ellipse, selout, dither, orphans, silhouette, preview).
Chạy riêng một sprite: `python tools/gen_sprites.py chili shroom`.

## Quy cách của dự án
- Quái trong bầy: 32x32, sheet 4x4 = 128x128. Hàng 0 idle, hàng 1 đi, hàng 2 gồng đòn (4 khung theo tiến độ), hàng 3 bị đánh (2 khung). Khai báo `walk`/`hurt`/`wind` trong `HordeManager.TYPES`.
- Icon UI: 16x16 lưới ký tự trong `gen_icons.py` (dùng PAL có sẵn). UI frame: vẽ 1x rồi phóng x3, 9-slice, cạnh/nền có hoa văn thì đặt `AXIS_STRETCH_MODE_TILE_FIT` và cho chu kỳ hoa văn chia hết vùng lặp.
- Màu viền chung `OUTLINE = (24, 16, 28)`: tím-đen, không dùng đen tuyền.
- Hình tô màu bằng modulate (orb, slot, tip) vẽ trắng/xám.

## Quy trình mỗi sprite
1. **Hình bóng trước.** Khối lớn, đọc được ở kích thước thật. Kiểm tra bằng `silhouette()`: phải nhận ra loài chỉ qua bóng đen (ớt cong, nấm mũ to, bắp dài…).
2. **Dải màu**: `ramp(base)` cho mỗi vật liệu, 5 bậc. Tối đa ~3 ramp mỗi sprite + viền + mắt trắng.
   - Bóng lệch về xanh/tím, sáng lệch về vàng/cam. Không đen tuyền, không trắng tinh.
   - Bão hoà cao ở giữa, giảm ở hai đầu.
3. **Ánh sáng trên-trái** cố định cho toàn game. Dùng `shade_ellipse` cho khối tròn. Cel shading 3–4 bậc rõ ràng.
   - Cấm **pillow shading** (tô tối dần đều từ mép vào tâm), vì nhìn phẳng và bẩn.
   - Có thể thêm một chút ánh phản xạ ở mép bóng sâu (dưới-phải).
4. **Chi tiết đặc trưng**: mắt (2–3 px trắng + 1–2 px đồng tử), miệng, chấm, lá. Đặt sau khi tô khối.
5. **Viền chọn lọc** `selout()`: viền tối phía bóng, viền pha màu khối phía sáng. Đường nội bộ giữa hai mảng dùng màu của mảng nằm trước.
6. **Dọn cụm**: chạy `orphans()`, xoá hoặc gộp pixel lẻ. Tránh:
   - **banding**: các dải màu song song cùng bậc chạy theo mép;
   - **jaggies**: đường chéo bậc thang không đều, đường chéo nên đi 1-1, 2-1, 3-1 đều đặn.
7. **Khử răng cưa (AA)**: sprite ≤32 px chỉ dùng AA 1px rất ít ở đường cong lớn. Không AA viền ngoài.
8. **Dither**: chỉ cho nền rộng hoặc hiệu ứng cũ kỹ, Bayer 4x4. Không dither trên sprite nhân vật nhỏ.
9. **Hoạt ảnh**: đổi khối lớn (nhún, nghiêng, phồng) thay vì nhiều pixel lẻ. Giữ thể tích khi nén/giãn. Khung gồng đòn phải đọc rõ "sắp đánh": đổi màu ấm/sáng dần, thêm hạt.
10. **Xem trước** `preview(frames, path, 8)` trên nền tối, rồi chụp trong game (`--capture`) để xem ở kích thước thật.

## Checklist trước khi commit
- [ ] Bóng đen nhận ra được loài / icon
- [ ] Ramp có lệch sắc, không đen/trắng tinh, ≤3 ramp
- [ ] Sáng trên-trái nhất quán, không pillow
- [ ] Viền chọn lọc, không pixel lẻ, không banding
- [ ] Đọc rõ ở kích thước thật trong game (chụp màn hình)
