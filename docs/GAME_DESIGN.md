# Lilchef — Tài liệu thiết kế

> **GDD v3 (2026-12-06) thay phần lối chơi bên dưới: xem `docs/GDD_v3.md`.** Săn đúng cách ra nguyên liệu tươi, nấu 3 nguyên liệu thành món có Nếm (E), quái ít mà nguy hiểm, đi bằng khe vách thay vì bật bản đồ, 42 điểm.

> **Hướng chốt 2026-12-06: phiêu lưu có cốt truyện 2–3 tiếng trên bản đồ Nhật Ký Du Hành.**
> - Tài liệu chính: `docs/story_design.md`, `docs/story_script.md` (truyện), `docs/world_map_design.md` (bản đồ 110 điểm), `docs/art_style.md` (đồ hoạ HD-2D).
> - Vẫn giữ lõi: chém nhiều quái nguyên liệu, nấu chiến lợi phẩm thành món để tạo build, ít nút (đánh, lướt, nấu), build đến từ món + dụng cụ mở khoá, cơ chế gốc từ nấu ăn (không bộ 2/4/6).
> - **Phần "Horde Co-op Roguelite" bên dưới là bản v2 cũ.** Chuỗi phòng kiểu roguelite đã bị bỏ ("quá roguelike"); co-op, ván ngắn chơi lại chưa phải trọng tâm. Hệ thống món, nồi nấu, vũ khí bên dưới vẫn dùng làm tham khảo.

## Bản v2 cũ (tham khảo): Horde Co-op Roguelite

> **Một câu:** 1–4 đầu bếp thợ săn lao vào những vùng đất đầy quái nguyên liệu, chém hàng trăm
> con mỗi màn, rồi **nấu chính chiến lợi phẩm thành món ăn để tạo build** cho cả đội.

## Trạng thái bản thử (cập nhật 2026-12-03)

Tài liệu này có cả **cái đã chạy trong game** và **kế hoạch**. Bảng dưới là sự thật trong code;
mục nào ghi *(kế hoạch)* là chưa làm.

| Hệ thống | Trong code | Mục |
|---|---|---|
| Đánh quái số lượng lớn, 10 họ dụng cụ, lăn né 3 lượt (hồi 1.6s), giáp | có | 3C |
| Mở Nắp Chuông (Hứng Bếp → 3 đĩa), 34 món, cấp món, bảo đảm đĩa bạc | có | 3.1, 3.3 |
| Bánh Xe Vị: ghép vị (fusion) + Át Vị, thay cho cộng hưởng 2/4/6 | có | 3.4 |
| Nguyên liệu có tên rơi theo vùng (18 loại), mang về Kho | có | 7.1 |
| **Nồi Làng**: nấu món bí mật, phản hồi kiểu đoán chữ, câu đố + gợi ý | có | 7.2 |
| Nồi Nấu trong ván (giữ F, độ chín) + Đặc Sản Vùng | **đã bỏ** (2026-12-03): ăn món đã đổi đòn đánh rồi | 3A |
| Trường phái dụng cụ (2/dụng cụ) + Tẩm Vị (Infuse) + mặt đất nguyên tố | có | 3C.10 |
| Sổ Menu: 4 nhánh vai trò, nguyên liệu quý, món hiểm, 19 công thức | có | 6 |
| Làng, Lò Rèn (Cây Dụng Cụ), Bản đồ thế giới 7 vùng, 12 boss | có | 6A, 6B, 7 |
| Coop qua mạng, chia phần thưởng, tặng nguyên liệu quý | có | 3D |
| Chuỗi Nấu 5 bước, gắn món vào bước | **đã bỏ** (2026-11) | 3A |
| Cộng hưởng 2/4/6 | **đã bỏ** (trái nguyên tắc "không clone set-bonus") | 3.4 |
| Lửa trại nấu lẩu chung + mini-game sơ chế, Món Đôi, Món Ba Tầng, Giờ Cao Điểm, Chợ Gia Vị, Độ Cay, gacha | *(kế hoạch)* | 2, 3.6, 3D, 5 |

**Đã dọn sau khi bỏ Chuỗi Nấu (2026-12-03):** chuỗi ẩn không còn chạy ngầm (khoảnh khắc dụng cụ
giờ ra chiêu riêng của dụng cụ đang cầm), bỏ gắn món vào bước và bảng sửa chuỗi (trước đó Tab mở
bảng ẩn, khoá điều khiển và cho bất tử), Át Vị Điện đổi nhược điểm thành -15% sát thương.
`ChainCook` chỉ còn là dữ liệu (TECH, công thức, kiểu món của Nồi Nấu).

**Bước tiếp theo theo lộ trình (mục 9):** game đã vượt xa phạm vi Giai đoạn 2 về nội dung nhưng
**chưa playtest với người lạ**. Ngừng thêm hệ thống mới cho tới khi playtest xong 1 vùng.

## 0. Ngôn ngữ & bảng tên tiếng Anh

Game phát hành bằng **tiếng Anh** (thị trường Steam toàn cầu). Mọi chữ trong game dùng tên ở
bảng này; tài liệu vẫn viết tiếng Việt để team dễ đọc. Có thể thêm bản tiếng Việt sau bằng hệ
thống dịch của Godot (file CSV + `tr()`).

| Tiếng Việt (tài liệu) | Tiếng Anh (trong game) |
|---|---|
| Thực Đơn Tối Thượng / Sổ Thực Đơn | **The Ultimate Menu** / **The Lost Cookbook** |
| trang thực đơn thất lạc | Lost Recipe page |
| Hứng Bếp / Cảm Hứng | Inspiration |
| Mở nắp chuông | Cloche Reveal |
| Đĩa gỗ / sứ xanh / bạc / vàng | Wooden / Porcelain / Silver / Golden Plate |
| Khay Thực Đơn | Meal Tray |
| Khai Vị / Món Chính / Đồ Uống / Tráng Miệng / Lẩu | Appetizer / Main Course / Drink / Dessert / Hotpot |
| Sơ → Ngon → Tuyệt Hảo | Simple → Tasty → Exquisite |
| Món Huyền Thoại / Món Đôi | Legendary Dish / Duo Dish |
| Vị: Cay / Nổ / Điện / Ngọt / Chua / Umami | Flavor: Spicy / Boom / Shock / Sweet / Sour / Umami |
| Cháy khét / Thường / Tươi Sống / Hoàng Kim | Burnt / Common / Fresh / Golden |
| Lưới Bếp / Ghì dây | Chef's Net / Rope Pull |
| Chợ Gia Vị / Chợ Đen Gia Vị | Spice Market / Spice Black Market |
| Độ Cay 1–10 | Spice Level 1–10 |
| Thực Đơn Trong Ngày | Daily Special |
| Chỉ số: Tim, Sức mạnh, Chí mạng, Tốc độ, Nhanh nhẹn, Đỡ đòn, May mắn | Hearts, Power, Crit, Speed, Haste, Guard, Luck |
| Đầu bếp: Dao Phay, Thợ Nướng, Pha Chế, Thợ Bánh, Sushi | Chefs: Cleaver, Grillmaster, Mixologist, Baker, Sushi Master |
| Món Khai Mở / Món Kết Hợp / Món Huyền Thoại / Đại Tiệc | Opening Dish / Fusion Dish / Legendary Dish / Grand Feast |
| Món Tủ | Signature Dish |
| Kỹ Thuật Gốc / Mài Dao / Thức Tỉnh / Lò Rèn | Native Technique / Sharpen / Awaken / Forge |
| Vũ khí: Dao Phay, Chảo Gang, Xiên Nướng, Muôi Lẩu, Dao Sushi, Bình Lắc, Cán Bột, Phới Lồng, Đèn Khò, Cối Xay Tiêu | Weapons: Cleaver, Iron Pan, Grill Spear, Hotpot Ladle, Sushi Blade, Cocktail Shaker, Rolling Pin, Whisk, Blowtorch, Pepper Mill |
| Trạng thái: Thái Lát, Dần Mềm, Xâu Que, Ngấm Nước Dùng, Đánh Dấu Thớ, Ướp Rượu, Cán Dẹt, Đánh Bông, Cháy Cạnh, Rắc Tiêu | States: Sliced, Tenderized, Skewered, Soaked, Marked, Marinated, Flattened, Whipped, Caramelized, Peppered |
| Món Chớp Nhoáng / Đòn Đổi Tay / Món Ba Tầng / Đòn Đôi / Giờ Cao Điểm | Flash Dish / Swap Strike / Layered Dish / Duo Move / Rush Hour |
| Kẻ Nuốt Vị / Ông Mặn / Bà Nồi / Bác Xèo / Mèo Tiêu | The Tastebane / Old Salt / Granny Pot / Sizzle / Peppercat |

**Nguyên liệu & nguồn**

| Tiếng Việt | Tiếng Anh | Nguồn (tiếng Anh) |
|---|---|---|
| Anh Đào Bùng Nổ | Blast Cherry | Firework Tree |
| Bắp Sấm Sét | Lightning Corn | Thunderstorm Cornfield |
| Ớt Hoả Long | Dragon Chili | Dragon Chili Bush |
| Nấm Ru Ngủ | Lullaby Shroom | Cave Shroom Patch |
| Phi Lê Cá Kiếm | Swordfish Fillet | Mud Marsh (Burrowing Swordfish) |
| Hành Tím Mít Ướt | Weeping Onion | Onion Bed |
| Trứng Thiết Giáp | Ironshell Egg | Steelbird Nest |
| Mật Ong Ngòi Độc | Stinger Honey | Stinger Hive |
| Thịt Bò Dung Nham | Magma Beef | Roaring Magma Bull (boss) |
| Xúc Tu Vực Thẳm | Abyss Tentacle | Abyss Squid (boss) |

**Vùng đất:** Rừng Pháo Hoa = Firework Grove · Vực Sâu San Hô = Coral Abyss · Đồng Cỏ Giông
Bão = Stormgrass Plains · Núi Lò Rèn = Forge Mountain · Lãnh Nguyên Trắng = White Tundra · Quần
Đảo Lơ Lửng = Floating Isles · Vách Núi Pháo Hoa = Firework Cliffs.

**Món ví dụ:** Tart Anh Đào Pháo Hoa = Firework Cherry Tart · Bỏng Ngô Sấm Sét = Thunder Popcorn ·
Lẩu Bão Sấm Nổ = Storm Hotpot · Gỏi Ngòi Nổ = Fuse Salad · Chả Giò Tụ Điện = Capacitor Spring
Rolls · Ớt Xào Lăn = Wok-Fired Chili · Cá Kiếm Áp Chảo = Seared Swordfish · Mì Quạt Gió = Whirlwind
Noodles · Bò Lúc Lắc = Shaking Beef · Trà Gừng Bùng Cháy = Blazing Ginger Tea · Sinh Tố Sấm =
Thunder Smoothie · Lẩu Đoàn Kết = Party Hotpot · Bít Tết Pháo Hoa = Firework Steak · Mực Nướng
Bão Dao = Bladestorm Grilled Squid · Bỏng Ngô Sấm Rền = Thunderclap Popcorn · Lẩu Thái Chua Cay =
Sweet & Spicy Hotpot.

## 1. Ba trụ cột (mọi tính năng phải phục vụ ít nhất một)

1. **Chém đã tay giữa biển quái** — điều khiển chủ động (combo, lăn né), không auto-attack như
   Vampire Survivors. 150–300 quái trên màn, chết hàng loạt, nổ dây chuyền.
2. **Nấu ăn = tạo build** — điểm khác biệt duy nhất của game. Nguyên liệu rơi ra là "vật phẩm",
   công thức là "combo", vị (Cay/Nổ/Điện/Ngọt/Chua/Umami) là "hệ" kích hoạt cộng hưởng.
3. **Bếp chung của đội** — coop không chỉ là đánh cùng nhau mà còn **nấu cùng nhau**: mỗi người
   sơ chế một khâu, món chung buff cả đội.

## 2. Vòng chơi

Mỗi chuyến đi săn là một **vùng đất ngoài trời** (không phải hầm ngục nhiều tầng), chia thành
nhiều **khu** nối nhau bằng cổng gỗ. Mỗi khu một loại thử thách. Mỗi khu đánh có
**30–120 quái theo từng đợt** (dùng công nghệ đàn quái đã thử ở Giai đoạn 1), vì game là chém
quái số lượng lớn.

```
Chuyến đi săn (~20–25 phút, 1 vùng đất)
 Vùng đất: ~10 khu ngoài trời, người chơi chọn đường đi
  ├─ Bãi săn: các đợt quái, rơi Cảm Hứng + nguyên liệu
  ├─ Cây nguyên liệu: mọc ngẫu nhiên ở khu xa (tỉ lệ gặp, mục 6B)
  ├─ Tổ tinh anh: quái mạnh, bắt sống được thì ra nguyên liệu Hoàng Kim
  ├─ Lùm cây bí mật: món miễn phí + xu, luôn có 1 cây nguyên liệu
  ├─ Lửa trại: hồi 3 tim (nấu lẩu chung: kế hoạch)
  └─ BOSS vùng → nguyên liệu huyền thoại

Sau lượt: Xu Bạc + trang thực đơn tìm được → Sổ Thực Đơn (tiến trình vĩnh viễn)
```

### Trong màn (30 giây đầu phải thấy build hình thành)
- Giết quái → **Hứng Bếp** (điểm kinh nghiệm). Đầy thanh Hứng Bếp → bếp dọn **3 đĩa úp nắp chuông**, chọn 1 món để ăn ngay (chi tiết ở mục 3).
- Quái rơi **nguyên liệu** (mang vị) vào **Nồi Nấu** (mục 3A). Tinh anh rơi **Nguyên liệu Hoàng Kim** (bản nâng cấp hiếm).
- Mỗi người có túi riêng, nhưng **nồi là của chung**.

### Lửa trại
- **Đang có:** phòng Lửa trại hồi 3 tim.
- *(kế hoạch, coop)* **Món chung (lẩu):** cả đội góp nguyên liệu, mỗi người một mini-game sơ chế
  (canh nhịp cắt ngòi, xả điện, quạt lửa...). Ai trượt thì nồi nổ.
- Vị kết hợp với nhau qua **Bánh Xe Vị** (mục 3.4), không dùng cộng hưởng 2/4/6.

## 3. Hệ thống build: "Săn gì, ăn nấy"

**Bối cảnh:** Cuốn *Thực Đơn Tối Thượng* của vị đầu bếp huyền thoại đã bị xé nát, các trang rơi
khắp thế giới và bị quái nguyên liệu canh giữ. Mỗi chuyến đi săn là một ván chơi. Trong ván,
đầu bếp **nấu và ăn ngay** để mạnh lên. Cuối ván, nấu được món huyền thoại thì **tìm lại một
trang thực đơn**, giữ vĩnh viễn.

Không có thẻ bài. Mọi lựa chọn build đều là **món ăn được dọn lên đĩa**.

### 3.1 Khoảnh khắc chọn món: "Mở nắp chuông"

Khi đầu bếp có **Cảm Hứng** (đầy thanh Hứng Bếp nhờ giết quái), một chiếc bếp mini hiện ra bên
cạnh và dọn lên **3 đĩa món ăn được úp nắp chuông bạc**. Người chơi chọn 1 đĩa để nấu và ăn
ngay, nhận hiệu ứng tới hết ván.

- Nắp chuông nhấc lên mới thấy món. **Loại đĩa cho biết độ quý:**

| Đĩa | Hạng món | Tỉ lệ gốc | Sức mạnh |
|---|---|---|---|
| Đĩa gỗ | Bình Dân | 60% | 1x |
| Đĩa sứ xanh | Đặc Sản | 28% | 1.5x |
| Đĩa bạc | Cao Cấp | 10% | 2.2x, thêm hiệu ứng phụ |
| Đĩa vàng | Huyền Thoại | 2% | đổi hẳn lối chơi |

- Nắp nhấc lên bung ánh tím hoặc ánh vàng, có tiếng chuông và rung màn hình. Đây là **cảm giác
  gacha**, nằm ngay trong động tác dọn món chứ không phải mở thẻ.
- **Bảo đảm:** 8 lần liền không ra đĩa bạc thì lần thứ 9 chắc chắn ra đĩa bạc.
- Coop không dừng game được: người đang chọn món được **hơi nóng của bếp che chắn** (khiên, tối
  đa 8 giây, hết giờ tự ăn đĩa bên trái). Những người khác vẫn đánh tiếp.

### 3.2 Săn gì, ăn nấy (điểm khác biệt)

**Món được dọn lên phụ thuộc vào nguyên liệu trong giỏ.** Săn nhiều Anh Đào Bùng Nổ thì món vị
Nổ xuất hiện nhiều. Săn Bắp Sấm Sét thì ra món vị Điện.

- Trên bản đồ, quái, thú và cây hiện rõ mang nguyên liệu gì (biểu tượng nhỏ trên đầu), nên người
  chơi **chủ động chọn hái cây nào, săn con nào để lái build** chứ không phó mặc may rủi
  (cách hái và bắt ở mục 4).
- Nguyên liệu Tươi Sống và Hoàng Kim (bắt sống, hái khéo) nâng loại đĩa tiếp theo (mục 4.2).
- *(kế hoạch)* Ở lửa trại giữa các màn, người chơi tự **chọn công thức** trong Sổ Thực Đơn để nấu từ giỏ
  nguyên liệu, có mini-game sơ chế (sai nhịp là nổ). Đây là cách lấy chính xác món mình muốn,
  không cần may mắn.

### 3.3 Các loại món

Ăn món ở Mở Nắp Chuông: món có hiệu lực tới hết ván, ăn lại thì lên cấp *Sơ → Ngon → Tuyệt Hảo*.
Mỗi món là **một cơ chế thật + một điều kiện hoặc cái giá** (mô tả ngắn: 1 dòng lợi, 1 dòng giá).

Hiện có **34 món** trong ván: 18 Khai Vị (3 mỗi vị, **mang vị**), 4 Món Chính, 4 Đồ Uống,
8 Tráng Miệng (có 3 món tim / giáp / lăn né). Ví dụ:
- *Lightning Corn*: sét nhảy 1/2/5 quái; không còn quái để nhảy thì dồn vào mục tiêu x2.5–x4.
- *Blast Cherry*: xác quái nổ, càng đông quái quanh càng mạnh; xác lẻ loi thì xịt.
- *Magma Beef Pie*: +tim, mỗi tim -5% sát thương.

Mỗi đầu bếp chỉ nấu Khai Vị của **2 vị riêng** (kề nhau trên Bánh Xe Vị), Món Chính / Đồ Uống /
Tráng Miệng thì ai cũng nấu được. Ghép đội = ghép vị.

### 3.4 Bánh Xe Vị (thay cho cộng hưởng 2/4/6)

Vòng vị: **Nổ – Cay – Ngọt – Chua – Umami – Điện** (rồi quay lại Nổ). Nguồn vị = món Khai Vị
trên khay + trường phái dụng cụ đang cầm (tính 1).

- **Ghép vị (fusion):** có cả hai vị thì mở một cơ chế, mạnh theo vị ít hơn.
  - 6 cặp kề nhau: Firecracker (Nổ+Cay), Caramel Chili (Cay+Ngọt), Sweet & Sour (Ngọt+Chua),
    Ceviche (Chua+Umami), Dashi Spark (Umami+Điện), Popcorn Storm (Điện+Nổ).
  - 3 cặp đối nghịch (*Clash*): Pickle Bomb (Nổ+Chua), Maillard Crust (Cay+Umami), Sugar Rush (Ngọt+Điện).
- **Át Vị:** một vị có ≥3 nguồn và nhiều hơn gấp đôi mọi vị khác → thưởng lớn kèm nhược điểm:
  Big Bang, Ghost Pepper, Sugar High, Puckered, Kokumi, Overcharged.

Người chơi chọn giữa **dàn trải để ghép** hay **dồn một vị để Át**.

### 3.5 Cao trào của ván: nấu Món Huyền Thoại = tìm lại trang thực đơn

Đây là chỗ build gặp chủ đề chính của game:

- **Món Huyền Thoại** (giống tiến hoá vũ khí của Vampire Survivors): có đủ 2 món nhất định ở cấp
  *Tuyệt Hảo* + nguyên liệu boss → nấu thành món huyền thoại cực mạnh. Ví dụ:
  - *Gỏi Ngòi Nổ* (Tuyệt Hảo) + *Mì Quạt Gió* (Tuyệt Hảo) + Thịt Bò Dung Nham →
    **Bít Tết Pháo Hoa**: mỗi nhát chém bắn ra một vệt pháo hoa nổ dọc đường.
  - *Chả Giò Tụ Điện* (Tuyệt Hảo) + *Cá Kiếm Áp Chảo* (Tuyệt Hảo) + Xúc Tu Vực Thẳm →
    **Mực Nướng Bão Dao**: lưỡi dao xoay quanh người, chạm quái thì phóng sét.
- Lần đầu nấu được một món huyền thoại → **tìm lại trang đó của Thực Đơn Tối Thượng**: lưu vĩnh
  viễn trong Sổ Thực Đơn, mở **thưởng chỉ số vĩnh viễn** (lần đầu ăn), và từ ván sau món đó có
  thể xuất hiện trên đĩa vàng.
- Mỗi vùng đất giấu khoảng 8 trang. Gom đủ các trang của vùng thì **mở vùng đất tiếp theo**.
  Mục tiêu cuối cùng là khôi phục toàn bộ thực đơn.

### 3.6 Món Đôi (chỉ coop): hai đầu bếp cùng nấu

Khi hai người **khác nhau** có vị phù hợp, bếp dọn ra một **Món Đôi** cho cả hai cùng ăn (giống
"Duo Boon" của Hades):
- Người A thiên Điện + người B thiên Nổ → **Bỏng Ngô Sấm Rền**: sét của A làm quái phát nổ, vụ nổ
  của B phóng sét.
- Người A thiên Ngọt + người B thiên Cay → **Lẩu Thái Chua Cay**: vệt lửa của B hồi máu cho A.

→ Người chơi có lý do bàn nhau "mày săn bắp đi, tao săn anh đào". Một số trang thực đơn **chỉ tìm
được bằng Món Đôi**, nên chơi coop có phần thưởng riêng.

### 3.7 Chống xui

- **Gọi món khác:** 3 lần mỗi ván, dọn lại 3 đĩa mới (mua thêm lượt ở Chợ Gia Vị).
- **Không ăn món này:** 2 lần mỗi ván, gạch hẳn một món khỏi thực đơn của ván đó.
- **Nhịn:** không ăn gì, nhận xu.
- **Săn có chủ đích:** như mục 3.2, người chơi luôn có cách lái build theo ý mình.

### 3.8 Ví dụ các build người chơi sẽ tự tìm ra

| Build | Món chủ chốt | Cách chơi |
|---|---|---|
| Bom Dây Chuyền | Gỏi Ngòi Nổ, Xác Bom, Nổ 6 | gom quái thành cụm rồi kích nổ một lần |
| Thần Sấm | Chả Giò Tụ Điện, Cá Kiếm Áp Chảo, Điện 4 | đánh nhanh, sét lan khắp màn |
| Hoả Ngục | Ớt Xào Lăn, Trà Gừng Bùng Cháy | chạy vòng, quái tự cháy chết |
| Bếp Trưởng Hồi Máu | Ngọt 4, Lẩu Đoàn Kết | hỗ trợ trong coop, giữ cả đội sống |
| Sát Thủ Sushi | món chí mạng, Sinh Tố Sấm, Umami 4 | chuyên diệt tinh anh và boss |
| Axit Tan Chảy | Chua 6, Nước Lẩu Nóng | đứng giữ chỗ, quái tan dần |

### 3.9 Số lượng món lúc ra mắt (đủ cho 1 vùng)

Khoảng 60 món: 30 Khai Vị (5 món mỗi vị), 12 Món Chính, 6 Đồ Uống, 8 Tráng Miệng, 4 Món Chung.
Thêm 6 Món Huyền Thoại và 6 Món Đôi, tổng cộng 12 trang thực đơn để tìm. Mỗi vùng đất mới bổ sung
khoảng 15 món và 8–12 trang.

## 3A. Nồi Nấu (Cook Pot): nấu là quyết định của người chơi

> **ĐÃ BỎ (2026-12-03).** Nồi giữ F trong ván bị bỏ: ăn món đã đổi cách đánh, thêm nồi chỉ rối.
> Nguyên liệu nhặt trong ván giờ (1) nạp Hứng Bếp, (2) làm món cùng vị ra nhiều hơn khi mở chuông,
> (3) mang về Kho để nấu ở **Nồi Làng** (mục 7.2). Phần dưới giữ lại để tham khảo.

> Thay cho **Chuỗi Nấu 5 bước** (mỗi nhát chém là một bước nấu), đã bỏ tháng 11/2026: chém tự
> động thành bước nấu khiến người chơi không thấy mình đang quyết định gì. Giờ **chém chỉ là
> chém**, còn nấu là một hành động riêng, chọn lúc nào làm.

### 3A.1 Vòng lặp
- Quái rơi **nguyên liệu mang vị** (theo loại quái). Nhặt vào **nồi 5 ô** ở đáy màn hình.
- **Giữ F (tay cầm: B) rồi thả** để nấu. Vị trội trong nồi quyết định kiểu món nổ ra; nồi đầy
  đánh mạnh hơn nhiều. Nấu sớm = ít vị, chờ đầy nồi = món to nhưng phải sống sót lâu hơn.
- Bộ vị trong nồi **khớp một công thức trong Sổ Menu** → ra món hiếm của công thức đó.

### 3A.2 Độ chín (thanh canh giờ hiện các vùng)
| Thả lúc (giây giữ) | Độ chín | Sức mạnh |
|---|---|---|
| dưới 0.5 | huỷ | — |
| 0.5 – 0.95 | Tái | x0.8 |
| 0.95 – 1.3 | **Vừa** | **x1.5** |
| 1.3 – 1.9 | Chín | x1 |
| từ 1.9 | Cháy | x0.35, hỏng công thức |

### 3A.3 Sơ chế
Nguyên liệu **cùng vị với trường phái** của dụng cụ đang cầm vào nồi đã sơ chế (viền vàng) và
**tính 2 phần**. Chọn trường phái = chọn mình muốn nấu vị gì.

### 3A.4 Đặc Sản Vùng
Tìm đủ mọi trang công thức của một chương Sổ Menu → mở vĩnh viễn một kỹ thuật đổi luật Nồi Nấu:

| Chương | Đặc Sản | Hiệu ứng |
|---|---|---|
| 1 | Cherry Mines | món Vừa thả 3 quả mìn |
| 2 | Whirlpool | hút quái lại trước khi nổ |
| 3 | Live Wire | mỗi ô đã sơ chế phóng sét 1 quái |
| 4 | Charcoal | món Cháy thành vũng lửa, đủ sức mạnh |
| 5 | Flash Freeze | làm chậm 50% |
| 6 | Second Helping | cứ món thứ 3 hồi máu |
| 7 | Thousand Flavors | vùng Vừa rộng thêm 50% |

### 3A.5 Dụng cụ vẫn có chiêu riêng
Mỗi dụng cụ giữ khoảnh khắc riêng (Chảo: nhát đủ nhiệt · Xiên: kết liễu khi xiên ≥3 quái ·
Muôi: kết liễu khi muôi đầy · Dao Sushi: 3 nhát đúng nhịp), báo bằng vòng tia lửa + tiếng "ting".

## 3B. Cây Món Ăn (cây công thức thất lạc)

> **Ghi chú 2026-12:** mục này viết khi còn Chuỗi Nấu. Trong code, công thức giờ là **bộ vị bỏ vào
> Nồi Nấu** (mục 3A.1), chương đủ trang mở Đặc Sản (mục 3A.4). Món Tủ chưa làm.


Mỗi vùng đất có một **cây công thức** trong Sổ Thực Đơn. Mỗi ô là một **trang thực đơn thất lạc**
= một **quy trình Chuỗi Nấu** (mục 3A). Tìm được món cha thì **mở câu đố** của món con. Lần đầu
nấu thành công mỗi món → **thưởng chỉ số vĩnh viễn**.

### 3B.1 Bốn tầng món

| Tầng | Tên | Quy trình | Nguyên liệu | Mở khi | Thưởng vĩnh viễn |
|---|---|---|---|---|---|
| T1 | **Món Khai Mở** | 3–4 bước | 1 loại | có sẵn câu đố | nhỏ (+1 tim, +5%...) |
| T2 | **Món Kết Hợp** | 5 bước | 2 loại | đã nấu 2 món T1 cha | vừa |
| T3 | **Món Huyền Thoại** | 6 bước | 2 loại + **nguyên liệu boss** | đã nấu 2 món T2 cha | lớn + hiệu ứng nổ riêng trong ván |
| T4 | **Đại Tiệc** (chỉ coop) | 8–12 bước, **Nấu Tiếp Sức** | nhiều loại | đã nấu 2 món T3 | rất lớn + danh hiệu |

### 3B.2 Cây món vùng 1: Rừng Pháo Hoa

Nguyên liệu vùng 1: **Anh Đào Bùng Nổ** (Nổ), **Bắp Sấm Sét** (Điện), **Ớt Hoả Long** (Cay),
**Nấm Ru Ngủ** (Umami). Boss: **Bò Dung Nham** (Thịt Bò Dung Nham).

```
T1   ①Gỏi Anh Đào Nổ    ②Bỏng Ngô Sấm      ③Xiên Ớt Rồng      ④Súp Nấm Ru Ngủ
          │   └──────┬──────┘   │    └──────┬───────┘    │
          │          │          └───────────┼────────────┤
          └────┬─────┼──────────────┐       │            │
T2        ⑤Đĩa Bom Sấm   ⑥Xào Pháo Ớt   ⑦Lẩu Nấm Bão   ⑧Xiên Nấm Rồng
            (①+②)          (①+③)          (②+④)          (③+④)
               └─────┬───────┘               └──────┬───────┘
T3      ⑨Bít Tết Pháo Hoa Dung Nham        ⑩Lẩu Dung Nham Gầm Thét
             (⑤+⑥ + Thịt Bò Dung Nham)        (⑦+⑧ + Thịt Bò Dung Nham)
                         └──────────────┬──────────────┘
T4 (coop)                    ⑪Đại Tiệc Rừng Pháo Hoa
```

| # | Món (tiếng Anh) | Quy trình Chuỗi Nấu | Vĩnh viễn |
|---|---|---|---|
| ① | Gỏi Anh Đào Nổ (*Cherry Pop Salad*) | Chặt(Anh Đào) → Rắc Gia Vị → Bày Đĩa | +1 Tim |
| ② | Bỏng Ngô Sấm (*Thunder Popcorn*) | Thái Lát(Bắp) → Tung Chảo(Bắp) → Rắc Gia Vị → Bày Đĩa | +5% Chí mạng |
| ③ | Xiên Ớt Rồng (*Dragon Chili Skewer*) | Xiên(Ớt) → Áp Chảo → Bày Đĩa | +8% Tốc độ |
| ④ | Súp Nấm Ru Ngủ (*Lullaby Shroom Soup*) | Thái Lát(Nấm) → Hầm → Rắc Gia Vị(Nấm) → Bày Đĩa | +6% Đỡ đòn |
| ⑤ | Đĩa Bom Sấm (*Thunderbomb Platter*) | Chặt(Anh Đào) → Thái Lát(Bắp) → Flambé → Rắc Gia Vị(Anh Đào) → Bày Đĩa | +10% Sức mạnh |
| ⑥ | Xào Pháo Ớt (*Firecracker Stir-Fry*) | Chặt(Anh Đào) → Xiên(Ớt) → Áp Chảo → Rắc Gia Vị(Ớt) → Bày Đĩa | +1 Tim |
| ⑦ | Lẩu Nấm Bão (*Storm Shroom Hotpot*) | Thái Lát(Bắp) → Thái Lát(Nấm) → Hầm → Rắc Gia Vị(Bắp) → Bày Đĩa | +5% Chí mạng |
| ⑧ | Xiên Nấm Rồng (*Dragon Shroom Skewers*) | Xiên(Ớt) → Xiên(Nấm) → Áp Chảo → Rắc Gia Vị → Bày Đĩa | +10% Nhanh nhẹn |
| ⑨ | Bít Tết Pháo Hoa Dung Nham (*Magma Firework Steak*) | Chặt(Anh Đào) → Xiên(Ớt) → Áp Chảo(Thịt Bò) → Flambé → Rắc Gia Vị(Anh Đào) → Bày Đĩa | +2 Tim, +10% Sức mạnh |
| ⑩ | Lẩu Dung Nham Gầm Thét (*Roaring Magma Hotpot*) | Thái Lát(Bắp) → Xiên(Nấm) → Hầm(Thịt Bò) → Tung Chảo → Rắc Gia Vị(Ớt) → Bày Đĩa | +15% Tốc độ, +5% Chí mạng |
| ⑪ | Đại Tiệc Rừng Pháo Hoa (*Grove Grand Feast*) | 8 bước tiếp sức, cần kỹ thuật gốc của **4 họ vũ khí khác nhau** (mục 3C) | +2 Tim, +15% Sức mạnh, +10% Nhanh nhẹn, danh hiệu *Bếp Trưởng Rừng Pháo Hoa* |

Mỗi vùng sau có cây riêng cùng khung 4 tầng (4 món T1, 4 món T2, 2 món T3, 1 món T4 = **11 trang**).
6 vùng = **66 trang thực đơn** để sưu tầm.

### 3B.3 Món Tủ: dùng cây món để chọn lối chơi trước mỗi ván

- Trước khi vào ván, chọn **1 món đã tìm được làm Món Tủ**: Chuỗi Nấu khởi đầu được nạp sẵn quy
  trình của món đó, và nguyên liệu của nó rơi nhiều hơn trong ván.
- Món T3 làm Món Tủ thì có cả **hiệu ứng huyền thoại** ngay từ đầu, nhưng vẫn phải săn đủ nguyên
  liệu boss mới kích hoạt được.
- → Cây món vừa là **bộ sưu tập** vừa là **cách chọn build trước trận**.

## 3C. Cây Vũ Khí (Dụng Cụ Bếp)

> **Ghi chú 2026-12:** chỗ nào nhắc "bước Chuỗi Nấu", "Món Hoàn Thành", "đổi tay trong chuỗi"
> là thiết kế cũ, chưa chuyển sang Nồi Nấu. Phần đang chạy thật xem mục 3C.10.


Vũ khí là **dụng cụ bếp**. Mỗi vũ khí quyết định **cách chém** (số nhát, tốc độ, tầm), **2 Kỹ
Thuật Gốc** (mạnh hơn +25% và có hình ảnh riêng khi dùng trong Chuỗi Nấu), và **độ dài Chuỗi Nấu
khởi đầu**. Kỹ thuật không phải gốc vẫn dùng được, chỉ không có thưởng.

### 3C.1 Sáu họ vũ khí: mỗi họ một cơ chế riêng

Mỗi vũ khí có 4 thứ riêng:
1. **Cơ chế riêng:** cách điều khiển đặc trưng mà vũ khí khác không có.
2. **Công dụng:** vai trò trong trận.
3. **Trạng thái để lại** trên quái.
4. **Kích nổ** trạng thái của 2 vũ khí khác (mục 3C.2).

---

**🔪 DAO PHAY (Cleaver): "Nhịp Băm", tăng tốc khi giữ chuột**
- **Cơ chế riêng:** giữ chuột thì băm **nhanh dần** (tối đa x2 tốc độ sau 2 giây). Thả chuột rồi
  bấm lại ngay thì ra **Băm Nát**: một nhát chém nặng, sức mạnh theo số nhát vừa băm.
- **Công dụng:** dọn quái đông trước mặt, sát thương đều tay.
- **Để lại: Thái Lát** (*Sliced*): mỗi nhát +1 tầng, tối đa 5 tầng.
- **Kích nổ:** Xâu Que (của Xiên Nướng), Ướp Rượu (của Bình Lắc).
- **Kỹ Thuật Gốc:** Chặt, Thái Lát.

**🍳 CHẢO GANG (Iron Pan): "Nhiệt Chảo" + đỡ đạn**
- **Cơ chế riêng:**
  - Mỗi nhát trúng làm **chảo nóng dần**. Chảo đỏ rực thì nhát tiếp theo là **Đập Chảo**: sóng
    xung kích lớn, nhiệt về 0.
  - **Giữ Shift (LB) = giơ chảo đỡ:** chặn và **phản đạn** (tia sét của Bắp, giọt lệ của Hành...)
    về phía quái. Đây là vũ khí duy nhất phản được đạn.
- **Công dụng:** đỡ đòn, gây choáng, bảo vệ đồng đội khỏi quái bắn xa.
- **Để lại: Dần Mềm** (*Tenderized*): quái choáng 1 giây, bị đánh thêm sát thương.
- **Kích nổ:** Ướp Rượu (Bình Lắc), Đánh Dấu (Dao Sushi).
- **Kỹ Thuật Gốc:** Áp Chảo, Tung Chảo.

**🍢 XIÊN NƯỚNG (Grill Spear): "Xâu Que", nối quái thành chuỗi**
- **Cơ chế riêng:**
  - Đâm xuyên, quái bị đâm **bị xâu vào que** (tối đa 8 con): chúng bị **nối với nhau**, đánh
    một con thì cả xâu cùng chịu một phần sát thương.
  - **Bấm Shift (LB) = ném cả xâu** như một quả lao, kéo theo cả 8 con đập vào bầy khác.
- **Công dụng:** gom quái, đánh xa theo đường thẳng, kéo quái khỏi đồng đội.
- **Để lại: Xâu Que** (*Skewered*).
- **Kích nổ:** Ngấm Nước Dùng (Muôi Lẩu), Thái Lát (Dao Phay).
- **Kỹ Thuật Gốc:** Xiên, Flambé.

**🥄 MUÔI LẨU (Hotpot Ladle): "Vũng Nước Dùng" trên mặt đất**
- **Cơ chế riêng:**
  - Mỗi nhát múc tạt ra một **vũng nước dùng** nằm lại trên đất 6 giây (tối đa 3 vũng).
  - Đồng đội đứng trong vũng được **hồi máu dần và chạy nhanh hơn**; quái đứng trong vũng bị
    chậm.
  - **Bấm Shift (LB) = khuấy nồi:** tất cả vũng sôi lên cùng lúc.
- **Công dụng:** khống chế khu vực, hỗ trợ cả đội, giữ chỗ khi bị vây.
- **Để lại: Ngấm Nước Dùng** (*Soaked*).
- **Kích nổ:** Thái Lát (Dao Phay), Dần Mềm (Chảo Gang).
- **Kỹ Thuật Gốc:** Hầm, Rắc Gia Vị.

**🍣 DAO SUSHI (Sushi Blade): "Nhịp Chuẩn" + lướt chém**
- **Cơ chế riêng:**
  - Có **vạch nhịp** nhỏ dưới chân. Chém đúng nhịp thì **chắc chắn chí mạng** và lộ ra
    **thớ thịt** (điểm yếu) của quái.
  - **Bấm Shift (LB) = Lướt Thái:** lướt xuyên qua cả hàng quái, chém tất cả trên đường đi, không bị
    trúng đòn khi đang lướt.
- **Công dụng:** diệt quái tinh anh và boss, kết liễu, cơ động cao. Khó chơi nhưng mạnh.
- **Để lại: Đánh Dấu Thớ** (*Marked*): quái nhận thêm 30% sát thương chí mạng từ mọi người.
- **Kích nổ:** Dần Mềm (Chảo Gang), Xâu Que (Xiên Nướng).
- **Kỹ Thuật Gốc:** Thái Lát, Bày Đĩa.

**🍸 BÌNH LẮC (Cocktail Shaker): "Lắc Bình", tích lực rồi ném**
- **Cơ chế riêng:**
  - **Giữ chuột = lắc bình:** càng lắc lâu, chai ném ra càng to và nổ càng rộng (3 mức).
  - Mỗi chai để lại một vệt rượu trên đất. Vệt rượu **bắt lửa** từ bất kỳ đòn lửa nào của cả
    đội.
- **Công dụng:** đánh xa, sát thương diện rộng theo đợt, đặt bẫy cho đồng đội kích nổ.
- **Để lại: Ướp Rượu** (*Marinated*): dễ cháy, dễ dẫn điện.
- **Kích nổ:** Ngấm Nước Dùng (Muôi Lẩu), Đánh Dấu Thớ (Dao Sushi).
- **Kỹ Thuật Gốc:** Rắc Gia Vị, Flambé.

---

| Họ | Cơ chế riêng | Công dụng | Để lại | Kích nổ | Chuỗi Nấu đầu |
|---|---|---|---|---|---|
| Dao Phay | băm nhanh dần, Băm Nát | dọn đông, đều tay | Thái Lát | Xâu Que, Ướp Rượu | 4 bước |
| Chảo Gang | nhiệt chảo, **đỡ & phản đạn** | đỡ đòn, choáng | Dần Mềm | Ướp Rượu, Đánh Dấu | 3 bước |
| Xiên Nướng | xâu 8 con, **ném cả xâu** | gom quái, đánh xa | Xâu Que | Ngấm Nước Dùng, Thái Lát | 4 bước |
| Muôi Lẩu | **vũng nước dùng** trên đất | khống chế, hỗ trợ | Ngấm Nước Dùng | Thái Lát, Dần Mềm | 4 bước |
| Dao Sushi | **chém đúng nhịp**, Lướt Thái | diệt boss, kết liễu | Đánh Dấu Thớ | Dần Mềm, Xâu Que | 5 bước |
| Bình Lắc | **lắc tích lực**, ném chai | đánh xa, đặt bẫy | Ướp Rượu | Ngấm Nước Dùng, Đánh Dấu | 4 bước |

### 3C.2 Combo giữa các vũ khí: "Món Chớp Nhoáng"

Khi một vũ khí **kích nổ** trạng thái do vũ khí khác để lại, phản ứng đó thành một **Món Chớp
Nhoáng**. Mỗi trạng thái bị đúng **2 vũ khí** kích nổ, nên mỗi vũ khí nối được với **4 vũ khí
khác**. Có tổng cộng **12 Món Chớp Nhoáng**:

| Trạng thái (do ai để lại) ↓ · Vũ khí kích nổ → | Món Chớp Nhoáng | Hiệu ứng |
|---|---|---|
| **Thái Lát** (Dao Phay) · **Xiên Nướng** | Thịt Xiên Cuộn (*Rolled Kebab*) | các lát thịt bay dọc theo cây xiên, mỗi tầng Thái Lát = thêm 1 nhát xuyên hàng |
| **Thái Lát** (Dao Phay) · **Muôi Lẩu** | Lẩu Nhúng (*Shabu-Shabu*) | quái mất máu theo số tầng Thái Lát, đồng đội trong vũng được hồi máu |
| **Dần Mềm** (Chảo Gang) · **Muôi Lẩu** | Hầm Nhừ (*Slow Braise*) | quái choáng bị "hầm nhừ": phá giáp, chậm 60% |
| **Dần Mềm** (Chảo Gang) · **Dao Sushi** | Lọc Phi Lê (*Fillet*) | kết liễu quái dưới 30% máu, **rơi nguyên liệu Tươi Sống** |
| **Xâu Que** (Xiên Nướng) · **Dao Phay** | Cắt Khúc Xiên (*Kebab Chop*) | một nhát chặt trúng **cả xâu 8 con cùng lúc** |
| **Xâu Que** (Xiên Nướng) · **Dao Sushi** | Sashimi Xiên (*Skewer Sashimi*) | Lướt Thái dọc cây xiên, chí mạng chắc chắn từng con |
| **Ngấm Nước Dùng** (Muôi Lẩu) · **Xiên Nướng** | Lẩu Xiên Que (*Hotpot Skewer*) | quái ngấm nước bị hút về cây xiên, xâu được 12 con thay vì 8 |
| **Ngấm Nước Dùng** (Muôi Lẩu) · **Bình Lắc** | Cocktail Sôi (*Boiling Cocktail*) | vũng nước dùng sôi, lan rộng gấp đôi, bỏng liên tục |
| **Đánh Dấu Thớ** (Dao Sushi) · **Chảo Gang** | Đập Thớ (*Tenderize Smash*) | Đập Chảo vào chỗ đánh dấu: chí mạng x3 cả vùng |
| **Đánh Dấu Thớ** (Dao Sushi) · **Bình Lắc** | Cocktail Nhắm Trúng (*Homing Cocktail*) | chai tự bay vào mọi con bị đánh dấu trong tầm |
| **Ướp Rượu** (Bình Lắc) · **Dao Phay** | Gỏi Trộn (*Tossed Ceviche*) | quái ướp bị băm thì văng nước axit, ăn mòn quái xung quanh |
| **Ướp Rượu** (Bình Lắc) · **Chảo Gang** | Flambé Bùng (*Flambé Burst*) | Đập Chảo vào quái ướp: **nổ lửa lớn**, vệt rượu gần đó bắt lửa dây chuyền |

Vũ khí nào nối với vũ khí nào (mũi tên = "để lại trạng thái cho ... kích nổ"):

```
Dao Phay   ──Thái Lát──────▶ Xiên Nướng, Muôi Lẩu
Chảo Gang  ──Dần Mềm───────▶ Muôi Lẩu, Dao Sushi
Xiên Nướng ──Xâu Que───────▶ Dao Phay, Dao Sushi
Muôi Lẩu   ──Ngấm Nước Dùng▶ Xiên Nướng, Bình Lắc
Dao Sushi  ──Đánh Dấu Thớ──▶ Chảo Gang, Bình Lắc
Bình Lắc   ──Ướp Rượu──────▶ Dao Phay, Chảo Gang

Cặp kích nổ qua lại cho nhau: Dao Phay ⇄ Xiên Nướng · Chảo Gang ⇄ Dao Sushi
```

- **Vị nguyên liệu của bước đang đánh** được cộng vào Món Chớp Nhoáng: Flambé Bùng nạp vị Nổ thì
  nổ to hơn, Lẩu Nhúng nạp vị Điện thì giật điện cả vũng...
- Mỗi Món Chớp Nhoáng kích nổ trong một Chuỗi Nấu được tính **+5 khẩu phần** cho Món Hoàn Thành.

### 3C.3 Combo một mình: mang 2 dụng cụ, đổi tay

- Mỗi người mang **1 dụng cụ chính + 1 dụng cụ phụ**. Bấm **Q** (hoặc lăn chuột) để đổi.
- **Đòn Đổi Tay:** đổi dụng cụ ngay sau một nhát chém thì ra một đòn chuyển tiếp miễn phí, và đòn
  đó **luôn kích nổ** trạng thái hợp với dụng cụ mới. Ví dụ: Bình Lắc ném chai (Ướp Rượu) → đổi
  sang Chảo Gang → Đổi Tay đập xuống = **Flambé Bùng** ngay lập tức.
- **Chuỗi Nấu tự đổi tay:** bước nào là Kỹ Thuật Gốc của dụng cụ phụ thì tự rút dụng cụ phụ ra
  đánh, rồi cất lại. Một Chuỗi Nấu như
  `Thái Lát (Dao Phay) → Xiên (Xiên Nướng) → Chặt (Dao Phay) → ...`
  tự động thành một combo đổi vũ khí liên hoàn, kích nổ Cắt Khúc Xiên giữa chuỗi.
- Đổi tay **không làm ngắt** Chuỗi Nấu.

### 3C.4 Combo coop: trạng thái của người này, người kia kích nổ

- Trạng thái trên quái **dùng chung cho cả đội**: người A cầm Bình Lắc ướp rượu cả bầy, người B
  cầm Chảo Gang lao vào đập là Flambé Bùng.
- Cộng với **Nấu Tiếp Sức** (mục 3A.5), đội 4 người với 4 vũ khí khác nhau có thể nối 3–4 Món
  Chớp Nhoáng trong một Chuỗi Nấu chung.
- Gợi ý đội hình:

| Đội hình | Vũ khí | Vòng combo |
|---|---|---|
| **Lò Lửa** | Bình Lắc + Chảo Gang + Dao Phay | ướp rượu → Flambé Bùng → băm Gỏi Trộn |
| **Xiên Que** | Muôi Lẩu + Xiên Nướng + Dao Sushi | vũng nước dùng → Lẩu Xiên Que 12 con → Sashimi Xiên |
| **Đồ Tể** | Dao Phay + Xiên Nướng | Thái Lát ↔ Xâu Que kích nổ qua lại liên tục |
| **Săn Boss** | Chảo Gang + Dao Sushi + Muôi Lẩu | Dần Mềm → Lọc Phi Lê, Đánh Dấu → Đập Thớ, Hầm Nhừ phá giáp |

### 3C.5 Nhánh nâng cấp thay đổi phản ứng

Nhánh T2/T3 ở mục 3C.6 không chỉ cộng sát thương mà **đổi hoặc mở rộng phản ứng**. Ví dụ:
- *Dao Phay Sấm*: Thái Lát giờ cũng dẫn điện, nên **Bình Lắc kích nổ được Thái Lát** (thêm một đường
  nối mới).
- *Chảo Trọng Lực*: Tung Chảo hút quái nên mọi trạng thái của quái bị hút **gom về một điểm**,
  Món Chớp Nhoáng tiếp theo trúng cả cụm.

### 3C.6 Cây nâng cấp mỗi họ: 1 gốc → 2 nhánh → 2 huyền thoại

Mỗi nhánh gắn với một **nguyên liệu dùng để rèn**, nên vũ khí cũng là lý do để săn nguyên liệu.

```
                         ┌─ Nhánh A (T2) ── Huyền thoại A (T3)
   Vũ khí gốc (T1) ──────┤
                         └─ Nhánh B (T2) ── Huyền thoại B (T3)
```

**Dao Phay**

| Tầng | Vũ khí | Rèn bằng | Hiệu ứng thêm |
|---|---|---|---|
| T1 | Dao Phay Thợ Săn (*Hunter's Cleaver*) | có sẵn | — |
| T2-A | Dao Phay Sấm (*Thunder Cleaver*) | 20 Bắp Sấm Sét + 1 Bắp Hoàng Kim | Thái Lát phóng thêm vòng cung sét |
| T3-A | Đồ Tể Bão Tố (*Stormbutcher*) | T2-A + 3 Xúc Tu Vực Thẳm | trọn chuỗi thì sét đánh xuống **mọi** con đã trúng trong chuỗi |
| T2-B | Dao Phay Than Hồng (*Ember Cleaver*) | 20 Ớt Hoả Long + 1 Ớt Hoàng Kim | Chặt gây cháy |
| T3-B | Dao Núi Lửa (*Volcano Cleaver*) | T2-B + 3 Thịt Bò Dung Nham | nhát chặt để lại vết nứt dung nham trên đất |

**Chảo Gang**

| Tầng | Vũ khí | Rèn bằng | Hiệu ứng thêm |
|---|---|---|---|
| T1 | Chảo Gang Cũ (*Old Iron Pan*) | hạ boss vùng 1 | — |
| T2-A | Chảo Pháo Hoa (*Firework Wok*) | 20 Anh Đào + 1 Anh Đào Hoàng Kim | quái bị Tung Chảo **nổ khi rơi xuống** |
| T3-A | Chảo Siêu Tân Tinh (*Supernova Wok*) | T2-A + 3 Thịt Bò Dung Nham | Áp Chảo gọi một thiên thạch nhỏ |
| T2-B | Vỉ Nướng Sấm (*Thunder Griddle*) | 20 Bắp + 1 Bắp Hoàng Kim | Áp Chảo để lại vùng điện trên đất |
| T3-B | Chảo Trọng Lực (*Gravity Wok*) | T2-B + 3 Xúc Tu Vực Thẳm | Tung Chảo hút quái cả phòng về một điểm |

**Xiên Nướng**

| Tầng | Vũ khí | Rèn bằng | Hiệu ứng thêm |
|---|---|---|---|
| T1 | Xiên Tre (*Bamboo Skewer*) | tìm trong vùng 1 | — |
| T2-A | Xiên Rồng (*Dragon Spit*) | 20 Ớt + 1 Ớt Hoàng Kim | Flambé phun xa gấp đôi |
| T3-A | Xiên Phượng Hoàng (*Phoenix Spit*) | T2-A + 3 Thịt Bò | quái chết vì cháy hồi sinh thành lửa bay vào quái khác |
| T2-B | Xiên Lao Móc (*Harpoon Skewer*) | 20 Phi Lê Cá Kiếm + 1 bản Hoàng Kim | Xiên kéo quái về phía mình |
| T3-B | Lao Thủy Quái (*Leviathan Harpoon*) | T2-B + 3 Xúc Tu | Xiên phóng xuyên cả phòng, để lại dòng nước xoáy |

**Muôi Lẩu**

| Tầng | Vũ khí | Rèn bằng | Hiệu ứng thêm |
|---|---|---|---|
| T1 | Muôi Gỗ (*Wooden Ladle*) | mua ở Chợ Đen | — |
| T2-A | Muôi Nấm Mộng (*Dreamshroom Ladle*) | 20 Nấm + 1 Nấm Hoàng Kim | Hầm làm quái ngủ 2 giây |
| T3-A | Vạc Giấc Mơ (*Dream Cauldron*) | T2-A + 3 Xúc Tu | quái ngủ bị đánh thức thì nổ bào tử |
| T2-B | Muôi Mật Ong (*Honey Ladle*) | 20 Mật Ong + 1 Mật Hoàng Kim | Rắc Gia Vị hồi máu nhiều gấp đôi |
| T3-B | Muôi Sữa Ong Chúa (*Royal Jelly Ladle*) | T2-B + 3 Thịt Bò | đồng đội gục được hồi sinh ngay khi bạn trọn chuỗi |

**Dao Sushi**

| Tầng | Vũ khí | Rèn bằng | Hiệu ứng thêm |
|---|---|---|---|
| T1 | Dao Sushi Học Việc (*Apprentice Yanagiba*) | hạ boss vùng 2 | — |
| T2-A | Dao Ánh Trăng (*Moonlight Yanagiba*) | 20 Cá Kiếm + 1 bản Hoàng Kim | chí mạng lan sang con bên cạnh |
| T3-A | Nguyệt Thực (*Eclipse Blade*) | T2-A + 3 Xúc Tu | mỗi lần chém đúng nhịp +1 bước Chuỗi Nấu (tối đa +3) |
| T2-B | Dao Lọc Vực (*Abyss Fillet Knife*) | 20 Hành + 1 Hành Hoàng Kim | Bày Đĩa kết liễu quái dưới 20% máu |
| T3-B | Kiếm Bếp Trưởng (*Master Chef's Blade*) | T2-B + 3 Thịt Bò | mỗi con bị kết liễu cho thêm 1 khẩu phần x3 |

**Bình Lắc**

| Tầng | Vũ khí | Rèn bằng | Hiệu ứng thêm |
|---|---|---|---|
| T1 | Bình Lắc Thiếc (*Tin Shaker*) | hạ boss vùng 3 | — |
| T2-A | Bình Lắc Lửa (*Flaming Shaker*) | 20 Ớt + 1 Ớt Hoàng Kim | chai ném ra nổ thành vũng lửa |
| T3-A | Quầy Bar Hoả Ngục (*Inferno Bar*) | T2-A + 3 Thịt Bò | mỗi chai trúng tạo thêm 2 chai nhỏ |
| T2-B | Bình Lắc Băng (*Frost Shaker*) | 20 Kem Băng + 1 bản Hoàng Kim (vùng Lãnh Nguyên) | chai làm đóng băng |
| T3-B | Tháp Cocktail (*Cocktail Tower*) | T2-B + 3 Xúc Tu | ném 3 chai cùng lúc theo hình quạt |

### 3C.7 Rèn và nâng cấp ở đâu

- **Lò Rèn ở làng (giữa các ván):** rèn vũ khí T2, T3 bằng nguyên liệu Hoàng Kim và bộ phận boss
  mang về, cộng Xu Bạc. Đây là **tiến trình vĩnh viễn** song song với Sổ Thực Đơn.
- **Trong ván:**
  - Chọn **1 vũ khí** đã mở khoá khi bắt đầu.
  - **Mài Dao** ở lửa trại: cấp I → II → III, tăng sức mạnh Kỹ Thuật Gốc.
  - **Thức Tỉnh:** ở cấp III, trọn chuỗi đủ 10 lần trong ván thì vũ khí sáng lên và Chuỗi Nấu
    được thêm 1 bước.

### 3C.8 Vũ khí hợp món (nơi hai cây gặp nhau)

- Mỗi Món Huyền Thoại có một **dụng cụ hợp**. Nấu bằng đúng dụng cụ đó thì hiệu ứng nổ **mạnh
  gấp đôi**. Ví dụ *Bít Tết Pháo Hoa Dung Nham* hợp **Chảo Gang**, *Lẩu Dung Nham Gầm Thét* hợp
  **Muôi Lẩu**.
- Kỹ thuật gốc của vũ khí khiến một số quy trình dễ nấu hơn hẳn. Đổi vũ khí là đổi món dễ săn.
- Vòng lặp: **săn nguyên liệu → rèn vũ khí mới → mở được lối nấu mới → săn nguyên liệu khác**.

### 3C.9 Bốn họ vũ khí mới (tổng 10 họ)

Mỗi họ mới giữ đúng luật 3C.1: một cơ chế điều khiển riêng, một trạng thái để lại, và kích nổ
được trạng thái của vũ khí khác. Bốn họ mới **nối vào mạng combo cũ** chứ không đứng riêng: mỗi
họ mới kích nổ 1 trạng thái cũ + 1 trạng thái mới, và mỗi trạng thái mới bị 1 vũ khí cũ kích nổ.

**🥖 CÁN BỘT (*Rolling Pin*): "Lăn Bột", càng lăn càng to**
- **Cơ chế riêng:** giữ chuột thì đẩy cán bột lăn về trước như xe lu. Quái bị cuốn vào **dính
  thành một cục bột** to dần trước mặt (tối đa 12 con). Thả chuột: **Cán Mỏng**, đập cục bột xuống.
- **Phím phụ:** ném cả cục bột lăn đi như quả bowling.
- **Công dụng:** gom quái, mở đường giữa bầy đông.
- **Để lại: Cán Dẹt** (*Flattened*): quái dẹt lép như bánh, bị đánh thì **trượt đi như đĩa
  khúc côn cầu** và va vào quái khác.
- **Kỹ Thuật Gốc:** Chặt, Tung Chảo.

**🥚 PHỚI LỒNG (*Whisk*): "Đánh Bông", vẽ vòng tròn**
- **Cơ chế riêng:** giữ chuột và **xoay chuột (hoặc cần analog) thành vòng tròn**. Mỗi vòng xoay
  là một nấc gió, đủ 3 nấc thành **lốc xoáy bọt kem** đi theo người.
- **Phím phụ:** thả lốc xoáy đứng yên tại chỗ làm bẫy.
- **Công dụng:** khống chế diện rộng, gom quái lên không.
- **Để lại: Đánh Bông** (*Whipped*): quái bọc bọt kem **lơ lửng trên không** 2 giây, rơi chậm.
- **Kỹ Thuật Gốc:** Tung Chảo, Rắc Gia Vị.

**🔥 ĐÈN KHÒ (*Blowtorch*): "Thanh Nhiệt", giữ tia lửa**
- **Cơ chế riêng:** giữ chuột phun **tia lửa liền mạch**, thanh nhiệt dâng lên. Thả chuột đúng
  lúc thanh nhiệt ở vạch vàng thì **Khò Bùng**: một vụ nổ nhiệt. Để thanh đầy quá thì quá nhiệt,
  đèn tắt 1,5 giây.
- **Phím phụ:** quét tia lửa thành vòng cung.
- **Công dụng:** sát thương liên tục, đốt quái đứng yên, phá giáp.
- **Để lại: Cháy Cạnh** (*Caramelized*): quái bọc **lớp đường cháy giòn**. Đòn nặng tiếp theo làm
  lớp vỏ **vỡ tung thành mảnh** bắn ra xung quanh.
- **Kỹ Thuật Gốc:** Áp Chảo, Flambé.

**🌶 CỐI XAY TIÊU (*Pepper Mill*): "Quay Cối", súng máy hạt tiêu**
- **Cơ chế riêng:** giữ chuột thì cối quay, **càng quay lâu càng bắn nhanh** (hạt tiêu bay như súng
  máy, đạn xuyên 1 con). Lăn chuột để đổi cỡ xay: **xay thô** (ít hạt, đẩy lùi) / **xay mịn** (nhiều
  hạt, tầm gần, rải rộng).
- **Phím phụ:** úp cối xuống đất xả cả bụi tiêu thành đám mây cay.
- **Công dụng:** đánh xa, giữ khoảng cách, ngắt đòn quái.
- **Để lại: Rắc Tiêu** (*Peppered*): mỗi hạt +1 tầng. Đủ 5 tầng thì quái **hắt xì**: đứng khựng,
  hắt văng quái xung quanh ra.
- **Kỹ Thuật Gốc:** Rắc Gia Vị, Thái Lát.

**12 Món Chớp Nhoáng mới** (tổng **24 món**):

| Trạng thái (do ai để lại) · Vũ khí kích nổ | Món Chớp Nhoáng | Hiệu ứng |
|---|---|---|
| **Đánh Bông** (Phới Lồng) · **Cán Bột** | Soufflé Sập (*Fallen Soufflé*) | cán bột ép quái lơ lửng thành **một quả cầu bột đặc**, lăn đi như tảng đá đè bẹp mọi thứ |
| **Xâu Que** (Xiên Nướng) · **Cán Bột** | Xiên Ép Dẹt (*Pressed Kebab*) | cán dẹt cả xâu thành **đĩa lưỡi dao**, tự bay ra rồi quay về như boomerang |
| **Rắc Tiêu** (Cối Xay Tiêu) · **Phới Lồng** | Bão Tiêu (*Pepper Cyclone*) | lốc xoáy hút bụi tiêu, mọi con trong lốc **hắt xì liên tục** (choáng liên hoàn) |
| **Ngấm Nước Dùng** (Muôi Lẩu) · **Phới Lồng** | Bọt Súp Kem (*Bisque Foam*) | nước dùng bị đánh thành **bọt dính**: quái kẹt cứng, đồng đội trượt trên bọt nhanh gấp đôi |
| **Cán Dẹt** (Cán Bột) · **Đèn Khò** | Bánh Crêpe Pháo (*Firecracker Crêpe*) | quái dẹt bị khò giòn **cuộn tròn rồi nổ lần lượt** như dây pháo |
| **Ướp Rượu** (Bình Lắc) · **Đèn Khò** | Lửa Xanh Brûlée (*Blue Flame Brûlée*) | rượu bắt lửa xanh thành **cột lửa chạy dọc theo tia khò**, lan sang mọi vệt rượu |
| **Cháy Cạnh** (Đèn Khò) · **Cối Xay Tiêu** | Kẹo Tiêu Vỡ (*Peppered Brittle*) | hạt tiêu bắn vỡ lớp đường, **mảnh kẹo văng thành mưa đạn** ra mọi hướng |
| **Đánh Dấu Thớ** (Dao Sushi) · **Cối Xay Tiêu** | Tiêu Nhắm (*Seeking Pepper*) | mỗi hạt tiêu **tự bay vào dấu thớ** gần nhất, chí mạng chắc chắn |
| **Cán Dẹt** (Cán Bột) · **Chảo Gang** | Lật Bánh Kếp (*Pancake Flip*) | chảo hất quái dẹt lên cao, **rơi xuống đè** lên quái khác, gây choáng diện rộng |
| **Đánh Bông** (Phới Lồng) · **Xiên Nướng** | Xiên Kẹo Bông (*Cotton Candy Skewer*) | xiên quái đang lơ lửng (tối đa 12), **quay cả xâu như chuỳ gai** quanh người |
| **Rắc Tiêu** (Cối Xay Tiêu) · **Dao Sushi** | Hắt Xì Lọc Thịt (*Sneeze Slice*) | quái đang hắt xì lộ điểm yếu: nhát chém sau **tự động PERFECT** dù không đúng nhịp |
| **Cháy Cạnh** (Đèn Khò) · **Dao Phay** | Đập Vỏ Kẹo (*Brûlée Crack*) | dao phay đập vỡ vỏ đường: sát thương lớn + **vùng đường chảy** làm quái dính chậm |

Mạng combo đầy đủ (10 họ × 10 trạng thái):

| Vũ khí | Để lại | Kích nổ (trạng thái của người khác) |
|---|---|---|
| 🔪 Dao Phay | Thái Lát | Xâu Que, Ướp Rượu, **Cháy Cạnh** |
| 🍳 Chảo Gang | Dần Mềm | Ướp Rượu, Đánh Dấu, **Cán Dẹt** |
| 🍢 Xiên Nướng | Xâu Que | Ngấm Nước Dùng, Thái Lát, **Đánh Bông** |
| 🥄 Muôi Lẩu | Ngấm Nước Dùng | Thái Lát, Dần Mềm |
| 🍣 Dao Sushi | Đánh Dấu Thớ | Dần Mềm, Xâu Que, **Rắc Tiêu** |
| 🍸 Bình Lắc | Ướp Rượu | Ngấm Nước Dùng, Đánh Dấu |
| 🥖 Cán Bột | Cán Dẹt | Xâu Que, Đánh Bông |
| 🥚 Phới Lồng | Đánh Bông | Ngấm Nước Dùng, Rắc Tiêu |
| 🔥 Đèn Khò | Cháy Cạnh | Ướp Rượu, Cán Dẹt |
| 🌶 Cối Xay Tiêu | Rắc Tiêu | Đánh Dấu, Cháy Cạnh |

Mở khoá 4 họ mới: **Lò Rèn cấp 4–5** và **trang thực đơn** tìm được ở vùng 2–3 (Cán Bột ở Rừng
Pháo Hoa, Phới Lồng ở Vực San Hô, Đèn Khò ở Núi Lò Rèn, Cối Xay Tiêu ở Đồng Cỏ Giông).

**Bản đã làm trong game (bản đầu):**
- Mở khoá tạm: Lò Rèn lên tới **cấp 7**, cấp 4/5/6/7 lần lượt mở Cán Bột / Phới Lồng / Đèn Khò / Cối Xay Tiêu
  (trang thực đơn theo vùng làm sau). Phím 1–9, 0 đổi nhanh 10 dụng cụ khi thử.
- Cả 4 đều là dụng cụ **giữ chuột**: giữ thì đánh liên tục kiểu riêng, **thả ra = 1 bước Chuỗi Nấu**
  (Cối Xay Tiêu: cứ 8 hạt = 1 bước). Khi đang giữ, chuỗi không bị đứt.
- Cán Bột: cục bột lăn trước mặt to dần, hút quái vào. Phím phụ: ném cán lăn như bowling.
- Phới Lồng: quay càng lâu càng lên nấc (3), hút quái, nấc 3 nhấc quái lên. Phím phụ: lốc kem đứng yên 4 giây.
- Đèn Khò: tia lửa thẳng 4,5 m, nhiệt tăng; thả lúc thanh xanh (55–90) = Khò Bùng; 100 = quá nhiệt 1,5 giây.
  Phím phụ: quét lửa nửa vòng.
- Cối Xay Tiêu: 3 → 12 hạt/giây, mỗi hạt trúng con đầu tiên. Phím phụ: mây tiêu +3 tầng.
- Hiệu ứng dây chuyền: vỏ đường vỡ (đòn ≥ 20), quái dẹt bị đánh văng xa x2,4 và va quái khác, đủ 5 tầng tiêu thì hắt xì.

### 3C.10 Trường phái và Tẩm Vị (đang có trong bản thử)

Không thêm nút mới: mọi thứ chọn trong **Cây Dụng Cụ** ở Lò Rèn.

- **Trường phái:** mỗi dụng cụ có 2 trường phái mang vị (vd. Dao Phay: *Butcher* vị Nổ). Tốn 1
  điểm, đổi miễn phí. Cộng chỉ số, tính 1 nguồn vị cho Bánh Xe Vị, quyết định nguyên liệu nào được
  sơ chế trong Nồi Nấu, và có một **chữ ký** (vd. *umami_stack*: chém liên tục dưới 1s mỗi nhát
  +3% sát thương, tối đa +30%, +45% khi tinh thông). Đồ rèn lên T2 khi chọn, T3 khi tinh thông.
- **Tẩm Vị (Infuse):** mỗi dụng cụ cận chiến có 1 ô vị. Cùng một vị nhưng tác dụng theo loại dụng cụ
  (lưỡi / nặng / đâm):
  - *Cherry Powder* (Nổ): lưỡi nổ mỗi nhát thứ 4 · nặng nổ 3 quái mỗi cú thứ 3 · đâm cắm bom 1s.
  - *Chili Oil* (Cay): đổ vũng dầu cháy được.
  - *Lemon Brine* (Chua): đổ vũng nước làm chậm.
  - *Static Salt* (Điện): giật quái.
  - Mở vị khi tìm được trang đầu tiên của vùng tương ứng.
- **Mặt đất nguyên tố:** lửa (đòn, vụ nổ, quái đang cháy) đốt vũng dầu / rượu và lan ra; sét
  đánh vào vũng nước làm vũng nhiễm điện và nhảy sang vũng chạm nhau.
- Mỗi đầu bếp chỉ cầm bộ dụng cụ của mình: Hearty Stewpot (Chảo, Muôi), Blazing Wok (Dao Phay,
  Sushi, Xiên), Sweet Bakery (Phới, Cán Bột, Đèn Khò), Tea House (Bình Lắc, Cối Tiêu).

## 3D. Phối hợp nhiều người: Bàn Tiệc

Combo coop ở 3C.4 là "người này để lại, người kia kích nổ". Bàn Tiệc thêm ba tầng nữa để 4 người
thật sự **nấu chung một món giữa trận**.

### 3D.1 Món Ba Tầng (*Layered Dish*)
- Một con quái đang mang **2 trạng thái khác nhau** (do 2 người khác nhau để lại) bị người thứ ba
  kích nổ một trong hai → ra **Món Ba Tầng**: nổ cả hai Món Chớp Nhoáng cùng lúc, tầm x1.5, tên món
  ghép hai tên (ví dụ *Lẩu Nhúng × Flambé Bùng*).
- Đây là lý do đội nên mang **vũ khí khác nhau**: càng nhiều trạng thái chồng lên nhau, càng
  nhiều Món Ba Tầng.

### 3D.2 Đã Bày Đĩa (*Plated*) và Dọn Món
- Quái sống sót sau một Món Chớp Nhoáng mang dấu **Đã Bày Đĩa** (vòng đĩa trắng dưới chân, 3 giây).
- Đồng đội **khác** đánh trúng quái Đã Bày Đĩa thì ra **Dọn Món**: một nhát quét kết liễu miễn
  phí, hồi 1 tim cho người tạo ra món đó. Coop có lý do để "dọn dẹp" cho nhau.

### 3D.3 Thanh Bàn Tiệc và Giờ Cao Điểm
- Cả đội chung một **Thanh Bàn Tiệc** ở giữa màn hình. Mỗi Món Chớp Nhoáng mà người kích nổ khác
  người để lại thì +1 nấc. Cùng một người tự đổi tay thì chỉ +½.
- Đủ 5 nấc: **Giờ Cao Điểm** (*Rush Hour*) 8 giây: nhạc nhanh lên, mỗi đòn để lại **cả trạng thái
  của dụng cụ phụ**, Món Chớp Nhoáng không tốn thời gian hồi.
- Không ai kích nổ gì trong 6 giây thì thanh tụt dần.

### 3D.4 Bốn Đòn Đôi (*Duo Moves*)
Hai người đứng gần nhau bấm phím phụ cùng lúc (trong 0,3 giây):

| Đòn Đôi | Hai dụng cụ | Chuyện gì xảy ra |
|---|---|---|
| Tung Hứng (*Toss & Catch*) | Chảo Gang + Xiên Nướng / Phới Lồng | người A hất cả bầy lên trời, người B bắt trên không: mọi con trong bầy nhận trạng thái của B |
| Chuyền Chai (*Bottle Pass*) | Bình Lắc + bất kỳ | ném chai cho đồng đội, đồng đội đập vỡ chai vào bầy: chai mang thêm trạng thái của người đập |
| Nồi Lẩu Chung (*Shared Pot*) | Muôi Lẩu + Muôi Lẩu / Đèn Khò | hai vũng nước dùng nhập làm một, sôi lên thành **nồi lẩu khổng lồ** 6 giây |
| Bàn Thái Dài (*Long Board*) | Dao Phay / Dao Sushi + Cán Bột | cán bột cán phẳng một dải dài, người kia lướt thái dọc dải: chí mạng cả hàng |

### 3D.5 Chơi một mình vẫn đủ
- Đòn Đổi Tay (3C.3) tính như "người khác" cho Món Ba Tầng nếu hai trạng thái do hai dụng cụ khác
  nhau để lại.
- Thanh Bàn Tiệc vẫn chạy, cần 7 nấc thay vì 5.

## 4. Thu hoạch nguyên liệu: hái, bắt, đào, câu

Không phải nguyên liệu nào cũng lấy bằng cách chém chết quái. Mỗi màn có các **điểm thu hoạch**
(cây, ruộng, tổ, đầm) nằm giữa biển quái. Mỗi nguyên liệu có **cách lấy riêng** và **lấy khéo thì
ngon hơn**.

### 4.1 Ba cách lấy nguyên liệu

| Cách | Làm gì | Ví dụ |
|---|---|---|
| **Hái / chặt** (cây, bụi, ruộng) | đứng cạnh, chém hoặc giữ nút thu hoạch, canh đúng thời điểm | chặt cành Cây Pháo Hoa lấy Anh Đào Bùng Nổ |
| **Săn / bắt sống** (thú) | đánh cho kiệt sức rồi quăng lưới bắt sống, hoặc hạ luôn | bắt sống Bò Dung Nham bằng dây thừng |
| **Đào / câu / lấy trộm** (tổ, đầm, hang) | dùng mẹo hoặc đồ nghề | hun khói tổ ong lấy mật, câu Cá Kiếm dưới đầm bùn |

### 4.2 Chất lượng nguyên liệu (nối thẳng với loại đĩa ở mục 3)

| Chất lượng | Cách có | Tác dụng khi nấu |
|---|---|---|
| **Cháy khét** | giết bằng lửa hoặc nổ quá tay | món yếu đi, chắc chắn ra đĩa gỗ |
| **Thường** | chém chết bình thường | như bình thường |
| **Tươi sống** | bắt sống, hoặc hái đúng nhịp | món tiếp theo ít nhất ra đĩa sứ xanh |
| **Hoàng Kim** | bắt sống quái tinh anh, hoặc hái hoàn hảo trên cây quý | món tiếp theo ít nhất ra đĩa bạc, có cơ hội ra đĩa vàng |

→ Người chơi muốn đĩa vàng thì phải **săn khéo** chứ không chỉ chém bừa.

### 4.3 Bắt sống (cơ chế chính khi săn thú)

1. Đánh thú xuống dưới 25% máu → nó **kiệt sức** (lảo đảo, có biểu tượng sợi dây trên đầu).
2. Quăng **Lưới Bếp** (nút riêng). Lưới trúng thì thú vùng vẫy.
3. **Ghì dây:** bấm liên tục hoặc canh nhịp. Thành công thì được nguyên liệu Tươi Sống, thất bại
   thì thú thoát và nổi điên (mạnh hơn trong 10 giây).
4. Trong coop: **nhiều người cùng ghì dây thì nhanh hơn**. Thú lớn và boss **bắt buộc 2–4 người**
   ghì từ nhiều phía. Đây là khoảnh khắc làm việc nhóm đáng nhớ nhất.

### 4.4 Từng nguyên liệu lấy thế nào

| Nguyên liệu | Nguồn | Cách lấy | Nguy hiểm / mẹo |
|---|---|---|---|
| **Anh Đào Bùng Nổ** | **Cây Pháo Hoa** | chém 3 nhát vào cành → chùm anh đào rơi xuống, ngòi bắt đầu cháy (3 giây). Nhặt lên **cắt ngòi** kịp thì được Tươi Sống | không kịp thì nổ. Mẹo: **ném chùm anh đào đang cháy vào bầy quái làm bom**. Chém thân cây quá mạnh thì cả cây nổ dây chuyền. Anh đào rụng lâu không ai nhặt sẽ **chín quá hoá quái** (quái Anh Đào biết nhảy) |
| **Bắp Sấm Sét** | **Ruộng Bắp Giông** | sét đánh xuống ruộng theo chu kỳ có báo trước. **Bẻ bắp trong khoảng lặng giữa hai lần sét** | đang bẻ mà sét đánh thì bị giật. Mẹo: cắm **cột thu lôi** (đồ nghề) để hút sét ra chỗ khác |
| **Ớt Hoả Long** | **Bụi Ớt Rồng** | bụi ớt phun lửa về phía trước, phải **vòng ra sau lưng** mới hái được | quái ớt con chạy ra để lại vệt lửa |
| **Nấm Ru Ngủ** | **Bãi nấm trong hang** | **giữ nút nín thở** trong lúc hái | thở ra giữa chừng thì hít phải bào tử, ngủ gục 2 giây |
| **Phi Lê Cá Kiếm** | **Đầm Bùn** (thú) | câu lên hoặc dụ nó phóng vào cột đá cho **cắm kẹt**, rồi bắt sống | cá phóng thẳng như mũi giáo khi bị câu hụt |
| **Hành Tím Mít Ướt** | **Luống hành** | nhổ lên: bấm liên tục để kéo | nhổ lên là nó khóc, phun hơi cay làm mờ màn hình |
| **Trứng Thiết Giáp** | **Tổ Chim Thép** | **lấy trộm** khi chim mẹ bay đi kiếm ăn | chim mẹ quay về thì thành quái tinh anh. Bắt sống được chim mẹ thì có trứng Hoàng Kim |
| **Mật Ong Ngòi Độc** | **Tổ Ong** | **hun khói** cho ong ngủ (cần lửa: món vị Cay hoặc Ớt Hoả Long) rồi lấy mật | lấy khi ong còn thức thì cả đàn ong lao ra |
| **Thịt Bò Dung Nham** | **Bò Dung Nham** (boss) | hạ: Thường. **Bắt sống bằng 2–4 dây thừng**: Thượng Hạng (Hoàng Kim) | |
| **Xúc Tu Vực Thẳm** | **Mực Vực Thẳm** (boss) | chém đứt từng xúc tu trong trận (mỗi xúc tu là 1 nguyên liệu). Chém đủ 8 thì mực kiệt sức, có thể bắt sống | |

### 4.5 Vì sao cách này hay cho coop

- **Chia vai tự nhiên:** một người hái hoặc ghì dây, người kia giữ quái khỏi lao vào. Giống
  Monster Hunter hay Overcooked nhưng giữa biển quái.
- **Đánh đổi:** thu hoạch tốn thời gian trong lúc quái vẫn kéo tới. Hái hết cây quý hay chạy về
  lửa trại? Bắt sống boss (khó, thưởng to) hay hạ nhanh (an toàn)?
- **Nguyên liệu kiêm vũ khí:** anh đào làm bom, bắp làm cột hút sét, ớt để hun tổ ong. Thu hoạch
  thành một phần của chiến đấu chứ không phải việc vặt.

### 4.6 Hàng Nguy Hiểm: nguyên liệu vẫn nguy hiểm khi đã nằm trong giỏ

Nguyên liệu nguy hiểm **không ngoan ngoãn sau khi nhặt**. Mỗi loại có **Độ Bất Ổn** (1–5) và một
thói xấu khi mang theo. Mang nhiều hàng nguy hiểm thì món nấu ra ngon hơn (**Hàng Nóng**: +1 bậc
đĩa cho mỗi 3 nguyên liệu bất ổn ≥ 3), nhưng đi đường rủi ro hơn. Người chơi tự chọn: nấu ngay ở
lửa trại cho an toàn hay ôm hàng nóng tới khu sau.

| Nguyên liệu | Bất ổn | Ngoài đất (chưa nhặt) | Trong giỏ |
|---|---|---|---|
| Anh Đào Bùng Nổ | ★★★ | ngòi cháy 3 giây rồi nổ (đau cả quái lẫn người) | mỗi lần bị đánh trúng, 15% một quả nổ quanh người |
| Bắp Sấm Sét | ★★★★ | phóng điện vào quái gần nhất mỗi giây | chạy liên tục thì tích điện, đầy thì giật điện quanh người (cả đồng đội đứng sát) |
| Ớt Hoả Long | ★★★ | để lại vệt lửa nhỏ | mang ≥ 3 quả: **Cay Xé**, chạy nhanh +15% nhưng mất ½ tim mỗi 20 giây |
| Nấm Ru Ngủ | ★★ | phun bào tử khi bị giẫm | lăn né liên tục 3 lần thì ngáp, khựng 0,5 giây |
| Hành Tím Mít Ướt | ★★ | khóc gọi quái tới | chạy nhanh thì khóc to, kéo quái cả khu |
| Trứng Thiết Giáp | ★★★ | lăn lông lốc | sau 90 giây **nở**: ấp kịp ở lửa trại thì ra thú cưng, không thì ra quái tinh anh |
| Mật Ong Ngòi Độc | ★★★ | ong canh quanh | thu hút đàn ong bám theo, đánh cả bạn lẫn quái |
| Thịt Bò Dung Nham | ★★★★★ | nóng chảy, cháy cỏ quanh | phải nấu trong 2 khu, quá hạn thì thành **Cháy Khét** |

Cách "thuần" hàng nguy hiểm: sơ chế ngay tại chỗ (mini-game cắt ngòi, tiếp đất bắp ở bản thử hiện
tại), hoặc nấu chung với nguyên liệu khắc chế (Nấm Ru Ngủ làm Ong ngủ, Ớt hun Mật Ong...).

### 4.7 Nguyên liệu nguy hiểm vùng 2–3

| Nguyên liệu (tiếng Anh) | Vùng | Vị | Nguy hiểm |
|---|---|---|---|
| Nhím Biển Bong Bóng (*Bubble Urchin*) | Vực San Hô | Umami | phồng lên khi bị chạm, nổ gai ra 8 hướng |
| Chanh Axit (*Acid Lime*) | Vực San Hô | Chua | vắt nhầm thì axit ăn mòn giáp, nhưng tẩm vào dao thì phá giáp quái |
| Mực Đèn Lồng (*Lantern Squid*) | Vực San Hô | Umami | phun mực đen che màn hình, mực phát sáng dẫn đường dưới đáy vực |
| Xúc Tu Vực Thẳm (*Abyss Tentacle*) | Vực San Hô (boss) | Umami | xúc tu bị chém đứt vẫn quẫy, quấn chân người nhặt |
| Lúa Mì Gió Lốc (*Gale Wheat*) | Đồng Cỏ Giông | Ngọt | gặt xong thì bông lúa bay theo gió, phải đuổi theo |
| Bạc Hà Tĩnh Điện (*Static Mint*) | Đồng Cỏ Giông | Điện | lá dính vào người, tích điện, chạm đồng đội là giật |
| Trứng Chim Sấm (*Thunderbird Egg*) | Đồng Cỏ Giông | Điện | chim mẹ đuổi theo và gọi sét xuống chỗ người cầm trứng |
| Thăn Bò Bão (*Storm Bison Loin*) | Đồng Cỏ Giông (boss) | Cay | bò lao thẳng tạo lốc xoáy, phải bắt sống bằng 3 dây |

## 5. Lớp "gacha" giữ chân (không bán bằng tiền thật lúc ra mắt)

Cảm giác gacha đến từ **ngẫu nhiên có hy vọng**, không cần nạp tiền:

| Lớp | Cái gì ngẫu nhiên | Cảm giác |
|---|---|---|
| Mở nắp chuông (mục 3) | loại đĩa (gỗ / sứ / bạc / vàng) | nhấc nắp thấy ánh vàng, "ra món huyền thoại rồi!" |
| Tinh anh | nguyên liệu hoàng kim | săn rare drop |
| Mâm cỗ boss | vòng quay trúng 1 trong 5 món huyền thoại | khoảnh khắc slot machine cả đội cùng xem |
| **Chợ Đen Gia Vị (meta)** | dùng Xu Bạc (kiếm khi chơi) quay ra: đầu bếp mới, dụng cụ khởi đầu, Gia Vị Gia Truyền (relic), skin | gacha thật, **quay 30 lần chắc chắn ra đồ hiếm**, **công khai tỉ lệ** |

**Kiếm tiền khuyến nghị:** game bán đứt (premium, 10–15$) + DLC skin/đầu bếp. Không bán xu gacha.
Lý do: loot box trả tiền thật bị cấm hoặc phải công bố tỉ lệ ở nhiều nước (Bỉ, Hà Lan, Trung
Quốc...), và người chơi PC/Steam ghét pay-to-win. Nếu sau này muốn live-service, vẫn có thể thêm
season pass chỉ bán đồ ngoại hình.

## 6. Tiến trình vĩnh viễn (lý do chơi tiếp sau khi thua)

- **Sổ Thực Đơn:** lần đầu nấu thành công một công thức → tăng vĩnh viễn 1 chỉ số (Tim, Sức
  mạnh, Chí mạng, Tốc độ, Nhanh nhẹn, Đỡ đòn). Mục tiêu sưu tầm 100%.
- **Đầu bếp (5 lớp nhân vật):** Dao Phay (cận chiến, combo), Thợ Nướng (AoE lửa), Pha Chế
  (ném chai tầm xa), Thợ Bánh (hỗ trợ, hồi máu), Sushi (lướt chí mạng). Mỗi người có cây kỹ năng.
- **Độ Cay 1–10** (người chơi tự chọn độ khó cao hơn để nhận thêm thưởng): người chơi tự tăng độ khó để được thêm phần thưởng.
- **Thực Đơn Trong Ngày:** mỗi ngày mọi người chơi cùng một bản đồ và cùng loại quái giống hệt nhau, có bảng xếp hạng.
- **Bách khoa quái vật** và bộ sưu tập nguyên liệu.

### 6A. Làng Đầu Bếp (nơi về sau mỗi lượt)

Mỗi lượt thám hiểm (thắng boss hay gục giữa đường) đều kết thúc ở **Làng Đầu Bếp**. Xu kiếm
được trong lượt dùng để **xây và nâng cấp nhà**; mỗi nhà cho một thưởng vĩnh viễn, nên thua vẫn
tiến bộ.

```
Làng ──[Đường Săn]──▶ Vùng đất nhiều khu ──(boss / gục)──▶ về Làng, cộng xu ──▶ xây nhà
```

| Nhà | Thưởng mỗi cấp (tối đa 3 cấp) | Giá xây (cấp 1 / 2 / 3) |
|---|---|---|
| 🍲 Bếp Chính (*Chef's Kitchen*) | +1 tim tối đa | 40 / 90 / 160 |
| ⚒ Lò Rèn (*Tool Forge*) | mở thêm 1 dụng cụ: Xiên Nướng → Muôi Lẩu → Dao Sushi | 50 / 110 / 180 |
| 🥫 Kho Lương (*Pantry*) | Cảm Hứng đầy nhanh hơn 12% (ra món sớm hơn) | 35 / 80 / 140 |
| 🌶 Chợ Gia Vị (*Spice Market*) | +20% xu nhận được sau mỗi lượt | 45 / 100 / 170 |

- **Giá Dụng Cụ:** chọn 2 dụng cụ mang theo (chính + phụ) trong số dụng cụ đã mở. Lúc đầu có Dao
  Phay, Chảo Gang, Bình Lắc.
- **Đường Săn (cổng làng):** đi săn ở vùng Rừng Pháo Hoa.
- Nhà lớn dần theo cấp (thêm mái hiên, thùng hàng, cờ) để người chơi **nhìn thấy làng mình
  giàu lên**.
- Về sau thêm: Chợ Đen Gia Vị (gacha mục 5), Sổ Thực Đơn trưng bày món đã nấu, nhà cho đồng đội
  coop ghé thăm.

### 6B. Một vùng đất gồm nhiều khu ngoài trời (cách đang chạy trong bản thử)

- Bản đồ ở **trên mặt đất**: đồng cỏ, bụi cây, đá dựng, rừng bao quanh, gió lay cỏ, mây trôi.
- Mỗi vùng ~10 khu, sinh ngẫu nhiên. Khu Boss là khu xa lối vào nhất. "Độ sâu" = số khu phải đi
  qua từ lối vào.
- Vào khu thì **cổng gỗ đóng** (màn đỏ), quái **chui từ đất lên** theo **3 đợt hữu hạn**. Đợt
  sau đến khi bầy còn ít.
- Dọn sạch thì **cổng bật mở** (hai cánh xoay ra, bụi + lấp lánh). Trên cổng hiện loại khu phía
  sau, người chơi tự chọn đường.
- Bản đồ nhỏ góc phải: khu đã đi, khu kề (thấy loại), khu đang đứng.
- Loại khu: Đầu Đường Mòn (🚩) · Bãi Săn (⚔) · Tổ Tinh Anh (💀, quái to máu trâu) · Lửa Trại
  (🔥, hồi 3 tim) · Lùm Cây Bí Mật (🎁, một món miễn phí + xu) · Bãi Boss (👑).
- Khu càng sâu càng đông quái.

**Cây nguyên liệu (tỉ lệ gặp):**

| Độ sâu khu | Tỉ lệ có cây | Ghi chú |
|---|---|---|
| 0–1 | 0% | gần lối vào, chưa có |
| 2 | 30% | cộng 12% mỗi độ sâu, tối đa 80% |
| 4 trở lên | như trên | 20% cây là **Cây Hoàng Kim** (máu nhiều hơn, rơi nhiều hơn, phát sáng) |

- Có cây thì 35% là mọc 2 cây. Lùm Cây Bí Mật luôn có 1 cây. Khu boss không có.
- Vùng 1 có **Cây Anh Đào Pháo Hoa** và **Bụi Bắp Sấm Sét**.
- Chém cây: cây rung lắc, lá rơi. Chém đủ thì cây **nổ** (pháo hoa / sét đánh), gây sát thương
  quái xung quanh, quả văng ra rồi tự bay vào người chơi gần nhất. Nhặt quả: +nguyên liệu,
  +Cảm Hứng, +xu.

**Chuyển động (để game không "thô"):** cỏ, lá cây, bụi lắc theo gió · bóng mây trôi trên đất ·
phấn hoa bay · quái chui từ đất lên kèm đất văng · cổng gỗ bật mở · cây rung khi chém · quả
nảy và bay về người · khói bếp, đèn lồng chập chờn, đom đóm ở làng · nhà xây xong "nảy" lên.

- Boss đầu tiên: **Anh Đào Dung Nham** (to gấp 3). Cứ 3,5 giây nó đập xuống, có vòng đỏ báo trước.
  Cứ 7 giây nó gọi thêm lính. Hạ boss = săn xong vùng, về làng.

### 6C. Bản đồ boss: Bãi Pháo Tàn

Khu boss không phải một khu săn to hơn. Nó có **bản đồ riêng** để người chơi biết ngay "đây là
trận lớn":

- **Hình dáng:** sân tròn, viền là những **sạp hội pháo hoa cháy dở** (khung gỗ đen, lồng đèn
  rách). Giữa sân là **vết nứt dung nham** phát sáng theo nhịp thở của boss.
- **Bầu trời & ánh sáng:** sương mù đỏ cam, ánh sáng trời tối lại, tàn lửa bay lên liên tục.
- **Mở màn:** cổng đóng, camera kéo gần boss, **thẻ tên** hiện chậm (tên + một câu giới thiệu),
  rồi trận bắt đầu.
- **Hai giai đoạn:** dưới 50% máu boss **nổi giận**: vết nứt sáng rực, mặt đất rung, boss dùng
  thêm chiêu mới.

**Boss vùng 1: Anh Đào Dung Nham** (*Molten Blast Cherry*), "quả anh đào nuốt trang thực đơn
Lễ Hội Pháo Hoa":

| Chiêu | Cảnh báo trên đất | Cách né |
|---|---|---|
| Dậm Đất (*Ground Slam*) | **vòng tròn** lớn dưới chân boss, viền sáng dần vào tâm | chạy ra ngoài vòng |
| Mưa Bom Anh Đào (*Cherry Barrage*) | 5–7 **vòng nhỏ** rơi vào chỗ người chơi đang đứng | đổi chỗ liên tục |
| Lao Ngòi Nổ (*Fuse Dash*) | **đường thẳng** dài từ boss tới người chơi | lăn né sang ngang |
| Quạt Pháo Hoa (*Firework Fan*) | **hình quạt** phía trước boss | vòng ra sau lưng boss |
| Vòng Lửa Hội (*Festival Ring*, giai đoạn 2) | **vòng khuyên**: chỉ tâm là an toàn | chạy vào sát boss |
| Gọi lính | đất nứt, lính chui lên | dọn lính, đừng để bị vây |

## 7. Vùng đất (mỗi vùng: 8 nguyên liệu với nguồn riêng như cây, thú, tổ, đầm, kèm 2 quái tinh anh, 1 boss, 8–12 trang thực đơn)

### 7.1 Nguyên liệu rơi theo vùng (thiết kế 2026-12-03)

Mỗi vùng rơi **3 vị**: vị chính 50%, vị phụ 35% (kề vị chính trên Bánh Xe Vị → ghép món ngay),
vị hiếm 15% (thường là vị đối nghịch → món *Clash* mạnh nhưng khó gom). Không vùng nào có đủ 6 vị,
nên mỗi ván chỉ phối được một nhóm món: muốn món khác thì đổi vùng hoặc xin đồng đội.

| Vùng | Chính 50% | Phụ 35% | Hiếm 15% | Món ghép mở được |
|---|---|---|---|---|
| Rừng Pháo Hoa (Nổ) | Anh Đào Bùng Nổ *Blast Cherry* (Nổ) | Ớt Hoả Long *Dragon Chili* (Cay) | Bắp Sấm Sét *Lightning Corn* (Điện) | Firecracker, Popcorn Storm |
| Vực Sâu San Hô (Umami) | Muối Biển Sâu *Abyss Salt* (Umami) | Chanh Axit *Acid Lime* (Chua) | Sứa Điện *Volt Jelly* (Điện) | Ceviche, Dashi Spark |
| Đồng Cỏ Giông Bão (Điện) | Táo Sấm *Thunder Apple* (Điện) | Nấm Mây Giông *Stormcap* (Umami) | Kẹo Mưa Đá *Hail Candy* (Ngọt) | Dashi Spark, **Sugar Rush** |
| Núi Lò Rèn (Cay) | Ớt Dung Nham *Magma Chili* (Cay) | Than Pháo *Blast Coal* (Nổ) | Tuỷ Nướng *Roast Marrow* (Umami) | Firecracker, **Maillard Crust** |
| Lãnh Nguyên Trắng (Chua) | Chanh Băng *Frost Lime* (Chua) | Đường Tuyết *Snow Sugar* (Ngọt) | Quả Nổ Băng *Frostburst Berry* (Nổ) | Sweet & Sour, **Pickle Bomb** |
| Quần Đảo Lơ Lửng (Ngọt) | Mật Mây *Cloud Honey* (Ngọt) | Ớt Hoàng Hôn *Sunset Pepper* (Cay) | Mơ Gió *Breeze Apricot* (Chua) | Caramel Chili, Sweet & Sour |
| Bàn Tiệc Cuối | đủ 18 loại trên, mỗi vị ~17% | | | tất cả |

- **Đủ 9 món ghép:** mỗi cặp kề nhau và mỗi cặp Clash đều có ít nhất một vùng kiếm được.
- **Quái mang nguyên liệu:** mỗi loại quái của vùng rơi đúng một nguyên liệu (nhìn quái là biết săn gì).
  Tinh anh rơi chắc 1 viên vị hiếm. Boss rơi 3 viên + 1 Sao + nguyên liệu huyền thoại của vùng.
- **Vùng đầu dễ:** Rừng Pháo Hoa có 2 vị kề nhau (Nổ, Cay) cho người mới ghép được món ngay. Vị hiếm
  Điện cũng kề Nổ, nên vùng đầu không có món Clash.
- **Công thức thất lạc** dùng đúng tên nguyên liệu (vd. Muối Biển Sâu + Táo Sấm), không chỉ vị, nên
  phải đi nhiều vùng hoặc chơi coop mới tìm đủ.
- Boss từng vùng giữ như cũ (Anh Đào Dung Nham, Mực Vực Thẳm, Bò Bão, Bò Dung Nham Gầm Thét,
  Gấu Kem, Cá Voi Mây, Kẻ Nuốt Vị).

### 7.2 Nồi Làng: món bí mật (thiết kế 2026-12-03)

Nguyên liệu nhặt trong ván **không dùng hết thì mang về làng** (đã có: đồ thừa thành nông sản vườn).
Ở làng có **Nồi Làng**: bỏ 3–4 nguyên liệu *đúng tên* vào nấu.

- **Đúng công thức bí mật** → tìm lại một **trang thực đơn thất lạc** (thưởng vĩnh viễn, lưu trong save).
- **Sai** → nồi chấm màu từng ô, trả lại 1 nguyên liệu ngẫu nhiên.
- Không canh giờ, không phím mới: bấm nguyên liệu để bỏ vào 4 ô nồi, bấm COOK.

**Đã làm (2026-12-03):** `LarderData` (18 nguyên liệu, 19 công thức + câu đố), `scenes/village/village_pot.tscn`
(Sprite3D PixelLab, AnimationPlayer `boil`/`burst`, GPUParticles3D hơi + bắn hạt, InteractZone),
bảng `village_pot_ui.gd`. Màu ô: xanh = có trong công thức, vàng = đúng vị sai loại, xám = không có.
Phần thưởng bản đồ "công thức" giờ lộ một nguyên liệu của công thức. Dân làng kể gợi ý: chưa làm.

**Gợi ý để tìm công thức (từ mờ đến rõ):**
1. **Câu đố** trên trang Sổ Menu còn trống (đã có trường `riddle`), vd. *"Biển sâu ướp mặn, sấm rền
   trên cành"* → Muối Biển Sâu + Táo Sấm.
2. **Nồi phản hồi sau mỗi lần nấu sai** (kiểu đoán chữ): mỗi nguyên liệu hiện dấu
   ✓ đúng · ~ đúng vị nhưng sai loại · ✗ không có trong công thức. Dấu vẽ bằng icon pixel.
3. **Dân làng** (Ông Mặn, Bà Nồi…) mỗi chuyến săn về kể một mẩu gợi ý cho công thức gần nhất chưa tìm.
4. Coop: công thức cần nguyên liệu của **nhiều vùng**, nên người chơi phải trao đổi hoặc đi cùng nhau.

Trong ván vẫn nấu và ăn ngay để có build. Nồi Làng là nơi **khám phá**, còn trong ván là nơi **chiến đấu**.


Cốt truyện từng vùng ở mục 11.

Bản ra mắt chỉ cần **3 vùng**. Các vùng còn lại để làm DLC hoặc cập nhật miễn phí.

## 8. Phần kỹ thuật phải làm lại

Bản chơi thử hiện tại làm cho 1 người và khoảng 10 con quái. Muốn 4 người chơi qua mạng với
300 con quái cùng lúc thì phải đổi cách làm:

| Hiện tại | Phải đổi thành | Vì sao |
|---|---|---|
| Mỗi con quái là một vật thể vật lý riêng (`CharacterBody3D`) | Một "bộ quản lý quái" giữ thông tin cả đàn trong một danh sách, vẽ cả đàn trong một lần (`MultiMeshInstance3D`) | 300 vật thể vật lý riêng sẽ làm game giật |
| Chỉ chơi được trên một máy | Một máy làm "chủ phòng", tính toán toàn bộ quái; máy của 3 người còn lại chỉ nhận vị trí quái khoảng 15 lần/giây. Kết nối qua Steam (thư viện GodotSteam) | Không phải gửi từng con quái liên tục, mạng nhẹ hơn nhiều |
| Mỗi đòn chém kiểm tra va chạm bằng vùng vật lý | Chia sân thành ô lưới, chỉ kiểm tra quái nằm trong ô gần lưỡi dao | Nhanh hơn rất nhiều khi có hàng trăm quái |
| Mỗi hiệu ứng (nổ, tia lửa) tạo mới rồi xoá | Tạo sẵn một kho hiệu ứng, dùng xong thì trả lại kho | Tránh giật khi nổ dây chuyền hàng loạt |

## 9. Lộ trình (để không lặp lại thất bại của game RPG trước)

Nguyên tắc: **chứng minh game vui trước, làm nhiều nội dung sau.** Mỗi giai đoạn có điều kiện
rõ ràng: đạt thì làm tiếp, không đạt thì đổi hướng.

**Giai đoạn 1 — Thử xem kỹ thuật có làm nổi không (3–4 tuần)**
- Làm: 2 người chơi cùng nhau qua mạng, 300 con quái trên màn, game vẫn mượt 60 hình/giây.
- Đạt khi: chạy mượt, không bị trễ khó chịu.
- Không đạt: bỏ chơi qua mạng, chuyển sang chơi chung một máy (2–4 tay cầm). Game vẫn bán được.

**Giai đoạn 2 — Thử xem game có vui không (6–8 tuần)**
- Làm: 1 vùng đất, 1 đầu bếp, 20 kỹ năng, 12 món ăn, 3 vị, 1 boss, lửa trại nấu chung.
- Đạt khi: cho 10 người lạ chơi thử, phần lớn tự muốn chơi thêm ván nữa mà không cần nhắc.
- Không đạt: sửa vòng chơi, chưa làm thêm nội dung.

**Giai đoạn 3 — Thử xem có người muốn mua không (4 tuần)**
- Làm: trang game trên Steam, video giới thiệu 30 giây, bản chơi thử miễn phí cho sự kiện
  Steam Next Fest.
- Đạt khi: 5.000–10.000 người bấm "thêm vào danh sách mong muốn" (wishlist) trên Steam.
- Không đạt: xem lại chủ đề, hình ảnh, video trước khi đổ thêm công sức.

**Giai đoạn 4 — Làm đầy nội dung rồi bán sớm (4–6 tháng)**
- Làm: 3 vùng đất, 5 đầu bếp, Chợ Đen Gia Vị (gacha), Độ Cay, Thực Đơn Trong Ngày.
- Kết thúc: phát hành dạng "truy cập sớm" (Early Access) trên Steam, vừa bán vừa cập nhật.

**Chưa làm trước khi qua giai đoạn 3:** cốt truyện dài, nhiều vùng đất, cây kỹ năng lớn, gacha.
Game RPG thường thất bại vì làm quá nhiều nội dung trước khi biết phần chơi cốt lõi có vui hay không.

## 10. Hình ảnh & hiệu ứng (VFX)

### 10.1 Luật đọc màn hình giữa 300 con quái
1. **Đỏ chỉ dành cho nguy hiểm.** Mọi cảnh báo đòn quái dùng đỏ – cam. Đòn của người chơi không
   bao giờ dùng đỏ đặc.
2. **Đòn của mình sáng, đòn của quái rõ viền.** Hiệu ứng của người chơi phát sáng (glow), hiệu
   ứng quái có viền đậm và nằm sát đất.
3. **Quái thường mờ hơn người chơi.** Bầy quái không phát sáng, chỉ quái tinh anh có viền vàng và
   boss có hào quang.
4. **Hiệu ứng nổ dây chuyền phải gọn:** tối đa 12 vụ nổ lớn cùng lúc, còn lại thu nhỏ thành tia lửa.

### 10.2 Màu theo vị
| Vị | Màu chính | Hình dạng hiệu ứng |
|---|---|---|
| Nổ | vàng – cam | vòng nổ, tia lửa tung toé |
| Điện | xanh lơ | tia sét gấp khúc, chớp trắng |
| Cay | đỏ cam | lửa, khói đen mỏng |
| Ngọt | hồng | bong bóng, kẹo lấp lánh |
| Chua | xanh chanh | giọt axit, hơi bốc |
| Umami | tím | sóng tròn, bào tử |

### 10.3 Cảnh báo kỹ năng quái (telegraph)
- Mọi chiêu nguy hiểm đều có **cảnh báo trên mặt đất** trước khi đánh. Hình dạng: **vòng tròn,
  vòng khuyên, đường thẳng, hình quạt**.
- Cách đọc chung cho mọi hình: **viền đỏ sáng** cho biết vùng nguy hiểm, **phần tô màu lan dần từ
  ngoài vào** (hoặc từ boss ra theo đường thẳng) cho biết còn bao lâu. Tô kín = trúng đòn.
- **Viền êm mắt:** nét màu cảnh báo + nét tối mảnh ngoài cùng + vạch đứt trắng trôi rất chậm; trong
  vòng một màu nhạt. Không nhấp nháy, không sọc chạy (boss tung nhiều chiêu cùng lúc vẫn dễ nhìn).
  **25% thời gian cuối = sắp nổ:** vạch đứt khép dần thành vòng trắng liền. Lúc trúng: chớp trắng rồi tắt.
- Dùng **chung một kiểu cho mọi quái/boss**, chỉ đổi màu (vàng nhẹ / đỏ nặng / xanh lá đứng chụm /
  xanh ngọc tản ra / tím dính người) và hình. Không có hoa văn riêng từng con.
- Cảnh báo luôn nằm **trên cùng mặt đất** (không bị cỏ, bụi che) và kích thước khớp đúng vùng sát
  thương.

### 10.4 Cảm giác đánh trúng
| Sự kiện | Dừng hình | Rung màn hình | Khác |
|---|---|---|---|
| Chém thường | không | không | vệt chém, quái chớp trắng |
| Món Chớp Nhoáng | 0,05 giây | nhẹ | tên món bay lên, màu theo vị |
| Món Ba Tầng / Giờ Cao Điểm | 0,08 giây | vừa | viền màn hình loé màu |
| Boss dậm đất / trúng đòn boss | 0,1 giây | mạnh | bụi + mảnh đá |

### 10.5 Đòn đánh phá hoại rồi tan biến
- Đòn mạnh (Đập Chảo, Flambé Bùng, nổ anh đào, boss dậm đất, boss lao) **phá mặt đất**: để lại
  vết cháy sém + vết nứt phát sáng màu theo vị, đất đá văng tung lên rồi rơi nảy.
- Sau đó **tan biến dần**: vết nứt nguội từ cam sang đen (khoảng 3 giây), rồi mờ hẳn (khoảng 2 giây).
  Đất đá thu nhỏ biến mất. Sân đấu không bao giờ bẩn mãi, nhưng nhìn là biết vừa có trận lớn.
- Giới hạn cùng lúc: 28 vết nứt, 90 mảnh đất đá (nổ dây chuyền không làm tụt khung hình).

### 10.6 Chuyển động thế giới (đã có trong bản thử)
Cỏ và cây lay gió, bóng mây trôi, phấn hoa, quái chui từ đất lên, cổng gỗ bật mở, cây nguyên liệu
rung và nổ, quả nảy về người, khói bếp và đom đóm ở làng.

## 11. Cốt truyện: Kẻ Nuốt Vị

### 11.1 Thế giới
Ngày xưa, **Hội Đầu Bếp Thợ Săn** giữ cuốn **Sổ Thực Đơn Gốc**. Mỗi trang là công thức "thuần"
một vị của đất trời: nấu đúng món, nguyên liệu hoang dã của vùng đó hiền lại. Nhờ vậy người và
nguyên liệu sống chung yên ổn, mỗi năm có lễ hội ẩm thực.

Một đêm, một thứ đói khát không đáy, **Kẻ Nuốt Vị** (*The Tastebane*), xé cuốn sổ và nuốt vị của
cả thế giới. Các trang sổ bay tứ tán. Nơi nào mất trang thì nguyên liệu **nổi điên thành quái**,
còn đất đai **nhạt màu dần** như món ăn mất muối. Mỗi trang lạc vào bụng một sinh vật mạnh nhất
vùng, biến nó thành boss.

### 11.2 Nhân vật
- **Lil** (người chơi, đặt tên được): phụ bếp nhỏ nhất làng, chỉ còn con dao phay và nửa trang
  công thức sư phụ để lại.
- **Ông Mặn** (*Old Salt*): sư phụ của Lil, bếp trưởng huyền thoại, đã đi đuổi theo Kẻ Nuốt Vị
  và mất tích.
- **Bà Nồi** (*Granny Pot*): trưởng làng, giữ Bếp Chính. Mỗi trang sổ mang về, bà nấu thử và kể
  một mẩu chuyện cũ về Ông Mặn.
- **Bác Xèo** (*Sizzle*): thợ rèn ở Lò Rèn, rèn dụng cụ từ nguyên liệu nguy hiểm.
- **Mèo Tiêu** (*Peppercat*): mèo buôn gia vị ở Chợ Gia Vị và Chợ Đen, không ai biết nó lấy hàng
  ở đâu.

### 11.3 Mạch truyện theo vùng
| Vùng | Trang sổ bị nuốt | Boss | Khi lấy lại |
|---|---|---|---|
| 1. Rừng Pháo Hoa | Lễ Hội Pháo Hoa | Anh Đào Dung Nham | pháo hoa nổ lại trên bầu trời làng, mở Cán Bột |
| 2. Vực Sâu San Hô | Súp Đáy Biển | Mực Vực Thẳm | thuỷ triều rút, lộ đường xuống đáy vực, mở Phới Lồng |
| 3. Đồng Cỏ Giông Bão | Bánh Mì Sấm | Bò Bão | gió đổi chiều, mở Cối Xay Tiêu |
| 4. Núi Lò Rèn | Thịt Nướng Núi Lửa | Bò Dung Nham Gầm Thét | Bác Xèo rèn được vũ khí T3, mở Đèn Khò |
| 5. Lãnh Nguyên Trắng | Kem Băng Vĩnh Cửu | Gấu Kem | tìm thấy nhật ký của Ông Mặn |
| 6. Quần Đảo Lơ Lửng | Trà Mây | Cá Voi Mây | lên được Bàn Tiệc Cuối |

- **Màu trở lại:** mỗi vùng hạ boss xong thì vùng đó **có màu lại** trên bản đồ thế giới và cả
  trong trận (cỏ xanh hơn, trời trong hơn). Người chơi nhìn thấy mình đang "nêm lại" thế giới.
- **Nhật ký Ông Mặn:** rải rác trong các Lùm Cây Bí Mật, mỗi trang hé lộ một phần sự thật.

### 11.4 Kết truyện: Bàn Tiệc Cuối
- Sự thật: Kẻ Nuốt Vị chính là **cơn đói của Ông Mặn**. Ông đã nếm thử "vị thứ bảy" bị cấm trong
  Sổ Thực Đơn Gốc, **Vị Hư Không**, và không bao giờ thấy no nữa.
- Trận cuối không thắng bằng cách giết. Cả đội phải **nấu Đại Tiệc** (món T4, 8–12 bước Nấu Tiếp
  Sức) ngay giữa trận và **đút cho Kẻ Nuốt Vị ăn** cho tới khi nó no. No rồi thì nó tan ra, Ông Mặn
  trở lại.
- Thông điệp của game: **đầu bếp không đánh bại cơn đói bằng dao, mà bằng một bữa ăn ngon.**

### 11.5 Kể chuyện thế nào cho hợp game chém quái
- Không cắt cảnh dài. Chuyện được kể qua: **thẻ tên boss**, câu thoại ngắn của Bà Nồi khi về làng,
  **trang nhật ký** nhặt được, và **mô tả món ăn** trong Sổ Thực Đơn.
- Mỗi lần về làng có tối đa 1–2 câu thoại mới, bấm qua được ngay.
