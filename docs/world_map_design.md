# Bản đồ thế giới: Nhật Ký Du Hành (Đĩa Thế Giới) + phiếu gọi món

> **GDD v3 (2026-12-06):** rút còn 6 vùng × 7 điểm (42 + làng + Đại Tiệc); dọn khu xong không bật bản đồ nữa, đi bằng khe vách có biển ghi điểm kế; bỏ khoá danh tiếng. Chi tiết: `docs/GDD_v3.md` mục 5.

> **Chốt 2026-12-06: dạng bản đồ là "Nhật Ký Du Hành của Đầu Bếp".** Phần "Bánh Xe Vị" hình tròn và "5 vòng / 48 điểm" bên dưới **đã bỏ** (giống Atlas Path of Exile). Cốt truyện Đĩa Thế Giới, 6 Bếp Trưởng, phiếu gọi món vẫn giữ.
>
> - **Hình:** một hòn đảo bất đối xứng, vẽ mực + màu nước trên trang Sách Thực Đơn. Bản nháp: `tools/gen_journal_map_svg.py` → `docs/world_map/journal_map.svg`.
> - **Bố cục:** làng ở bờ nam; 6 vùng vị xếp quanh Hồ Vô Vị; lâu đài Đại Tiệc trên đảo giữa hồ.
> - **110 điểm:** 6 vùng × 18 (12 bãi trên 2 lối mòn, 2 trại lửa, 1 hang ẩn, 1 sự kiện, 1 boss gác cổng, 1 Bếp Trưởng) + làng + Đại Tiệc.
> - Mỗi bãi có cảnh dựng riêng bằng tay, không dùng lại, không placeholder.
> - Đi đường nào là định build theo vị đó (vùng nào rơi nguyên liệu vị đó).
> - Code hiện có (`PlateData`, `PlateMap`, floor_run theo khu) làm theo bản cũ, cần đổi sang 110 điểm.

Bản thiết kế gốc 2026-12-04 (duyệt cốt truyện). Mockup cũ: `docs/ui_mockup/world_map.html`.

## Cốt truyện

- **Thế giới là một chiếc đĩa sứ khổng lồ (Đĩa Thế Giới).** Bánh Xe Vị là món đặt trên đĩa, giữ hương vị cho muôn loài. Một đêm chiếc đĩa nứt làm 6 mảnh theo 6 vị.
  - Vết nứt chính là ranh giới giữa các vùng.
  - Làng nằm ở lòng đĩa. Vành sứ là mép thế giới, nơi các Bếp Trưởng ngồi.
  - Bản đồ nhỏ trên HUD cũng là một chiếc đĩa sứ, nên HUD và bản đồ cùng một hình ảnh.
- **Sáu Bếp Trưởng** mỗi người chiếm một mảnh, mỗi người một vùng:
  - Bếp Trưởng Pháo (Nổ), Bà Hoả (Cay), Ông Mật (Ngọt)
  - Mụ Giấm (Chua), Lão Tương (Umami), Thầy Sấm (Sét)
- **Sương Vô Vị** tràn ra từ chỗ vỡ: món ăn nhạt dần, nguyên liệu hoá quái. Vì vậy quái là rau củ, nấm, ớt sống dậy.
- **Người đầu bếp không mặt** tỉnh dậy ở ngôi làng cuối cùng còn lửa bếp và không nhớ mình là ai. Không có mặt chính là không còn "vị" của riêng mình.
- **Mỗi mảnh vị lấy lại được:**
  - đẩy sương lùi một vùng, mở vòng ngoài;
  - làng có lại một màu và một ngôi nhà (Làng Đầu Bếp lớn dần như đã có);
  - người đầu bếp nhớ lại một mảnh ký ức, kể qua một món ăn.
- **Kết:** gắn lại đủ 6 mảnh đĩa thì nấu Đại Tiệc. Ký ức cuối cùng hé lộ chính người đầu bếp là người đã làm vỡ Bánh Xe năm xưa.

### Kể chuyện bằng gì (ít chữ)

- **Phiếu gọi món là nhiệm vụ truyện.** Mỗi dân làng có chuỗi 3 phiếu. Giao xong mỗi phiếu thì nghe thêm một đoạn ngắn về họ và về đêm Bánh Xe vỡ.
  - Bà Mơ (quán trọ): chứng kiến đêm vỡ.
  - Thợ rèn Đồng: rèn dao cho các Bếp Trưởng.
- **Bếp Trưởng là đối thủ có lý do riêng.** Mỗi người giữ mảnh vị vì một nỗi sợ hay một ham muốn, nói 2–3 câu trước trận.
- **Món ăn mở ký ức.** Món đặc trưng của mỗi vùng, nấu lần đầu, hiện một cảnh ký ức ngắn.
- Chữ trong game vẫn ngắn: mỗi đoạn truyện 1–2 câu.

## Ý chính (bản cũ, bố cục đã thay bằng Nhật Ký Du Hành ở đầu file)

- **Thế giới chính là Bánh Xe Vị.** Làng nằm ở tâm. Quanh làng là 6 vùng theo đúng thứ tự trên bánh xe: Nổ, Cay, Ngọt, Chua, Umami, Sét.
- **5 vòng độ khó (mở rộng, duyệt 2026-12-04).** Mỗi vùng 8 điểm, đi từ làng ra vành:
  - vòng 1 → vòng 2 (khu mở) → *hang ẩn* (tuỳ chọn, mini boss) → **boss gác cổng** (vòng 3) → vòng 4 → *trại lửa* (tuỳ chọn) → vòng 5 → **Bếp Trưởng** (vành).
  - 6 vùng × 8 = 48 điểm, cộng Làng ở tâm và Bàn Tiệc Cuối (mở khi hạ đủ 6 Bếp Trưởng, Cloud Whale gác đường).
  - Khu mở (vòng 1, 2, 4, 5) sang được vùng bên cạnh cùng vòng (Đường Ghép). Hang ẩn, gác cổng, trại lửa chỉ đi thẳng.
- **Boss gác cổng / mini boss hang ẩn:** Nổ: Molten Blast Cherry / Rocket Gourd · Cay: Roaring Magma Bull / Bellows Golem · Ngọt: Ice Cream Bear / Meringue Wyrm · Chua: Frost Flan Colossus / Brine Urchin Bloom · Umami: Abyssal Squid / Tổ Nấm (elite) · Sét: Storm Bull / Thunder Hive.
- **Mỗi khu mở gồm 3–4 bãi nối nhau, đi tự do, không cửa khoá:** bãi vào → bãi giữa → bãi mục tiêu → lối ra; từ bãi giữa rẽ được sang bãi bí mật (anomaly, rương) và bãi sự kiện (nhân vật, phiếu món). Mục tiêu khu: dọn quái, hạ tinh anh, hái cây nguyên liệu.
- **Vùng nào rơi nguyên liệu vị đó.** Đi đường nào là định build theo hướng đó.

## Chuyến đi

1. Ở làng, nhận tối đa 2 phiếu gọi món từ bảng đơn.
2. Bước ra một khu ở vòng 1, ở vùng tuỳ chọn.
3. Dọn xong một khu thì chọn khu tiếp theo, là một trong các khu kề bên:
   - đi sâu hơn trong cùng vùng (vòng 1 lên vòng 2), hoặc
   - sang vùng bên cạnh trên cùng vòng.
4. Gặp lửa trại thì có thể về làng an toàn, mang đồ về. Nếu chết thì kết thúc chuyến.

## Đường ghép vị (cơ chế riêng)

Luật cặp vị đang dùng trên khay món cũng là luật của đường đi:

- Đi từ một vùng sang vùng **kề bên** trên bánh xe (ví dụ Chua → Umami) thì mở **Đường Ghép**. Cặp vị đó mạnh thêm một bậc cho đến hết chuyến, cộng dồn với cặp trên khay.
- Một chuyến tối đa 3 Đường Ghép, nên người chơi phải tính: đi sâu một vùng để lấy nguyên liệu quý, hay đi ngang để ghép vị.
- **Vòng 3 có cầu Tương Phản:** đi thẳng sang vùng đối diện. Quái mạnh x1.5 nhưng khu đó chắc chắn rơi nguyên liệu quý.
- Trên bản đồ, đường đã đi vẽ bằng chỉ vàng có hạt, giống chỉ nối cặp vị trên HUD.

## Phiếu gọi món

- Bảng đơn ở làng có 3 phiếu, đổi mới sau mỗi chuyến. Mỗi phiếu cần nguyên liệu của 1–2 vị, có khi đòi vòng sâu.
  - Ví dụ: "3 ớt + 2 chanh, từ vòng 2".
- Giao đủ thì được **danh tiếng** và một phần thưởng vĩnh viễn nhỏ: điểm thành thạo món, trang công thức, hoặc thêm ô menu mang theo.
- Danh tiếng mở vòng 2, vòng 3 và các Bếp Trưởng.
- Phiếu cho người chơi lý do để chọn vùng. Thiếu phiếu thì người chơi chỉ đi vùng quen.

## Giữ lại và mất

| Thứ | Hết chuyến (về làng) | Chết |
|---|---|---|
| Khu đã dọn, lửa trại đã thắp | Giữ mãi | Giữ mãi |
| Món, khay, Đường Ghép trong chuyến | Mất | Mất |
| Nguyên liệu quý | Mang về | Mang về (như hiện tại) |
| Nguyên liệu thường | Mang về để giao phiếu | Mất |
| Phiếu đang nhận | Giao nếu đủ | Giữ, giao lần sau |

- Lửa trại đã thắp thì lần sau xuất phát được từ đó, nên càng chơi càng ra xa nhanh.
- Khu đã dọn vẫn vào lại được, quái mạnh theo vòng.

## Dùng lại cái đã có

- **Bánh Xe Vị, cặp vị kề, Tương Phản:** `DishDB.WHEEL`, `RunBuild._wheel_neighbors`.
- **Rơi nguyên liệu theo loại quái:** `LarderData.KIND_DROP`, chỉ cần gán loại quái theo vùng.
- **Phiếu ORDER trên HUD v4:** hiện phiếu đang nhận và tiến độ.
- **Lửa trại = Camp Stove** (đã có phím C).

## Cần làm (khi duyệt)

1. Dữ liệu bản đồ: 6 vùng × 5 vòng, hang ẩn, trại lửa, gác cổng, Bếp Trưởng (48 điểm, `PlateData`), khu kề nhau, khu đã dọn, lửa trại, lưu vào `meta` (save cũ tự chuyển). **Xong.**
2. Màn chọn khu sau mỗi khu (mở bản đồ bánh xe, chọn khu kề).
3. Đổi floor_run: một khu = 3–4 bãi nối nhau (bãi vào, giữa, mục tiêu, bí mật, sự kiện), làm vùng Nổ trước.
3b. Cơ chế cho boss gác cổng và mini boss hang ẩn còn thiếu; Bàn Tiệc Cuối.
4. Đường Ghép: cộng vào `RunBuild.paired` / sức mạnh cặp vị.
5. Bảng đơn ở làng và phần thưởng danh tiếng.
6. Cầu Tương Phản và 6 Bếp Trưởng.
