# Lilchef art style (chốt 2026-12-06)

**HD-2D kiểu Aurevale:** thế giới 3D dán texture pixel, nhân vật và quái là sprite 2D, thêm tilt-shift, bloom và chỉnh màu ấm.

## Thế giới
- **Công trình là khối 3D dán texture pixel:** nhà, cầu, vách đá, tường. Texture cùng mật độ với sprite.
- **Sprite 2D:** đầu bếp, quái, boss, NPC, đồ rơi, đồ vật nhỏ (giếng, đèn, thùng, cây, bụi). Billboard đứng chân trên đất qua `GroundSprite`.
- **Mật độ chung: 0.036 m / pixel** (bằng đầu bếp). Nhà ~84 px cao, giếng/đèn/nồi 48 px, bụi 32 px, đồ rơi 16 px.
- **Không phóng to ảnh.** Cần to hơn thì vẽ lại ở cỡ đó bằng PixelLab. Chạy `tools/audit_upscale.py` sau khi thêm art.
- Cỏ, lúa dày lay động; nước có bọt bờ và gợn sóng; hạt đom đóm, bụi, lá.

## Bảng màu và nét
- Một bảng màu cố định (Endesga 32, `assets/palette/lilchef.hex`), ít màu, đổ bóng phẳng 2 tông, khối đơn giản. PixelLab thô nhiều màu = "AI slop".
- Truyền `palette` / `max_colors` cho PixelLab lúc tạo, đừng chỉ snap màu sau.
- Prompt: "seen straight from the front ... NOT isometric", "flat 2-tone shading, simple chunky shapes".
- Mọi hình ảnh lấy từ PixelLab; script chỉ cắt, ghép, đổi màu theo bảng, đặt vào game.

## Nhân vật
- **Đầu bếp:** mũ trùm, mặt là khoảng tối, áo choàng khép kín, không tay. Mắt vàng ấm do code vẽ lên mặt tối (`scripts/fx/chef_eyes.gd`, đổi biểu cảm theo sự kiện). Áo choàng bay là code (`cloak.gd`), chỉ còn vạt dưới.
- **Quái thực vật / nguyên liệu nhỏ:** không mặt. **Quái hình thú:** giữ mắt. Hỏi trước khi thêm/bớt nét mặt.
- **Boss:** dáng người (đứng hai chân, có tay, khí chất), dựng từ chủ đề nguyên liệu; mặt dữ như sprite tinh anh. Boss chính 256 px, boss gác cổng 192 px. Vẽ to lại từ chính sprite cũ làm mẫu, không thiết kế lại.

## VFX
- Hiệu ứng là shader HD mượt: gradient mềm, phát sáng cộng (additive), bloom. Không pixel-snap (`px_m` mặc định 0).
- Dựng bằng node của engine trong `.tscn` (AnimationPlayer, GPUParticles3D, ShaderMaterial `.tres`), không tween bằng code.
- Không hitstop, không slow-motion.

## UI
- Khung, đường kẻ, ô kim cương: SVG (`tools/gen_hud_svg.py`). Icon: PixelLab, không emoji.
- Không dùng gam màu gỗ/nâu; dùng tông lạnh, trung tính.
- Ít chữ: icon + tooltip; mô tả ngắn.

## Còn lệch (cần sửa)
- UISkin cũ (hud_panel, panel_ornate, hud_slot) vẫn màu nâu/vàng.
- Một số ảnh tự vẽ còn sót: `assets/world/textures/hd2d/*`, `assets/fx/smoke_puff.png`.
