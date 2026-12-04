# VFX, shader và hiệu ứng kỹ năng

Bản thiết kế (2026-12-04). Chưa làm code, cần duyệt. Animation nhân vật và quái (sprite sheet) đã có từ PixelLab. Tài liệu này lo phần còn thiếu: **shader, hạt, hiệu ứng đánh, hiệu ứng món, boss, chuyển cảnh và truyện**.

## 1. Luật chung

1. **Dùng node của engine trước.** Mỗi hiệu ứng là một cảnh `.tscn` trong `scenes/fx/`, gồm GPUParticles3D, AnimationPlayer và MeshInstance3D có shader. Code chỉ gọi `FX.play("ten", vi_tri)`, không dựng hiệu ứng bằng tween trong code.
2. **Khoá bảng màu.** Mọi shader hiệu ứng đi qua `pixel_fx.gdshaderinc`: lượng tử về bảng màu Endesga 32, không làm mượt, không chuyển màu mịn. Hiệu ứng phải trông như vẽ tay pixel, không phải hạt phát sáng kiểu 3D.
3. **Ảnh từ PixelLab.** Ảnh động có hình (lửa, khói, nổ, chém) làm bằng `vfx_workbench` của PixelLab thành sprite sheet. Hỏi trước mỗi lượt gen. Shader chỉ làm phần "chất liệu": méo nhiệt, tan rã, sóng, màu.
4. **Đọc được giữa bầy quái:**
   - Đòn của **quái** luôn có vạch báo **đỏ** (đã có telegraph).
   - Đòn của **người chơi** mang màu vị: cam (nổ), đỏ cam (cay), hồng (ngọt), xanh chanh (chua), kem vàng (umami), vàng (sét).
   - Co-op: hiệu ứng của mình rõ 100%, của bạn chơi cùng mờ còn 60%.
5. **Ngân sách hiệu năng:** tối đa 6 hệ hạt lớn cùng lúc. Hiệu ứng lặp nhiều (trúng đòn, rơi đồ) dùng pool. Hiệu ứng tắt dần theo khoảng cách camera.
6. **Không thêm phím.** Mọi hiệu ứng gắn vào chiêu đã có: LMB, Shift, dash, món ăn.

## 2. Thư viện shader mới (13)

Đã có: `blade_trail`, `lightning`, `pickup_outline`, `horde_sprite`, `pixel_fx`, cùng các shader địa hình.

| Shader | Dùng cho | Cách làm |
|---|---|---|
| `hit_flash` | Quái trúng đòn | Sprite loé trắng 2 khung rồi về màu vị của đòn |
| `dissolve_ingredient` | Quái chết | Sprite vỡ thành ô pixel rơi xuống, rồi hiện nguyên liệu rơi ra |
| `heat_haze` | Chảo nóng, đèn khò, vùng Cay | Méo không khí bằng nhiễu pixel, theo lưới 2px |
| `sauce_decal` | Vết sốt trên đất (đòn, vũng boss) | Decal có viền gợn, mờ dần theo thời gian |
| `honey_sticky` | Vũng mật (Ông Mật), quái chậm | Bề mặt bóng có bọt, phản chiếu theo bảng màu |
| `acid_pool` | Vũng giấm (Mụ Giấm) | Sủi bọt, viền xanh chanh ăn dần |
| `ferment_bubble` | Vũng lên men (Lão Tương) | Bọt nổi lên to dần rồi vỡ, vùng lớn dần |
| `shock_arc` | Sét nối chuỗi, Thầy Sấm | Mở rộng `lightning`: nhánh, chớp tắt theo nhịp |
| `flavor_aura` | Quái tinh anh, buff món | Viền pixel quanh sprite theo màu vị, nhấp nháy chậm |
| `bland_fog` | Sương Vô Vị (truyện, rìa bản đồ) | **Rút màu** những gì nằm trong sương về xám, chỉ giữ độ sáng |
| `color_return` | Lấy lại mảnh đĩa | Sóng tròn từ tâm làng: phía trong sóng có màu lại, phía ngoài vẫn xám |
| `plate_crack` | Chuyển khu, cảnh phản bội | Vết nứt sứ lan ra màn hình rồi vỡ mảnh sang cảnh mới |
| `memory_paper` | Cảnh ký ức | Màu ngả kem, viền giấy cháy, hạt bụi, rung nhẹ như tranh cũ |

`bland_fog` và `color_return` là cặp chủ đạo của truyện: sương nuốt màu, nấu ăn trả màu. Người chơi **thấy** câu chuyện qua màu sắc.

## 3. Hiệu ứng 10 dụng cụ

Mỗi dụng cụ có 3 lớp: **đòn thường (LMB)**, **chiêu phụ (Shift)** và **đòn chốt theo trường phái**. Màu nền theo nguyên tố của dụng cụ.

| Dụng cụ | Đòn thường | Chiêu phụ (Shift) | Đòn chốt / đặc biệt |
|---|---|---|---|
| Cleaver | Vệt chém trắng, khối thịt vuông văng ra | Băm liên hoàn: mỗi nhát để vạch chéo trên đất | Khối xúc xắc nổ: ô vuông vỡ thành 6 mảnh |
| Iron Pan | Vòng quét lửa cam, mép cháy xém | Đỡ: chảo loé vàng, tia lửa bắn ngược | Chảo đầy nhiệt (100): sóng nhiệt `heat_haze` + vòng lửa |
| Cocktail Shaker | Bọt sủi bắn ra, tia sét nhỏ | Lắc: quanh người có vòng bọt xoáy | Mở nắp: cột bọt sét bắn thẳng lên |
| Grill Spear | Đâm thẳng, vệt than đỏ | Ném xiên: xiên bay để lại vệt khói | Xiên đầy quái: kéo về, nổ chuỗi tia sét |
| Hotpot Ladle | Muôi múc nước lẩu văng thành vòng | Khuấy: xoáy nước lẩu kéo quái vào | Đổ lẩu: sóng nước nóng lan, để `sauce_decal` |
| Sushi Blade | Vệt chém mảnh xanh băng, cực nhanh | Lướt chém: để lại dải băng mỏng | Omakase: 5 vệt chém hiện cùng lúc rồi đóng băng quái |
| Rolling Pin | Lăn: sóng bột tròn đẩy quái | Ném lăn: cây cán lăn trên đất, bột rắc theo | Bột nổ: đám bột bùng thành vụ nổ |
| Whisk | Đánh trứng: vòng xoáy kem trắng | Lốc kem: xoáy lớn hút hạt | Kem đông: xoáy đặc lại, quái dính trong kem |
| Blowtorch | Tia lửa xanh, `heat_haze` dọc tia | Quét lửa: vòng cung lửa | Khò vàng (55–90): mặt quái cháy vàng caramen, chữ "Perfect!" |
| Pepper Mill | Hạt tiêu bắn rải | Mây tiêu: đám bụi cay, quái hắt hơi (choáng) | Tiêu nổ: mỗi hạt nổ lách tách |

**Dash:** để lại vệt bột mì 3 khung. Dash xuyên qua quái thì có vệt khói vị theo món đang ăn.

## 4. Hiệu ứng món và vị

### 4.1 Sáu vị (hiệu ứng khi món kích hoạt)
| Vị | Hình | Tiếng/cảm giác |
|---|---|---|
| Nổ | Pháo nổ tròn, mảnh giấy bay | Đùng, rung màn |
| Cay | Ngọn lửa ớt, `heat_haze` | Xèo |
| Ngọt | Bong bóng đường, ong mật nhỏ | Leng keng |
| Chua | Giọt chanh bắn, vũng `acid_pool` nhỏ | Xì xèo |
| Umami | Bọt nấm, vòng sóng nâu kem | Ục ục |
| Sét | Tia `shock_arc` nối quái | Tạch |

### 4.2 Cặp vị và Đường Ghép
- **Cặp vị trên khay:** khi kích hoạt, hạt vàng trên chỉ nối ở HUD **nảy lên**, đồng thời hai hiệu ứng vị trộn vào nhau. Ví dụ Chua + Umami: giọt chanh rơi vào vũng nấm, nổ bọt xanh vàng.
- **Tương Phản:** hai hiệu ứng va nhau thành tia lửa đỏ đứt đoạn.
- **Đường Ghép trên bản đồ:** chỉ vàng chạy dọc vết nứt, hạt vàng sáng lên kèm tiếng chuông.

### 4.3 Nấu và ăn
| Lúc | Hiệu ứng |
|---|---|
| Mở nắp chuông (Cloche) | Nắp bật lên, hơi nước cuộn, ánh sáng theo hạng đĩa: thường thì trắng, hiếm thì xanh, sử thi thì tím, huyền thoại thì vàng có tia |
| Món chín ở Camp Stove | Khói thơm xoáy lên thành hình icon món, rồi tan |
| Ăn món | Hương bay quanh người theo màu vị, icon nhảy vào khay HUD |
| Thành thạo món lên cấp | Ngôi sao vàng nổ nhỏ trên icon, chữ "Mastery Lv 2" |
| Món mới nếm lần đầu | Vòng sáng quanh Sổ Menu ở HUD, chữ "+1% forever" |

## 5. Quái

| Lúc | Hiệu ứng |
|---|---|
| Xuất hiện | Trồi lên từ một vũng sương xám (`bland_fog`), màu hiện dần từ chân lên |
| Trúng đòn | `hit_flash` + mảnh vụn theo loại: ớt bắn hạt, nấm bắn bào tử, ngô bắn hạt bắp (đã có `material_hit`, bổ sung theo loại) |
| Chết | `dissolve_ingredient`: vỡ ô pixel rồi rơi nguyên liệu |
| Tinh anh | `flavor_aura` + vương miện nhỏ (đã có vương miện) |
| Báo đòn | Giữ vạch đỏ hiện tại; đòn mạnh thêm viền nhấp nháy |

## 6. Bếp Trưởng (dấu ấn từng trận)

| Bếp Trưởng | Sàn đấu | Đòn đặc trưng | Khoảnh khắc |
|---|---|---|---|
| Mụ Giấm | Hũ giấm xếp quanh sàn | Hũ vỡ thành vũng `acid_pool`, giáp bị ăn mòn (khiên vàng chuyển xanh rồi vỡ) | Thua: mọi hũ vỡ, người làng bước ra |
| Lão Tương | Hầm tối, chỉ có đèn chum | Vũng `ferment_bubble` lớn dần, nấm con trồi lên | Thua: chum vỡ, ký ức bay ra như đom đóm |
| Bà Hoả | Sàn than hồng | Vùng nóng `heat_haze` đỏ dần, ớt rơi nổ | Giai đoạn 2: cả sàn thành chảo, đứng lâu một chỗ bị cháy |
| Ông Mật | Đồng kẹo, ánh hồng | Mật dính chân (`honey_sticky`), mây ru ngủ làm màn hình mờ hồng | Thua: mật tan, trẻ con tỉnh dậy |
| Thầy Sấm | Đỉnh núi, mưa | `shock_arc` nối chuỗi, dịch chuyển để lại bóng sét | Cột sét đánh xuống theo nhịp mưa |
| Bếp Trưởng Pháo | Giàn pháo hoa | Bom hẹn giờ có vòng đếm, mưa pháo | Hy sinh ở trận cuối: pháo hoa phủ kín trời |
| Vị Thứ Bảy (Gác Lửa) | Làng cũ quanh nồi | Lửa tím, đòn xoay vòng 6 vị theo thứ tự Bánh Xe | Bé Tiêu đá thùng củi: lửa nồi tắt, khiên vỡ thành mảnh sứ |

**Lửa tím** chỉ dùng cho Gác Lửa và nồi Vị Thứ Bảy. Đây là màu "cấm" trong toàn game, nên người chơi nhìn là nhận ra.

## 7. Bản đồ, truyện và chuyển cảnh

| Lúc | Hiệu ứng |
|---|---|
| Vào khu mới | `plate_crack`: màn hình nứt như sứ rồi vỡ sang khu mới |
| Sương rìa bản đồ | `bland_fog` trên Đĩa Thế Giới, sương trôi chậm |
| Lấy mảnh đĩa | Mảnh bay về làng, `color_return` lan khắp làng |
| Ký ức | `memory_paper` + 1 hình tĩnh |
| Lửa trại | Lửa sprite PixelLab, tàn lửa bay (GPUParticles3D), vòng sáng ấm trên đất |
| Cảnh phản bội | Bếp đổi lửa tím, `plate_crack` từ bếp lan ra, `bland_fog` nuốt dân làng thành tượng xám |
| Kết thật | Pháo hoa cho Bếp Trưởng Pháo, `color_return` toàn đĩa |

## 8. Cảm giác đánh

- **Dừng hình khi trúng đòn:** 2 khung cho đòn thường, 5 khung cho đòn chốt và chí mạng.
- **Rung màn:** đã có `GameState.shake`. Thêm mức nhẹ, vừa, mạnh theo loại đòn.
- **Chí mạng:** số sát thương to, viền vàng, có tia sao (đã có `impact_star`).
- **Nhặt đồ:** đồ bay về người theo vệt hạt màu vị.
- **Sắp hết máu:** viền màn hình đỏ đập theo nhịp tim (vignette đã có shader).

## 9. Làm bằng gì

| Loại | Công cụ | Ghi chú |
|---|---|---|
| 13 shader ở mục 2 | Tự viết `.gdshader` | Không tốn lượt gen |
| Hạt (tàn lửa, bột, bọt, mảnh vụn) | GPUParticles3D trong `.tscn` | Hạt vuông pixel, màu theo bảng |
| Ảnh động có hình (lửa, khói, nổ, chém, hơi nước, pháo hoa) | PixelLab `vfx_workbench` → sprite sheet | Hỏi trước mỗi lượt. Ước tính khoảng 20 sheet cho cả game |
| Ghép và hẹn giờ | AnimationPlayer trong `.tscn` | `FX.play()` chỉ tạo cảnh và đặt vị trí |

## 10. Thứ tự làm đề xuất

**Đợt 1, cảm giác đánh** (thấy ngay khi chơi):
- `hit_flash`, `dissolve_ingredient`, dừng hình, rung 3 mức;
- hiệu ứng của 3 dụng cụ đang dùng nhiều nhất: Cleaver, Iron Pan, Grill Spear;
- 6 hiệu ứng vị.

**Đợt 2, truyện và bản đồ:**
- `bland_fog`, `color_return`, `plate_crack`, `memory_paper`;
- quái trồi lên từ sương;
- lửa trại.

**Đợt 3, boss:**
- `acid_pool` cho Mụ Giấm (boss đầu tiên trong truyện);
- rồi các boss khác theo thứ tự truyện.

**Đợt 4, các phần còn lại:**
- 7 dụng cụ còn lại;
- hiệu ứng nấu và ăn;
- lửa tím và trận cuối.

Mỗi đợt: chụp ảnh trong game trước và sau để so. Ảnh sprite sheet PixelLab thì gửi mẫu cho bạn duyệt trước khi gen hàng loạt.
