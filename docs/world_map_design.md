# Bản đồ thế giới: Đĩa Thế Giới (Bánh Xe Vị) + phiếu gọi món

Bản thiết kế (2026-12-04). **Đã duyệt 2026-12-04.** Bước 1–3 đã vào game (`PlateData`, `PlateMap`, floor_run theo khu); bước 4–6 chưa làm. Mockup: `docs/ui_mockup/world_map.html`.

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

## Ý chính

- **Thế giới chính là Bánh Xe Vị.** Làng nằm ở tâm. Quanh làng là 6 vùng theo đúng thứ tự trên bánh xe: Nổ, Cay, Ngọt, Chua, Umami, Sét.
- **3 vòng độ khó.** Vòng 1 sát làng thì dễ, vòng 3 ở rìa thì khó. Tổng cộng 18 khu, cộng thêm 6 Bếp Trưởng (boss) ở mép ngoài, mỗi vùng một boss.
- **Mỗi khu là một vùng mở, đánh trọn một lần,** có mục tiêu riêng (dọn quái, hạ tinh anh, hái cây nguyên liệu). Không còn chuỗi phòng nhỏ như bây giờ.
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

1. Dữ liệu bản đồ: 6 vùng × 3 vòng + 6 boss, khu kề nhau, khu đã dọn, lửa trại, lưu vào `meta`.
2. Màn chọn khu sau mỗi khu (mở bản đồ bánh xe, chọn khu kề).
3. Đổi floor_run: một khu = một vùng mở có mục tiêu, thay cho chuỗi phòng.
4. Đường Ghép: cộng vào `RunBuild.paired` / sức mạnh cặp vị.
5. Bảng đơn ở làng và phần thưởng danh tiếng.
6. Cầu Tương Phản và 6 Bếp Trưởng.
