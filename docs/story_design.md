# Cốt truyện Lilchef: Đĩa Thế Giới

Bản thiết kế (2026-12-04). Chưa làm code, cần duyệt. Đi kèm `docs/world_map_design.md` (bản đồ) và `docs/menu_build_design.md` (build).

Mục tiêu: **một lượt chơi hết truyện mất 2–3 tiếng**, sau đó có phần chơi tiếp để chơi lại. Chữ trong game vẫn ngắn: mỗi đoạn truyện 1–2 câu, kể qua món ăn, phiếu gọi món và vài câu của Bếp Trưởng.

---

## 1. Bối cảnh

- Thế giới là một **chiếc đĩa sứ khổng lồ**. Trên đĩa đặt **Bánh Xe Vị**, món giữ cho muôn loài còn biết ngon và biết đói.
- Người giữ đĩa là **Đầu Bếp Cả**. Dưới ông có 6 học trò, mỗi người theo một vị: Nổ, Cay, Ngọt, Chua, Umami, Sét.
- **Một đêm**, chiếc đĩa nứt làm 6 mảnh theo 6 vị. Từ vết nứt rỉ ra **sương Vô Vị**: món ăn nhạt dần, người mất cảm giác, nguyên liệu sống dậy thành quái và đi lang thang.
- 6 học trò chạy theo 6 mảnh, mỗi người giữ một mảnh và trở thành **Bếp Trưởng** của vùng đó. Ở một mình quá lâu với một vị, họ dần bị vị đó nuốt.
- Sổ công thức của Đầu Bếp Cả rách tung, các trang bay khắp đĩa. Đây là **trang công thức thất lạc**: 19 món trong Sổ Menu.

## 2. Nhân vật chính

- **Người đầu bếp không mặt** tỉnh dậy cạnh bếp lửa của ngôi làng cuối cùng ở lòng đĩa và không nhớ gì.
- Không có mặt nghĩa là không còn "vị" của riêng mình. Đây là luật nghệ thuật của game (đầu bếp vô diện), giờ có lý do trong truyện.
- Mỗi nhân vật chơi được (tank, dps, healer, support) đều là "một người đầu bếp không mặt". Khi chơi chung, mỗi người là một phần của cùng một bếp, nên cốt truyện vẫn khớp.

## 3. Sự thật (lộ dần, lộ hết ở cuối)

- **Người đầu bếp không mặt chính là Đầu Bếp Cả.**
- Ông muốn nấu **vị thứ 7**, một vị "của riêng mình", vượt trên cả 6 vị. Ông đặt nồi giữa đĩa, và lửa quá lớn làm đĩa nứt. Vị thứ 7 nấu hỏng thành **sương Vô Vị**.
- Cái giá phải trả: ông mất mặt, mất ký ức, mất vị của mình.
- 6 học trò giữ mảnh đĩa không phải vì tham. Họ giữ để sương không nuốt mất 6 vị. Nhưng giữ quá lâu thì họ hoá cực đoan.

## 4. Cấu trúc 3 hồi (khoảng 150 phút)

Mỗi **chuyến đi** mất 10–15 phút (3–5 khu, mỗi khu 2–4 phút, có nấu ở lửa trại). Hết truyện cần khoảng **12–15 chuyến**, tính cả những lần chết.

| Phần | Thời gian | Nơi chơi | Mục tiêu truyện | Bếp Trưởng |
|---|---|---|---|---|
| Mở đầu | 0–10' | Làng + Suối Chanh (vòng 1) | Tỉnh dậy, thắp lại bếp làng, chuyến đầu có hướng dẫn | — |
| Hồi 1 | 10–50' | Vòng 1, cả 6 vùng | Gặp dân làng, học Đường Ghép, mở vòng 2 | Mụ Giấm (Chua) |
| Hồi 2 | 50–115' | Vòng 2 và một phần vòng 3 | Ký ức về 6 học trò, làng lớn dần | Lão Tương (Umami), Bà Hoả (Cay), Ông Mật (Ngọt) |
| Hồi 3 | 115–150' | Vòng 3, cầu Tương Phản | Sự thật, gắn lại đĩa | Thầy Sấm (Sét), Bếp Trưởng Pháo (Nổ), rồi trận cuối |
| Sau truyện | không giới hạn | Đĩa Vàng | Chơi lại khó hơn, săn món bí mật | — |

**Khoá tiến độ** (để đủ 2–3 tiếng, không đi tắt được):
- **Danh tiếng** từ phiếu gọi món mở vòng 2 (cần 3) và vòng 3 (cần 8).
- Muốn vào Bếp Trưởng phải dọn đủ 3 khu trong vùng đó, và phải có **món đặc trưng** của vùng (nấu từ trang công thức tìm được trong vùng).
- Bếp Trưởng ở vòng 3 cần chọn trước khay món hợp, nên phải về làng chuẩn bị. Đây là lúc dùng menu mang theo và thành thạo món.

### Mở đầu (0–10 phút)
1. Màn đen, tiếng lửa tí tách. **Ông Gác Lửa**: "Lửa còn cháy. Vậy là còn hy vọng."
2. Người chơi nhóm lại bếp làng, nấu món đầu tiên (hướng dẫn nấu).
3. **Bà Mơ** đưa phiếu đầu: "Chanh rừng, ở suối phía nam." Chuyến đầu đi Suối Chanh, có hướng dẫn đánh và dash.
4. Ở cuối khu gặp **mảnh sương Vô Vị** đầu tiên. Đánh tan nó thì đầu bếp thoáng thấy một ký ức mờ: một bàn tay đặt nồi giữa chiếc đĩa lớn.

### Hồi 1: Vành trong (10–50 phút)
- Mở dần 6 khu vòng 1. Mỗi khu có một dân làng liên quan.
- Học **Đường Ghép**: đi Chua → Umami lần đầu, game hiện chữ ngắn "Đường Ghép: Chua · Umami".
- Gom đủ 3 danh tiếng thì Ông Gác Lửa kể: "Phía nam, Mụ Giấm giữ một mảnh đĩa."
- **Trùm hồi 1: Mụ Giấm (Chua)** ở vành nam. Lấy mảnh đầu tiên.
  - Làng có lại màu xanh lá.
  - Ký ức 1: "Ta dạy con bé ngâm chua để giữ món qua mùa đông."

### Hồi 2: Ba người học trò (50–115 phút)
- Mở vòng 2. Lửa trại cho phép xuất phát từ xa.
- Ba Bếp Trưởng, người chơi chọn thứ tự. Mỗi người đánh xong mở thêm một nhà trong làng (Làng Đầu Bếp đã có cơ chế nhà).
- Giữa hồi (khoảng 80 phút), Bà Mơ giao phiếu cuối: "Đêm đó ta thấy một người đứng giữa đĩa, cầm nồi. Người đó... không có mặt." Người chơi bắt đầu nghi.
- Hết hồi 2 có 4/6 mảnh. Sương lùi khỏi vòng 3 ở các vùng đã lấy mảnh.

### Hồi 3: Sự thật (115–150 phút)
- Cầu Tương Phản mở, đi thẳng sang vùng đối diện.
- **Thầy Sấm** và **Bếp Trưởng Pháo** là hai học trò thân nhất, cũng là hai người biết sự thật. Trước trận họ nói thẳng: "Thầy quên rồi sao? Chính thầy đặt nồi."
- 6/6 mảnh: đĩa được gắn lại, chỉ còn lỗ hổng ở chính giữa, chỗ làng đứng.
- **Trận cuối: Vị Thứ Bảy.** Sương Vô Vị tụ thành hình một đầu bếp có mặt, là gương mặt cũ của Đầu Bếp Cả. Đánh ngay trong làng, quanh bếp lửa.
  - Đòn của trùm dùng cả 6 vị theo thứ tự trên Bánh Xe.
  - Khay món của người chơi phải ghép được vị để chống lại.
- **Kết:** đầu bếp không lấy lại gương mặt. Ông nấu **Đại Tiệc** bằng 6 vị cho cả làng.
  - Câu cuối: "Vị của ta là vị của mọi người."
  - Ông vẫn không mặt. Đó là lựa chọn, không phải hình phạt.

### Sau truyện: Đĩa Vàng
- Chơi lại bản đồ với quái mạnh hơn, mỗi vùng có điều kiện riêng.
- Món bí mật (ô "???" trong Sổ Menu) chỉ có ở Đĩa Vàng.
- Học trò đã được giải thoát về làng làm NPC: bán đồ, dạy món.

## 5. Sáu Bếp Trưởng

Mỗi người: vì sao giữ mảnh, bị vị nuốt thế nào, đánh ra sao, nói gì trước trận. Hình boss vẽ 96px (theo luật nghệ thuật).

| Bếp Trưởng | Vùng | Vì sao giữ mảnh | Bị vị nuốt | Kiểu đánh | Câu trước trận |
|---|---|---|---|---|---|
| Mụ Giấm | Chua | Sợ món hỏng, sợ mất mát | Ngâm cả người làng vào hũ để "giữ mãi" | Hũ giấm làm chậm, sàn chua ăn mòn giáp | "Để ta giữ con. Mãi mãi." |
| Lão Tương | Umami | Tin rằng đậm đà cần thời gian | Ủ ký ức người khác trong hầm tối | Vũng lên men lớn dần, triệu nấm con | "Chưa đủ lâu. Chưa bao giờ đủ lâu." |
| Bà Hoả | Cay | Muốn mọi người còn biết cảm giác | Đốt tất cả để ai cũng phải đau | Vùng nóng, càng lâu càng cay, ớt nổ | "Ít ra cái nóng còn thật." |
| Ông Mật | Ngọt | Muốn an ủi người mất vị | Cho cả vùng ngủ trong đường mật | Mật dính chân, ru ngủ, sinh ong đường | "Ngủ đi. Ở đây không ai buồn." |
| Thầy Sấm | Sét | Biết sự thật, giận thầy | Nhanh và nóng nảy, không chờ ai | Sét nối chuỗi, dịch chuyển, đòn nhanh | "Thầy quên rồi sao? Chính thầy đặt nồi." |
| Bếp Trưởng Pháo | Nổ | Biết sự thật, vẫn thương thầy | Muốn nổ một màn pháo hoa cuối để quên | Bom hẹn giờ, mưa pháo (vùng Rừng Pháo Hoa đã có) | "Một lần cuối, cho đẹp, rồi ta trả thầy." |

Đánh xong, Bếp Trưởng **không chết** mà tỉnh lại, đưa mảnh đĩa và về làng sau truyện. Hợp với tông ấm của game.

## 6. Dân làng và chuỗi phiếu (15 phiếu)

Mỗi người 3 phiếu. Giao xong một phiếu thì được một đoạn truyện 1–2 câu, một phần thưởng vĩnh viễn và danh tiếng.

| Dân làng | Vai | Phiếu 1 | Phiếu 2 | Phiếu 3 (lộ truyện) | Thưởng chính |
|---|---|---|---|---|---|
| Ông Gác Lửa | Giữ bếp làng, người duy nhất biết hết | Củi khô (Nổ v1) | Than đỏ (Cay v2) | Kể đêm nứt đĩa, nhưng giấu tên người làm | Mở lửa trại xuất phát xa |
| Bà Mơ | Quán trọ, chứng kiến đêm đó | Chanh rừng (Chua v1) | Nấm + rong (Umami v1–2) | "Người cầm nồi không có mặt" | +1 ô menu mang theo |
| Thợ rèn Đồng | Rèn dao cho 6 học trò | Ngô sét (Sét v1) | Bột nổ (Nổ v2) | Dao của Đầu Bếp Cả vẫn treo trong lò | Cây rèn (đã có) mở tầng mới |
| Cô Lúa | Trồng trọt, biết các vùng | Mật hoa (Ngọt v1) | Hạt giống từ 3 vùng | Ruộng làng mọc lại khi sương lùi | Vườn làng (đã có) cho nguyên liệu quý |
| Bé Tiêu | Đứa trẻ muốn học nấu | Ớt (Cay v1) | Món tự nấu bất kỳ | "Con muốn nấu được vị của riêng con", giống lỗi của Đầu Bếp Cả | Mở Món Đôi (co-op) / món bí mật |

Chuỗi của Bé Tiêu là **gương soi** của nhân vật chính: một đứa trẻ cũng muốn "vị của riêng mình". Kết truyện, đầu bếp dạy Bé Tiêu câu "vị của ta là vị của mọi người".

## 7. Bảy ký ức (kể bằng món ăn)

Mỗi mảnh đĩa mở một **món đặc trưng**. Nấu món đó lần đầu thì hiện một cảnh ký ức: 1 hình (vẽ PixelLab) và 1–2 câu.

1. **Chua:** dạy Mụ Giấm ngâm chua để giữ món qua đông.
2. **Umami:** cùng Lão Tương chờ nồi tương một năm.
3. **Cay:** Bà Hoả khóc vì ớt, cả hai cười.
4. **Ngọt:** Ông Mật nấu kẹo cho làng ngày mất mùa.
5. **Sét:** Thầy Sấm hỏi "Sao thầy không hài lòng với 6 vị?"
6. **Nổ:** Bếp Trưởng Pháo bắn pháo hoa mừng Bánh Xe hoàn thành.
7. **Cuối, sau trận cuối:** đặt nồi giữa đĩa, lửa bùng, đĩa nứt.

Trang công thức thất lạc là **trang sổ của chính Đầu Bếp Cả**, nên tìm đủ Sổ Menu cũng là ghép lại ký ức.

## 8. Truyện gắn với gameplay

| Gameplay | Ý nghĩa trong truyện |
|---|---|
| Sương che vòng ngoài bản đồ | Sương Vô Vị rỉ từ vết nứt |
| Quái là rau củ, nấm, ớt sống dậy | Nguyên liệu mất chủ, bị sương làm hoá quái |
| Đường Ghép (đi 2 vùng kề) | Hai học trò thân nhau, vị của họ hợp nhau |
| Cầu Tương Phản | Hai vị đối nghịch, chỉ đi được khi đã đủ mạnh |
| Nấu ở lửa trại | Mỗi lửa trại là một góc bếp cũ của Đầu Bếp Cả |
| Món mới nếm = +1% sát thương | Nhớ lại thêm một vị |
| Chết vẫn mang nguyên liệu quý về | Ông Gác Lửa kéo đầu bếp về bên bếp làng |
| Làng lớn dần | Mỗi mảnh đĩa trả lại một màu và một ngôi nhà |

## 9. Cách hiện truyện (ít chữ, không cắt cảnh dài)

- **Lời thoại:** khung nhỏ dưới màn hình, tối đa 2 câu, bấm để qua.
- **Ký ức:** 1 hình tĩnh, chữ ngắn, khoảng 5 giây.
- **Trước trận Bếp Trưởng:** 1 câu, tên boss hiện lớn.
- **Sổ Menu** có tab **Ký ức** để xem lại.
- Không có cắt cảnh nào dài quá 10 giây.

## 10. Việc cần làm (sau khi duyệt)

1. Dữ liệu truyện: bước truyện, cờ đã xem, danh tiếng; lưu trong `meta`.
2. Hộp thoại ngắn và màn ký ức (khung SVG như HUD v4).
3. Bảng phiếu ở làng: 15 phiếu theo bảng mục 6.
4. Khoá tiến độ: danh tiếng mở vòng, món đặc trưng mở Bếp Trưởng.
5. 6 Bếp Trưởng + trận cuối. Art boss 96px qua PixelLab, hỏi trước mỗi lượt gen.
6. 7 hình ký ức qua PixelLab (hỏi trước).
7. Đĩa Vàng sau truyện.

Thứ tự đề xuất: bản đồ (world_map_design bước 1–3) → 1, 2, 3 → Mụ Giấm (hết Hồi 1, chơi thử được khoảng 50 phút) → các phần còn lại.
