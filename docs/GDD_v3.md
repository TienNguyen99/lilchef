# Lilchef GDD v3: Săn đúng cách, nấu ra sức mạnh

Bản 2026-12-06. Viết lại vì user thấy "gameplay không ổn tí nào". Thay phần lối chơi của `GAME_DESIGN.md` (v2 horde) và phần nhịp đi của `world_map_design.md`. **Giữ nguyên** cốt truyện (`story_design.md`, `story_script.md`) và hướng đồ hoạ (`art_style.md`).

---

## 0. Vì sao bản cũ không vui (chẩn đoán từ chơi thử)

| Vấn đề | Thấy ở đâu | Hậu quả |
|---|---|---|
| **Đứng chém đám đông.** Hàng trăm quái đi thẳng tới cắn, đòn tự đánh, số sát thương phủ kín màn hình | Mọi khu | Không cần đọc trận, không cần né; 2 phút đầu giống 2 phút cuối |
| **Một mục tiêu lặp lại:** "dọn khu" | 110 điểm | Không có lý do nhớ khu nào |
| **Bản đồ là menu, không phải thế giới.** Dọn xong thì bật bản đồ chọn điểm tiếp | Sau mỗi khu | Đứt nhịp; người chơi hỏi "sao lại hiện map" |
| **Quá nhiều hệ thống:** 34 món, mở nắp chuông 3 đĩa, ghép vị, 10 họ dụng cụ có cây nâng cấp, trường phái, tẩm vị, sổ menu 4 nhánh, thành thạo, lò rèn, đoán chữ ở nồi làng, danh tiếng | Làng + trong ván | Không hệ nào đủ đậm để cảm thấy |
| **Nấu ăn không phải hành động chính.** Món là thẻ bài chọn từ menu, buff thụ động | Mở nắp chuông | Game "nấu ăn" mà tay không nấu |
| **Quá dài, phải cày:** 110 điểm × 2–4 phút + cày danh tiếng | Bản đồ | 4–7 tiếng, vượt mục tiêu 2–3 tiếng |

## 0b. Học từ game "đồ hoạ xấu mà hay" (Sephiria, Vampire Survivors, Brotato, Isaac, Balatro, Backpack Battles)

Những game này không thắng nhờ hình đẹp. Chúng thắng nhờ 4 thứ:

1. **Hên xui có kiểm soát.** Mỗi lần lên cấp hay mở rương là một lượt quay: ra 3 thứ ngẫu nhiên, chọn 1. Thỉnh thoảng trúng món hiếm, và người chơi nhớ mãi "ván đó trúng X". Hên xui tạo ra chuyện để kể, còn lựa chọn giữ cho người chơi thấy mình tự quyết.
2. **Ghép đặt tạo sáng tạo.** Ở Sephiria, cách xếp đồ trong túi quyết định sức mạnh (bia đá tăng cho món đặt kề bên). Backpack Battles và Luck be a Landlord cũng vậy. Mỗi món nhỏ không mạnh; chỗ đặt và thứ đặt cạnh nó mới mạnh. Người chơi tự "phát minh" ra build.
3. **VFX là phần thưởng.** Build càng mạnh thì màn hình càng nổ: nhiều đạn hơn, vòng to hơn, màu rực hơn. Sức mạnh phải nhìn thấy được, không chỉ là con số trong bảng.
4. **Leo thang nhanh.** Mới vào ván thì yếu; 10 phút sau đã quét cả màn hình. Cảm giác "mình mạnh lên rồi" đến liên tục, mỗi 30–60 giây có một nấc.

Điểm yếu cần tránh (người chơi Sephiria cũng chê): nhiều món vô dụng, không đổi được build giữa ván. Vì vậy món nào cũng phải có ít nhất một chỗ ghép hay, và phải luôn cho người chơi xếp lại khay.

**Bản nháp v3 đầu tiên đã bỏ hết may rủi. Đó là sai lầm, mục 4 dưới đây sửa lại.**

## 1. Năm trụ cột mới

1. **Cách giết quyết định món ăn.** Mỗi quái nguyên liệu có một cách sơ chế đúng. Giết đúng cách thì rơi nguyên liệu tươi, giết sai thì nguyên liệu dập.
2. **Trận nào cũng phải đọc được.** Ít quái hơn nhưng nguy hiểm hơn: mỗi loài có một đòn báo trước rõ ràng, phải né và chọn mục tiêu.
3. **Đi bộ trong thế giới, không bấm menu.** Lối ra là khe vách đá; bước qua khe nào là chọn đường đó.
4. **Hên xui có kiểm soát + ghép đặt sáng tạo** (mục 4: Chảo Lửa).
5. **Sức mạnh phải nhìn thấy.** Mỗi nấc build đổi rõ VFX của đòn đánh.

Tính năng nào không phục vụ ít nhất một trụ cột thì bỏ hoặc hoãn.

## 2. Vòng chơi

**Chuyến đi (10–15 phút):** Làng → cổng → 3–4 khu nối nhau → Lửa trại (nấu, chọn ngả) → khu chốt (tinh anh hoặc Bếp Trưởng) → về làng giao phiếu, nghe truyện.

**Một khu (60–120 giây):** bước vào → mục tiêu hiện 1 dòng → 2–3 đợt quái → khe vách mở, có biển ghi tên điểm kế → bước qua.

**Ba quyết định mỗi khu:** giết con nào bằng dụng cụ nào, nhặt hay bỏ nguyên liệu, đi khe nào.

## 3. Đánh nhau

**Nút bấm (giữ luật ít nút):**
- Chuột trái: đánh, combo 3 nhát của dụng cụ đang cầm
- Space: lướt
- Q: đổi giữa 2 dụng cụ
- E: **Nếm** (ăn cả chảo khi thanh đầy, mục 4) và Nấu Hoàn Hảo
- Bỏ tự đánh. `--auto-swing` chỉ dùng để chạy thử.

**Quái:**
- Trên sân mỗi lúc **6–20 con**, chia đợt 2–3 lần. Bỏ đàn hàng trăm con.
- Mỗi loài có **1 đòn có báo trước** (dùng hệ telegraph đang có) và **1 kiểu di chuyển** riêng (lăn, nhảy, bắn, đứng gác). Ví dụ: cà chua lăn thẳng, ớt phun lửa theo hình nón, bắp đứng gác rồi bắn hạt.
- **Điểm yếu sơ chế:** mỗi loài cần một trong 4 cách: Chặt (dao phay), Đập (chảo gang), Thái (dao thái), Nướng (đòn lửa).
  - Kết liễu đúng cách: rơi **nguyên liệu tươi** (sáng, hiếm).
  - Kết liễu sai cách: rơi **nguyên liệu dập** (vẫn nấu được nhưng món yếu hơn).
  - Phải mang 2 dụng cụ để đổi, nên chọn dụng cụ trước chuyến đi là một quyết định thật.
- **Tinh anh "Thượng Hạng":** có vỏ, phải sơ chế theo thứ tự 2 bước (ví dụ đập vỡ vỏ rồi mới thái). Rơi nguyên liệu quý.

**Cảm giác đánh:**
- Giữ số sát thương cho mọi đòn và bảng TOTAL DMG (user muốn thấy). Chí mạng / điểm yếu hiện to hơn.
- Không hitstop, không slow-mo.
- Đòn trúng được làm nổi bằng hạt, âm thanh và rung camera nhẹ.

## 4. Chảo Lửa: nấu ăn là build, hên xui là gia vị

Hệ build duy nhất trong chuyến đi. Đây là cách làm riêng của Lilchef cho thể loại "xếp đồ ghép kề": đồ để xếp là nguyên liệu, còn ô xếp là một **chảo đang nóng**.

**Chảo:**
- Lưới 4×4 ô. Ô giữa nóng nhất, rìa ấm, góc nguội.
- Mỗi nguyên liệu đặt trên chảo cho một hiệu ứng nhỏ theo vị của nó: Cay thì đòn gây cháy, Ngọt thì hồi máu khi giết, Nổ thì đòn thứ 3 nổ, Sét thì nảy sang con bên cạnh...
- **Nhiệt:** ô nóng hơn thì hiệu ứng mạnh hơn. Nhưng nguyên liệu để ô nóng quá lâu sẽ **cháy khét** (mất tác dụng), nên phải xếp lại và đảo chảo.
- **Ghép kề:** hai nguyên liệu nằm cạnh nhau ghép vị theo Bánh Xe Vị. Ví dụ Cay + Nổ thành "lửa nổ" (vụ nổ để lại vũng cháy), Chua + Sét thành "điện phân" (quái bị làm chậm thì dẫn sét).
- **Đồ chảo (hiếm):** vài vật đặt lên chảo không phải nguyên liệu mà thay đổi luật, ví dụ nắp nồi (mọi ô kề nó nóng thêm một nấc), muối hột (nguyên liệu kề nó không bao giờ cháy).

**Hên xui:**
- Mỗi đợt quái dọn xong mở **Nắp Vung**: ra 3 nguyên liệu hoặc đồ chảo ngẫu nhiên, chọn 1 để đặt lên chảo.
- Nguyên liệu tươi (giết đúng cách, mục 3) làm Nắp Vung ra món hiếm hơn. Vậy là kỹ năng đánh nghiêng hên xui về phía mình.
- **Trúng đậm:** khoảng 1/30 lần mở ra nguyên liệu Hoàng Kim, chiếm 2 ô và đổi hẳn đòn đánh. Có hiệu ứng mở nắp riêng để người chơi nhớ.
- **Nấu Hoàn Hảo:** khi một nguyên liệu chín tới đúng lúc (thanh nhiệt chạm vạch vàng), bấm E thì nó thăng hạng. Đây là lúc tay "nấu" thật.
- Ở lửa trại được xếp lại cả chảo miễn phí, và bỏ được 1 món để có chỗ. Đây là cách sửa lỗi "không đổi được build" của Sephiria.

**Nếm (E):** khi thanh Nếm đầy (do giết quái), bấm E để "ăn" cả chảo: trong 6 giây mọi hiệu ứng trên chảo mạnh gấp đôi kèm VFX bùng to. Đây là khoảnh khắc đỉnh của mỗi trận.

**VFX theo build:**
- Mỗi vị có một bộ hiệu ứng riêng cho đòn đánh: Cay ra lửa, Sét ra tia nảy, Ngọt ra hạt hồng...
- Càng nhiều nguyên liệu cùng vị trên chảo, hiệu ứng vị đó càng to và dày.
- Nhìn màn hình là biết build đang đi theo vị nào.

**Giữ gì giữa các chuyến:**
- Chảo xoá khi về làng hoặc khi chết.
- Giữ lại: công thức (mở thêm nguyên liệu vào bể Nắp Vung), dụng cụ, tiến độ truyện.
- Ở làng chọn **3 nguyên liệu khởi đầu** đặt sẵn trên chảo, để đầu chuyến đã có hướng build.

**Bỏ:** mở nắp chuông 3 đĩa kiểu cũ (Nắp Vung thay thế, gắn với chảo), sổ menu 4 nhánh, điểm thành thạo, trường phái, tẩm vị, cây rèn nhiều nhánh, trò đoán chữ ở nồi làng. Lò rèn còn một việc: nâng dụng cụ +1.

## 5. Thế giới và nhịp đi

- **Giữ hòn đảo Nhật Ký Du Hành** (hình vẽ, 6 vùng quanh Hồ Vô Vị, Đại Tiệc giữa hồ), nhưng **rút còn 6 vùng × 7 điểm**:
  - 3 khu thường, 1 lửa trại, 1 khu rẽ ngả, 1 tinh anh gác cổng, 1 Bếp Trưởng.
  - Tổng cộng 42 điểm, cộng làng và Đại Tiệc. Khoảng 3 phút mỗi điểm, cộng thời gian ở làng và đoạn truyện, ra đúng mức 2–3 tiếng.
- **Không còn bật bản đồ sau khi dọn khu.**
  - Khe vách mở, mỗi khe có biển nhỏ ghi icon và tên điểm phía sau.
  - Bước qua khe nào là đi điểm đó.
  - Phím B mở Nhật Ký xem đường đã đi.
- **Về làng** chỉ ở lửa trại hoặc sau khi thắng Bếp Trưởng.
- **Chết:** mất túi nguyên liệu và món chưa ăn. Giữ công thức, dụng cụ, tiến độ truyện. Hồi sinh ở lửa trại gần nhất, không chạy lại từ đầu, vì đây là game phiêu lưu chứ không phải roguelite.
- **Bỏ khoá danh tiếng.** Vòng ngoài mở theo truyện: thắng Bếp Trưởng hồi trước.

## 6. Mục tiêu khu (mỗi vùng dùng 4 loại)

| Loại | Cách chơi | Thời gian |
|---|---|---|
| Dọn khu | 2–3 đợt quái, đợt cuối có tinh anh | 60–90 s |
| Hái nóng | Gom đủ 5 nguyên liệu tươi trước khi sương Vô Vị khép lại sân | 90 s |
| Giữ nồi | Bảo vệ nồi đang ninh 60 giây; quái nhắm vào nồi | 60 s |
| Đuổi bắt | Một nguyên liệu vàng bỏ chạy, phải dồn vào góc rồi kết liễu đúng cách | 45–90 s |
| Tinh anh | Một con Thượng Hạng cùng đám đệ | 60–120 s |
| Bếp Trưởng | Trận trùm có giai đoạn; giữa trận phải Nếm đúng vị khắc chế | 3–5 phút |

## 7. Bếp Trưởng

- Mỗi Bếp Trưởng có **3 giai đoạn**. Giai đoạn 2 phủ một vị lên sân (ví dụ Mụ Giấm làm sân chua, trừ máu theo giây).
- Nếm (E) khi trên chảo có **vị khắc chế** thì xoá hiệu ứng sân. Vòng khắc chế đi theo Bánh Xe Vị đang có.
- Nhờ vậy xếp chảo trước trận ở lửa trại là một quyết định thật.

## 8. Giữ gì từ code hiện có

| Giữ | Đổi | Bỏ hoặc tắt |
|---|---|---|
| HordeManager (vẽ quái nhanh), telegraph, boss | Số quái mỗi đợt, AI theo loài | Đàn quái vô tận, tự đánh |
| Dụng cụ + đổi tay, lướt 3 lượt | Thêm điểm yếu sơ chế; quy tắc kết liễu ra nguyên liệu tươi/dập | Cây nâng cấp nhiều nhánh, trường phái, tẩm vị |
| Nguyên liệu theo vùng, Kho | Thêm độ tươi; nguyên liệu thành ô trên Chảo Lửa | Mở nắp chuông kiểu cũ, thành thạo |
| Bánh Xe Vị (quan hệ vị) | Dùng cho vị món và khắc chế Bếp Trưởng | Ghép vị kiểu thẻ bài |
| PlateData, PlateMap (Nhật Ký) | 42 điểm; đi bằng khe vách | Bật bản đồ sau khi dọn khu |
| Khu khe núi (vách, đèn, nền shader) | Làm mẫu cho mọi khu | Cây tròn, cỏ phẳng |
| Cốt truyện, phiếu gọi món | Phiếu chỉ còn là nhiệm vụ truyện | Danh tiếng làm khoá |

## 9. Thứ tự làm (playtest sau mỗi bước)

1. **Nhịp khu:**
   - Bỏ bật bản đồ; khe vách có biển ghi điểm kế, bước qua là đi.
   - Quái 6–20 con theo đợt, tắt tự đánh.
   - Chơi thử 1 chuyến ở Firework Grove.
2. **Sơ chế:**
   - Điểm yếu theo loài, rơi nguyên liệu tươi/dập, phím Q đổi dụng cụ.
   - Mỗi loài 1 đòn báo trước.
3. **Chảo Lửa:**
   - Lưới 4×4 có nhiệt, ghép kề, Nắp Vung ngẫu nhiên sau mỗi đợt, Nếm (E).
   - VFX theo vị.
   - Bỏ mở nắp chuông kiểu cũ.
4. **Mục tiêu khu:** Hái nóng, Giữ nồi, Đuổi bắt.
5. **Bếp Trưởng:** 3 giai đoạn, vị khắc chế. Làm Mụ Giấm trước.
6. **Bản đồ:** rút xuống 42 điểm, nhân bản nội dung cho 5 vùng còn lại.

**Thước đo vui:**
- Trong 30 giây đầu của mỗi khu, người chơi đã phải chọn giết con nào bằng gì.
- Không khu nào dài quá 2 phút, trừ trận trùm.
- Mỗi khu có ít nhất 1 quyết định có hậu quả.
- Mỗi 30–60 giây có một nấc mạnh lên nhìn thấy được.
- Khi chơi thử, người chơi phải kể được ít nhất một lần "trúng đậm".
