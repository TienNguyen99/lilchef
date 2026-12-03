# Menu Build: làng chọn bài, ván rút bài

Bản thiết kế (2026-12-03). Chưa làm code, cần duyệt trước.

## Ý chính

- **Làng = chọn bộ bài.** Người chơi nấu và nâng cấp món vĩnh viễn, rồi chọn **menu mang theo**.
- **Ván = rút bài.** Quái rơi nguyên liệu ngẫu nhiên. Có nguyên liệu gì thì nấu được món nào trong menu, và nấu ở hạng đĩa nào. Đó là build của ván này.
- Mỗi nhân vật cầm 1 vũ khí, có menu riêng thuộc 2 vị của mình (đã có `CHAR_FLAVORS`).

## Cái gì giữ lại, cái gì mất

| Thứ | Qua phòng / qua map trong ván | Chết / hết ván |
|---|---|---|
| Món đã nấu trong ván (khay, cấp món, Ghép Vị) | Giữ | Mất |
| Nguyên liệu thường (pantry) | Giữ | Mất |
| Nguyên liệu quý (prime) | Giữ | **Mang về làng** |
| Xu | Giữ | Mang về (như hiện tại) |
| Món đã mở + cấp vĩnh viễn + chỉ số "lần ăn đầu" | — | **Giữ mãi** |
| Điểm thành thạo món (từ nấu trong ván) | Tích luỹ | **Mang về** |

Trong một ván, build mạnh dần qua từng phòng và không mất khi sang map mới. Chết thì build tạm thời mất, nhưng nguyên liệu quý và tiến trình ở làng thì không.

## Không phá công sức: về lv 1 nhưng không về số 0

Mỗi ván bắt đầu lại build, nhưng công sức ván trước luôn được giữ một phần:

- **Thành thạo món (mới):** mỗi lần nấu món trong ván, món đó được điểm thành thạo vĩnh viễn, đĩa hạng càng cao càng nhiều điểm. Đủ điểm thì món lên cấp vĩnh viễn, không cần tốn nguyên liệu quý.
- **Khởi đầu theo cấp làng:** món cấp vĩnh viễn 2 thì ván sau nấu lần đầu đã ở cấp 2, không phải lv 1.
- **Khay khởi đầu:** món mạnh nhất trong menu được dọn sẵn 1 đĩa thường ngay phòng đầu, nên không có ván nào trắng tay từ đầu.
- **Chết vẫn có lãi:** điểm thành thạo và nguyên liệu quý đã nhặt đều mang về.

Như vậy hên xui chỉ quyết định ván này mạnh theo hướng nào. Ván nào cũng làm menu mạnh thêm.

## Vòng lặp

1. Ở làng: chọn nhân vật và menu mang theo (4 ô lúc đầu).
2. Vào ván, đánh quái, nhặt nguyên liệu thường và nguyên liệu quý.
3. Phòng sạch quái: nấu ở Camp Stove (phím C). Chỉ món trong menu mang theo mới hiện ra; nguyên liệu quyết định nấu được hạng đĩa nào.
4. Cloche (đầy Cảm Hứng) dọn 3 đĩa ngẫu nhiên, nhưng **chỉ rút từ menu mang theo**.
5. Hết ván: mang nguyên liệu quý về làng.
6. Ở làng: dùng nguyên liệu quý để mở món mới, nâng món, mở thêm ô menu. Rồi quay lại bước 1.

## Ở làng có gì mới

- **Bếp Làng — nấu lần đầu:** mở công thức (đã có: Sổ Menu, trang công thức). Ăn lần đầu được **+1 chỉ số nhỏ vĩnh viễn** tuỳ món (ví dụ +2% sát thương, +3 máu). Chỉ một lần mỗi món, nên khám phá món mới luôn có thưởng.
- **Nâng món:** tốn nguyên liệu quý. Món ở cấp cao hơn khi nấu trong ván sẽ khởi đầu mạnh hơn (ví dụ bắt đầu ở cấp 1 thay vì 0).
- **Menu mang theo:** bảng chọn món, mặc định 4 ô và mở dần lên 6. Món phải thuộc 2 vị của nhân vật. Món không vị thì nhân vật nào cũng mang được.
- Không thêm phím mới: bảng này mở trong Bếp Làng.

## Hên xui nằm ở đâu

- Quái rơi nguyên liệu vị nào (đã có: `LarderData.KIND_DROP`).
- Cloche dọn 3 đĩa nào, hạng đĩa nào (đã có: `roll_offer`, có bảo đảm sau 8 lần trượt).
- **Mới — xếp khay:** thứ tự món trên khay quan trọng. Hai món cạnh nhau mà là cặp vị kề nhau trên Bánh Xe Vị thì cả hai mạnh thêm một bậc. Người chơi tự quyết món mới đặt vào ô nào, nên vận may vẫn cần kỹ năng xếp.

## Lôi kéo người chơi (học từ roguelite, không chép)

Các game kiểu Sephiria giữ người chơi bằng: mất đồ trong ván nhưng giữ một loại tiền để mở khoá vĩnh viễn, cây kỹ năng mở dần, nhân vật hoặc NPC mới ở làng, và combo đồ khiến mỗi ván một khác. Chỗ người chơi hay chê là nâng cấp vĩnh viễn quá nhỏ, khó nhận ra.

Lilchef làm theo kiểu của mình:

- **Mỗi ván đều có lãi:** luôn mang về ít nhất vài nguyên liệu quý, kể cả khi chết sớm.
- **Thấy rõ tiến bộ:** món mới mở thì hiện ngay trong menu mang theo, và chỉ số "lần ăn đầu" ghi trong Sổ Menu.
- **Tò mò công thức:** trang công thức thất lạc, món bí mật (ô "???") chỉ mở khi tìm được.
- **Làng lớn dần:** nhà mới, NPC mới (đã có Làng Đầu Bếp với các nhà thưởng vĩnh viễn).
- **Co-op:** mỗi người một menu và 2 vị riêng, nên đội ghép vị với nhau trên Bánh Xe Vị.

## Đã có / cần làm

Đã có: Sổ Menu và công thức, nguyên liệu quý mang về, Camp Stove, Cloche `roll_offer`, Bánh Xe Vị, 2 vị mỗi nhân vật, 1 vũ khí.

Cần làm:
1. Dữ liệu "menu mang theo" theo nhân vật trong save (`meta`), cùng bảng chọn trong Bếp Làng.
2. Camp Stove và Cloche chỉ dùng món trong menu mang theo.
3. Chỉ số "lần ăn đầu" vĩnh viễn: bảng giá trị mỗi món, cộng vào chỉ số khi vào ván.
4. Thành thạo món: nấu trong ván cho điểm vĩnh viễn, đủ điểm lên cấp; nâng nhanh bằng nguyên liệu quý; món cấp cao khởi đầu mạnh hơn trong ván. Khay khởi đầu 1 đĩa.
5. Xếp khay có thứ tự, thưởng khi hai món kề nhau là cặp vị kề nhau.
6. Bảo đảm mỗi ván mang về tối thiểu nguyên liệu quý.

Thứ tự đề xuất: 1 → 2 → 4 (đủ chơi thử vòng lặp và thấy công sức được giữ), rồi 3, 5, 6.

## Đã làm (2026-12-03)

- Bước 1, 2, 4: menu mang theo 6 món (nút MENU ở Nồi Làng), ván chỉ rút từ menu, thành thạo món (6 / 20 điểm), khay khởi đầu.
- Bước 3: mỗi món từng nếm = +1% sát thương vĩnh viễn (đếm theo `meta.tasted`), có thông báo lần đầu.
- Bước 5: món kề nhau trên khay theo thứ tự ăn, cặp vị kề nhau trên Bánh Xe Vị → cả hai x1.15. Người chơi quyết thứ tự bằng việc chọn ăn món nào trước.
- Bước 6: hết ván mà nhặt chưa đủ 2 nguyên liệu quý thì được bù cho đủ 2 (của nhân vật đang chơi).
