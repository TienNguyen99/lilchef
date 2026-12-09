# Kịch bản chi tiết: Đĩa Thế Giới

**Viết lại 2026-12-09 theo `docs/story_design.md` (đã duyệt):** không gom mảnh; Trà Lửa; chén Canh Đoàn Viên cướp vị giác; 7 cú lật bàn; 5 kết. Bản đầu duyệt 2026-12-04. Đi kèm `docs/story_design.md`. Lời thoại tiếng Việt để duyệt; trong game dùng bảng tên tiếng Anh như hiện tại. Mỗi khung thoại tối đa 2 câu.

**Ký hiệu**
- **[Cảnh]**: chuyện gì xảy ra trên màn hình.
- **Tên:** lời thoại.
- *(Kích hoạt)*: điều kiện để cảnh này chạy.
- Đầu bếp không mặt **không bao giờ nói thành lời**. Họ chỉ gật đầu, lắc đầu, hoặc nấu ăn. Người chơi tự điền tiếng nói của mình.

---

## MỞ ĐẦU: Lửa còn cháy

### Cảnh 0.1: Tỉnh dậy
*(Kích hoạt: game mới)*
- **[Cảnh]** Màn đen. Tiếng lửa tí tách. Ánh cam hiện dần. Đầu bếp nằm cạnh bếp đá giữa làng. Sương xám bao quanh.
- **Ông Gác Lửa:** Lửa còn cháy. Vậy là còn hy vọng.
- **Ông Gác Lửa:** Con không nhớ gì sao? Không sao. Ở đây chẳng ai còn nhớ mùi vị nữa.
- **[Cảnh]** Ông đưa con dao (vũ khí đầu tiên). Hướng dẫn di chuyển.

### Cảnh 0.2: Món đầu tiên
- **Ông Gác Lửa:** Nấu gì đi. Một món thôi, cho làng nhớ mình còn sống.
- **[Cảnh]** Hướng dẫn nấu. Khi món chín, sương quanh bếp lùi lại một chút và màu cỏ hiện ra.
- **Ông Gác Lửa:** Thấy không? Vị đẩy được sương.
- *(Mầm phản bội: ông nhìn ngọn lửa, không nhìn đầu bếp.)*

### Cảnh 0.3: Phiếu đầu tiên
- **Bà Mơ:** Khách lạ à? Quán ta hết chanh từ lâu rồi.
- **Bà Mơ:** Suối phía nam còn chanh rừng. Nếu con dám đi.
- **[Cảnh]** Phiếu gọi món đầu tiên ghim lên HUD.

### Cảnh 0.4: Suối Chanh (khu hướng dẫn)
- **[Cảnh]** Hướng dẫn đánh và dash. Cuối khu, một khối sương đặc tụ lại thành hình người, không có mặt.
- **[Cảnh]** Đánh tan nó thì màn hình loé trắng, ký ức chớp 1 giây: một bàn tay đặt nồi giữa chiếc đĩa lớn.
- **Ông Gác Lửa** *(về làng)*: Con thấy gì à? ... Sương hay làm người ta mơ. Đừng tin nó.

### Cảnh 0.5: Chén Trà Lửa đầu tiên
*(Kích hoạt: mỗi lần về làng; lần đầu có thoại)*
- **[Cảnh]** Bé Tiêu bưng ra một chén trà bốc khói cam. Gác Lửa đẩy chén về phía đầu bếp.
- **Ông Gác Lửa:** Uống đi, cho ấm lưỡi. Lưỡi con tốt lắm, ta nhìn là biết.
- **[Lựa chọn]** Uống (hồi đầy máu, nếm món tinh hơn chuyến sau) / Đặt xuống (không buff).
- **Ông Gác Lửa** *(nếu đặt xuống)*: Con chê trà ta à? ...Thôi, lần sau vậy.
- *(Game đếm số lần từ chối; ≥ 5 lần mở Kết 5. Uống xong, một nhãn vị trên HUD chớp xám nửa giây.)*

---

## HỒI 1: Vành trong

### Cảnh 1.1: Bản đồ
*(Kích hoạt: mở Đĩa Thế Giới lần đầu)*
- **Ông Gác Lửa:** Thế giới này là một chiếc đĩa. Từng có Bánh Xe Vị đặt trên đó.
- **Ông Gác Lửa:** Một đêm, đĩa nứt làm sáu. Sáu học trò của thầy hoá điên, mỗi người bị một vị nuốt.
- **Ông Gác Lửa:** Nấu cho họ vị ngược lại. Ngọt chữa chua, umami chữa cay. Vậy là vùng lành.
- *(Lời nói dối đầu tiên. Lần chơi lại, người chơi sẽ nhận ra.)*

### Cảnh 1.2: Đường Ghép đầu tiên
*(Kích hoạt: lần đầu đi 2 vùng kề nhau)*
- **[Cảnh]** Chỉ vàng nối 2 vùng sáng lên. Chữ: "Đường Ghép: Chua · Umami".
- Không có lời thoại, chỉ một tiếng chuông nhỏ.

### Cảnh 1.3: Dân làng xuất hiện
Gặp lần lượt khi làng có đủ danh tiếng:
- **Thợ rèn Đồng:** Dao đẹp đấy. Ta từng rèn dao cho... thôi, chuyện cũ.
- **Cô Lúa:** Ruộng chết hết rồi. Nhưng hạt giống thì còn, nếu ai đó đẩy được sương.
- **Bé Tiêu:** Chú nấu ngon không? Con muốn học! Con muốn nấu được vị của riêng con!
- *(Câu của Bé Tiêu lặp lại đúng điều Gác Lửa thèm muốn.)*

### Cảnh 1.4: Mở đường tới Mụ Giấm
*(Kích hoạt: danh tiếng 3 + dọn 3 khu vùng Chua + có món đặc trưng "Dưa Chua Tuyết")*
- **Ông Gác Lửa:** Phía nam, Mụ Giấm bị vị chua nuốt. Bà ta ngâm cả người sống vào hũ.
- **Ông Gác Lửa:** Mang vị ngọt tới. Và nhớ nếm thật kỹ mọi thứ trên đường, lưỡi con cần học lại.

### TRẬN: Mụ Giấm (Chua)
- **Trước trận:** Để ta giữ con. Mãi mãi.
- **Giữa trận (còn nửa máu):** Con nếm cho ai vậy, con có biết không?
- **Thua:** Ta không điên. Ta ngâm cả làng để giấu họ khỏi sương... và khỏi lão.
- **Thua:** Đi đi. Nhưng đừng uống thứ gì lão rót.
- **[Cảnh]** Khiên chua vỡ khi trúng vị ngọt. Hũ giấm mở ra, người làng bước ra. Vùng Chua lành, cả làng có lại màu xanh lá. *(Cú lật 1)*

### Ký ức 1: Dưa chua mùa đông
*(Kích hoạt: nấu "Dưa Chua Tuyết" lần đầu)*
- **[Hình]** Một căn bếp tuyết. Người không rõ mặt dạy cô bé ngâm dưa. Mép phải khung hình có một bóng cậu bé bị cắt mất nửa.
- **Chữ:** "Ngâm cho lâu, để mùa đông còn có cái ăn."

---

## HỒI 2: Ba người học trò

### Cảnh 2.1: Lửa trại xa
- **Ông Gác Lửa:** Mỗi lửa trại là một góc bếp cũ. Thắp lên, lần sau con đi từ đó.

### TRẬN: Lão Tương (Umami)
- **Trước trận:** Chưa đủ lâu. Chưa bao giờ đủ lâu.
- **Giữa trận:** Ta ủ ký ức của họ để không ai lấy được. Kể cả... lão ta.
- **Thua (thì thầm):** Đừng uống gì ở bếp làng.

### Ký ức 2: Nồi tương một năm
- **[Hình]** Hai người ngồi chờ bên chum tương dưới trăng. Sau lưng họ, cửa hầm hé mở, có ai đó đứng nhìn.
- **Chữ:** "Thứ ngon nhất phải chờ."

### TRẬN: Bà Hoả (Cay)
- **Trước trận:** Ít ra cái nóng còn thật.
- **Giữa trận:** Ngươi không cảm thấy gì sao? Ta sẽ làm ngươi cảm thấy!
- **Thua:** Lạ thật... ngươi nấu giống thầy ta.

### Ký ức 3: Nước mắt ớt
- **[Hình]** Một cô gái khóc vì cắn ớt, người thầy cười. Góc khung: một bàn tay nhỏ đang giấu quả ớt sau lưng.
- **Chữ:** "Cay để biết mình còn sống."

### TRẬN: Ông Mật (Ngọt)
- **Trước trận:** Ngủ đi. Ở đây không ai buồn.
- **Giữa trận:** Ngươi đã từng làm ai đó vui chưa? Hay chỉ làm món cho chính mình?
- **Thua:** Hãy hỏi Bà Mơ về đêm đó. Bà ấy thấy hết.

### Ký ức 4: Kẹo ngày mất mùa
- **[Hình]** Cả làng xếp hàng nhận kẹo. Một cậu bé đứng ngoài hàng, tay không.
- **Chữ:** "Ai cũng có phần. ...Gần như ai cũng có."

### Cảnh 2.2: Nghi ngờ
*(Kích hoạt: giao phiếu 3 của Bà Mơ)*
- **Bà Mơ:** Đêm đó ta thấy hai người bên nồi. Một người cầm nồi, một người ôm củi.
- **Bà Mơ:** Người cầm nồi... không có mặt. Giống con.
- **[Cảnh]** Bà Mơ nhìn đầu bếp thật lâu. Đầu bếp lùi lại. *(Cú lật 2)*

### Cảnh 2.2b: Trang công thức Trà Lửa
*(Kích hoạt: nhặt trang sổ thất lạc ở vùng Ngọt hoặc Umami, sau 2 Bếp Trưởng)*
- **[Cảnh]** Trang sổ cháy mép: "Trà Lửa. Cho đứa nhỏ nhất. Mỗi ngày một chén."
- **[Cảnh]** Đầu bếp đặt tay mình cạnh nét chữ. Giống hệt. *(Cú lật 3)*
- **Ông Gác Lửa** *(về làng, nếu đưa trang cho ông)*: Ồ, công thức cũ. Thầy ta viết đấy. ...Uống đi, nguội mất.

### Cảnh 2.3: Bé Tiêu lén lút
- **[Cảnh]** Đêm. Bé Tiêu múc nước từ dưới bếp làng vào ấm trà. Thấy đầu bếp, nó giật mình làm đổ một ít; nước loang ra, cỏ chỗ đó hoá xám.
- **Bé Tiêu:** Con... pha trà cho chú mà. Ông bảo vậy.

### CẢNH 2.4: CANH ĐOÀN VIÊN *(Cú lật 4)*
*(Kích hoạt: chữa xong vùng thứ 4 rồi về làng)*
- **[Cảnh]** Tiệc mừng. Đèn lồng, bàn dài, dân làng cười. Gác Lửa bưng ra một chén canh trong veo.
- **Ông Gác Lửa:** Chén này ta nấu cả đời. Con xứng đáng uống đầu tiên.
- **[Lựa chọn, chỉ khi đã từ chối Trà Lửa ≥ 5 lần]** Uống / **Đặt chén xuống** (sang nhánh Kết 5, xem cảnh 2.4b).
- **[Cảnh]** Đầu bếp uống. Không có vị gì. Rồi các nhãn vị trên HUD tắt xám từng cái một. Đầu bếp nếm món trên bàn, đứng im.
- **[Cảnh]** Gác Lửa múc một muỗng từ bếp làng, nếm, và nước mắt chảy dài.
- **Ông Gác Lửa:** Cảm ơn con. Giờ ta mới biết món ăn có vị.
- **[Cảnh]** Bếp làng nứt ra thành nồi khổng lồ, sương tràn ngập làng, dân làng đứng bất động.
- **Bé Tiêu** *(sau lưng ông)*: Con xin lỗi... ông hứa dạy con.
- **[Cảnh]** Gác Lửa quay lại. Lần đầu thấy rõ mặt ông: gương mặt trong các ký ức.
- **Ông Gác Lửa:** Thầy vẫn chưa nhận ra à? Mặt này của thầy. Giờ cả cái lưỡi cũng vậy.
- **[Cảnh]** Một cú vung muôi, đầu bếp văng ra rìa đĩa. Màn hình đen.

### Cảnh 2.4b: Chén Không Uống *(nhánh Kết 5)*
- **[Cảnh]** Đầu bếp đặt chén xuống. Cả làng im lặng.
- **Ông Gác Lửa:** ...Con biết rồi à. Vậy thì ta lấy cái lưỡi khác.
- **[Cảnh]** Ông chụp lấy Bé Tiêu, đổ chén canh vào miệng nó. Bé Tiêu ngã xuống, nhãn vị trên đầu nó tắt xám.
- **[Cảnh]** Đầu bếp lao tới, bị đánh văng ra rìa đĩa. Hồi 3 nhánh này: mình còn vị giác, đi cứu Bé Tiêu mất vị.

---

## HỒI 3: Nấu bằng ký ức

### Cảnh 3.1: Rìa đĩa
- **[Cảnh]** Tỉnh dậy cạnh lửa trại nhỏ. Mụ Giấm đang khuấy nồi. HUD vị toàn "???".
- **Mụ Giấm:** Ăn đi.
- **[Cảnh]** Đầu bếp ăn. Không phản ứng. Mụ Giấm nhìn rất lâu.
- **Mụ Giấm:** Con... không nếm được nữa phải không.
- **Mụ Giấm:** Thì ta nếm cho. Ta nợ con chuyện hũ giấm.
- *(Từ đây: món nấu ra màu xám, gợi ý món kết hợp ẩn. Mụ Giấm nói 1 câu sau mỗi món: "Chua quá." "Thiếu cay." "Được rồi đấy.")*

### Cảnh 3.2: Trại mới thay làng
- **[Cảnh]** Các Bếp Trưởng đã chữa lần lượt về trại. Lão Tương mang chum, Bà Hoả mang than, Ông Mật mang hũ mật.
- **Ông Mật:** Vị không ở trên lưỡi đâu. Nấu lại món con nhớ nhất xem.
- **[Cảnh]** Nấu món ký ức cùng Ông Mật và Mụ Giấm (theo công thức trong Sổ Thực Đơn): **Ngọt · Chua** sáng lại trên HUD. Ngọt về trước.
- **Bà Hoả:** Tới ta. Khóc một trận cho ra hồn nào.
- **[Cảnh]** Nấu cùng Bà Hoả và Lão Tương: **Cay · Umami** sáng lại.
- *(Lời ở lửa trại hồi này đổi: đầu bếp đưa món cho người khác trước, chờ họ gật.)*

### TRẬN: Thầy Sấm (Sét) *(Cú lật 5)*
*(Đánh khi chưa có lại vị Sét: khiên chỉ mòn bằng vị Nổ đoán theo màu khói)*
- **Trước trận:** Thầy đặt nồi. Đừng giả vờ vô tội.
- **Giữa trận:** Thầy biết đĩa không chịu nổi vị thứ bảy. Thầy vẫn nấu.
- **Thua:** Thầy đặt nồi, còn lão thổi lửa. Cả hai đều có tội.
- **[Cảnh]** Vị **Sét** sáng lại.

### Ký ức 5: Câu hỏi
- **[Hình]** Thầy Sấm lúc trẻ hỏi thầy. Sau lưng, một cậu bé ôm ấm trà.
- **Chữ:** "Sao thầy không hài lòng với 6 vị?"

### Cảnh 3.3: Bếp Trưởng Pháo *(Cú lật 6 ở trận cuối)*
- **Bếp Trưởng Pháo:** Không đánh nữa. Ta đi với thầy. Một màn pháo hoa cuối, cho đẹp.
- **[Cảnh]** Ông đi theo vào trận cuối. Vị **Nổ** chỉ sáng lại khi ông nổ.

### Ký ức 6: Pháo hoa mừng Bánh Xe
- **[Hình]** Pháo hoa trên chiếc đĩa lành. Cả 6 học trò ngửa mặt nhìn. Đứa thứ bảy nhìn xuống chén trà.
- **Chữ:** "Mừng Bánh Xe Vị. Mừng mọi người."

---

## TRẬN CUỐI: Vị Thứ Bảy

*(Làng cũ, quanh nồi khổng lồ. Gác Lửa đeo mặt thầy, mang lưỡi thầy.)*

### Giai đoạn 1: Cái lưỡi hoàn hảo
- **Ông Gác Lửa:** Ta nếm được hết rồi, thầy ạ. Thầy định nấu gì, ta biết trước.
- *(Cơ chế: ông "nếm" chảo của người chơi và chặn món kết hợp đang nấu; phải đổi món liên tục.)*

### Giai đoạn 2: Nắp nồi
- **[Cảnh]** Bếp Trưởng Pháo ôm bom lao vào nắp nồi.
- **Bếp Trưởng Pháo:** Đẹp không, thầy? *(Cú lật 6: ông nổ thành pháo hoa, nắp nồi vỡ, vị Nổ sáng lại.)*
- *(Nếu đủ chuỗi phiếu Bé Tiêu)* **Bé Tiêu** hất đổ ấm Trà Lửa vào bếp, dập lửa nồi: Con không pha nữa! Gác Lửa mất khiên.

### Giai đoạn 3: Gương mặt *(Cú lật 7, chỉ đủ khi đã có Ký ức 7 trọn vẹn)*
- **[Cảnh]** Gác Lửa tháo mặt thầy. Bên dưới cũng không có mặt.
- **Ông Gác Lửa:** Ta không sinh ra vô vị. Năm ta lên năm, thầy cho ta uống trà mỗi ngày.
- **Ông Gác Lửa:** Lửa Bánh Xe Vị là cái lưỡi của ta. Ta chỉ lấy lại, đúng cách thầy dạy.
- *(Thiếu điều kiện: ông chỉ nói "Thầy nợ ta." rồi đánh tiếp.)*
- **Đòn quyết định: Món Ký Ức.** Nấu không cần vị: món của bữa ăn chung với 6 học trò. Gác Lửa nếm không ra, không chặn được.

### Ký ức 7: Đêm nứt đĩa
- **[Hình]** Đặt nồi giữa đĩa. Lần này khung hình đủ: cậu học trò thứ bảy ném củi vào lửa, và ngay cạnh lò, chén trà của thầy vẫn còn bốc khói.
- **Chữ:** "Cả hai đều có tội."

---

## NĂM KẾT

### Lựa chọn ở đòn cuối
- **[Cảnh]** Gác Lửa quỳ bên nồi, cái lưỡi phát sáng trong tay đầu bếp. Hiện các lựa chọn đã mở: **Lấy lại** / **Chia đôi** / **Trả lại** / **Uống nồi**.

### Kết 1: Lưỡi Của Ta *(Lấy lại)*
- **[Cảnh]** Đầu bếp nếm lại được. Gác Lửa tan thành sương xám. Đĩa liền.
- **[Cảnh]** Làng mở tiệc, ghế của Bé Tiêu trống. Chữ: "Ngon. Nhưng thiếu một người."

### Kết 2: Chia Đôi *(kết thật; cần đủ chuỗi phiếu Bé Tiêu + Gác Lửa)*
- **[Cảnh]** Đầu bếp bẻ đôi ánh sáng, đặt một nửa vào tay ông.
- **Ông Gác Lửa** *(nếm, khóc)*: Ngọt... Đây là ngọt sao.
- **[Cảnh]** Ông đưa lại gương mặt. Đầu bếp lắc đầu, đẩy về phía ông.
- **Chữ:** "Vị của ta là vị của mọi người."
- **[Cảnh]** Bàn dài, đủ mặt: 6 Bếp Trưởng (ghế của Bếp Trưởng Pháo đặt một quả pháo), Bé Tiêu, Gác Lửa. Sau truyện, món của nhân vật kém đi một chút mãi mãi.

### Kết 3: Trả Lại *(cần thấy Cú lật 7)*
- **[Cảnh]** Đầu bếp trả hết ánh sáng cho Gác Lửa.
- **Ông Gác Lửa:** Thầy... sẽ không bao giờ nếm được nữa.
- **[Cảnh]** Nhiều năm sau. Đầu bếp không mặt ngồi giữ bếp làng, rót trà cho một khách lạ vừa tỉnh dậy. Trà này chỉ là trà.
- **Chữ:** "Uống đi, cho ấm lưỡi."

### Kết 4: Vô Vị *(thua trận cuối, hoặc chọn Uống nồi)*
- **[Cảnh]** Gác Lửa nếm trọn nồi. Cả đĩa thành màu xám.
- **[Cảnh]** Đầu bếp ngồi xuống bên nồi, nhận chén trà từ tay ông. Chữ: "Học trò thứ tám." Quay lại trước trận cuối.

### Kết 5: Chén Không Uống *(nhánh 2.4b)*
- **[Cảnh]** Đánh bại Gác Lửa bằng chính vị giác của mình, nhưng không lấy lại được lưỡi cho Bé Tiêu: lưỡi nó đã tan vào nồi.
- **[Cảnh]** Nhiều tháng sau, đầu bếp dạy Bé Tiêu nấu bằng Sổ Thực Đơn và màu khói. Nó nấu món đầu tiên, cả làng vỗ tay.
- **Bé Tiêu:** Con không nếm được. Nhưng con thấy mọi người cười.
- **Chữ:** "Điều ngày xưa không ai làm cho lão."

---

## SAU TRUYỆN: Đĩa Vàng
- Chơi lại với quái mạnh hơn; Sổ Menu có tab **Kết** hiện ô "???" cho kết chưa mở.
- Gợi ý chơi lại: "Có ai từng đặt chén trà xuống chưa?"

## PHỤ LỤC: 15 phiếu gọi món (lời khi giao)

| Dân làng | Phiếu | Lời khi giao xong |
|---|---|---|
| Ông Gác Lửa | 1. Củi khô (Nổ v1) | "Củi tốt. Lửa này phải cháy thật lâu." |
| | 2. Than đỏ (Cay v2) | "Nóng hơn nữa. Trà phải đủ nóng." *(than cho ấm Trà Lửa)* |
| | 3. "Món ta chưa từng nếm được" | "...Ta không nếm được vị. Từ nhỏ đã vậy. Đừng kể ai." (mở lựa chọn kết thật) |
| Bà Mơ | 1. Chanh rừng (Chua v1) | "Quán có mùi chanh lại rồi. Cảm ơn con." |
| | 2. Nấm + rong (Umami v1–2) | "Canh này... giống canh một người khách hay ăn. Lâu lắm rồi." |
| | 3. Trà Mật Chanh | "Đêm đó ta thấy hai người bên nồi. Người cầm nồi không có mặt. Giống con." |
| Thợ rèn Đồng | 1. Ngô sét (Sét v1) | "Lò rèn sống lại rồi!" |
| | 2. Bột nổ (Nổ v2) | "Ta từng rèn bảy con dao. Sáu con có tên. Con thứ bảy... chẳng ai đặt tên." |
| | 3. Thép sét (Sét v2) | "Con dao này của thầy họ. Nó vừa tay con đấy. Lạ ghê." (vũ khí mới) |
| Cô Lúa | 1. Mật hoa (Ngọt v1) | "Ong về rồi!" |
| | 2. Hạt từ 3 vùng | "Ruộng mọc lại rồi. Đất vẫn nhớ, chỉ người là quên." |
| | 3. Rễ sâu (vòng 3) | "Gốc rễ không bao giờ quên đâu. Con cũng vậy." |
| Bé Tiêu | 1. Ớt (Cay v1) | "Cay quá! Con muốn nấu cay hơn cả chú!" |
| | 2. Món tự nấu bất kỳ | "Ông bảo pha trà cho chú đủ 30 chén thì ông dạy con vị của riêng con..." |
| | 3. Món Đôi (nấu cùng) | "Nấu với chú vui hơn nấu một mình. Lạ ghê." (mở Bé Tiêu quay đầu ở trận cuối) |

## PHỤ LỤC: Các mầm gieo trước (chơi lại mới thấy)
- Trà Lửa luôn do Bé Tiêu pha; Gác Lửa không bao giờ uống chung.
- Uống trà xong, nhãn vị chớp xám; từ vùng thứ 3 chớp lâu hơn.
- Gác Lửa khen lưỡi đầu bếp, không bao giờ khen món.
- Mọi ký ức đều có một cậu bé với chén trà ở mép khung.
- Cỏ chỗ nước trà đổ hoá xám (cảnh 2.3).
- Phiếu của Gác Lửa luôn dẫn tới vị người chơi chưa từng nếm.

# PHẦN 2: NỘI DUNG KÉO DÀI (để đủ 2–3 tiếng)

Phần 1 là mạch chính, khoảng 40 cảnh. Phần 2 lấp đầy thời gian chơi:
- 18 sự kiện khu,
- 18 cuộc trò chuyện ở lửa trại,
- 8 cảnh chuyển hồi ở làng,
- 12 câu khi chết,
- 2 nhân vật phụ có chuỗi riêng.

Mỗi thứ chỉ chạy một lần, có cờ đã xem trong `meta`.

## A. Sự kiện 18 khu (lần đầu vào khu)

Mỗi khu có một sự kiện nhỏ: một NPC lạc, một vật kể chuyện, hoặc một thử thách phụ. Thưởng nhỏ (nguyên liệu, trang công thức, danh tiếng). Mỗi sự kiện 30–60 giây.

### Vùng Chua
| Khu | Sự kiện | Lời / chữ |
|---|---|---|
| Suối Chanh (v1) | Khu hướng dẫn (Cảnh 0.4) | — |
| Đầm Me (v2) | Hàng hũ dưa xếp thẳng tắp. Mở một hũ: bên trong là chiếc khăn tay của Bà Mơ. | Chữ khắc trên hũ: "Giữ hộ đến mùa sau." |
| Hang Giấm (v3) | Người làng bị Mụ Giấm "ngâm" trong hũ lớn, đứng ngủ. Đánh xong boss thì họ tỉnh dậy, về làng thành người bán hàng. | **Người trong hũ** *(nói mê)*: Lạnh quá... nhưng không hỏng... |

### Vùng Umami
| Khu | Sự kiện | Lời / chữ |
|---|---|---|
| Rừng Nấm (v1) | Một cây nấm khổng lồ phát sáng khi đứng gần. Đứng đủ 5 giây thì rơi trang công thức. | Chữ: "Đậm đà cần kiên nhẫn." |
| Bãi Rong (v2) | Chai thư dạt vào bờ, thư của Lão Tương viết cho thầy nhưng chưa gửi. | Thư: "Thầy ơi, nồi tương năm nay ngon lắm. Nhưng thằng bé bảy cứ đứng ngoài cửa hầm..." |
| Hầm Tương (v3) | Hầm tối, chum xếp thành mê cung. Mỗi chum là một ký ức người làng bị Lão Tương "ủ". Đập chum thì nghe một câu ký ức. | Chum 1: "Con gái tôi tên là Mơ." Chum 2: "Tôi từng biết nấu canh chua." |

### Vùng Cay
| Khu | Sự kiện | Lời / chữ |
|---|---|---|
| Bìa Rừng Ớt (v1) | Một con ớt quái nhỏ không đánh lại mà chạy trốn. Đuổi kịp thì nó thả nguyên liệu quý. | — |
| Thung Tiêu (v2) | Thợ săn tiêu lạc đường, mắt đỏ vì cay. Hộ tống anh ra khỏi khu thì về làng, mở quầy gia vị. | **Thợ săn:** Ta không nhìn thấy gì! Ngươi dẫn đường được không? |
| Lò Than Đỏ (v3) | Lò nung khổng lồ có khắc 7 vạch tên. Vạch thứ 7 bị cào xoá. | Chữ: "Bảy đứa trẻ, bảy ngọn lửa." *(mầm phản bội)* |

### Vùng Ngọt
| Khu | Sự kiện | Lời / chữ |
|---|---|---|
| Vườn Mật (v1) | Đàn ong hiền dẫn đường tới tổ mật. Đi theo, không đánh ong, thì được mật quý. | — |
| Đồng Kẹo (v2) | Trẻ con ngủ say trên đồng kẹo. Đánh thức 3 đứa thì chúng chỉ đường tắt. | **Đứa trẻ:** Ông Mật bảo ngủ thì không đói... |
| Tháp Đường (v3) | Tháp đường cao, trên đỉnh có một bức tranh vẽ 7 học trò. Mặt người thứ 7 bị rót đường che kín. | Chữ: "Ai cũng có phần." *(mầm phản bội)* |

### Vùng Sét
| Khu | Sự kiện | Lời / chữ |
|---|---|---|
| Đồng Ngô Sét (v1) | Bù nhìn rơm bị sét đánh liên tục, che cho một ổ chim. Phá cột thu lôi thì cứu được chim (chim theo về làng). | — |
| Đỉnh Bão (v2) | Thầy Sấm hiện hình từ xa, không đánh, chỉ nhìn rồi biến mất. | **Thầy Sấm:** Thầy về rồi à. Muộn quá. |
| Vực Điện (v3) | Cây cầu sét bắc qua vực, chạy giữa các nhịp sét. Đầu cầu là đường tới cầu Tương Phản. | — |

### Vùng Nổ
| Khu | Sự kiện | Lời / chữ |
|---|---|---|
| Đồi Pháo (v1) | Cây pháo hoa (đã có trong game) nổ thành chữ trên trời. | Pháo hoa: "CHÀO MỪNG THẦY" *(người chơi chưa hiểu)* |
| Mỏ Thuốc Súng (v2) | Thợ mỏ già kể về đêm pháo hoa cuối cùng. | **Thợ mỏ:** Đêm ấy lão Pháo bắn hết kho. Rồi đĩa nứt. Từ đó lão không bắn nữa. |
| Núi Lửa Bắp (v3) | Bắp rang nổ thành mưa. Nhặt đủ 30 hạt trước khi tắt thì có món bí mật. | — |

## B. Lửa trại: 18 cuộc trò chuyện

Ngồi ở lửa trại (nấu xong) thì có thể nghe một đoạn, mở dần theo tiến độ. Mỗi đoạn 2–4 khung. Đây là chỗ đào sâu nhân vật mà không chặn nhịp đánh.

### Hồi 1: với Ông Gác Lửa (qua "lửa truyền tin", ông nói từ bếp làng)
1. **Gác Lửa:** Lửa trại nào cũng nối về bếp làng. Ta nghe được con. Con không cô đơn đâu.
2. **Gác Lửa:** Con nấu càng ngon, lửa càng mạnh. Lửa mạnh thì sương sợ.
3. **Gác Lửa:** Sáu Bếp Trưởng từng là học trò một người thầy giỏi. Thầy dạy chúng hết. Chúng phụ thầy.
4. **Gác Lửa:** Ta à? Ta chỉ là người giữ lửa. Không có tài nấu nướng gì đâu. *(cười nhạt)*
5. **Gác Lửa:** Đừng nghe lời Bếp Trưởng. Chúng nói gì cũng là vị đã nuốt chúng nói. Uống trà đi.
6. **Gác Lửa:** Mảnh đầu tiên về rồi. Ta cảm thấy lửa ấm hơn hẳn. ...Còn năm.

### Hồi 2: Gác Lửa lộ dần, xen giọng Bếp Trưởng vọng từ sương
7. **Gác Lửa:** Con có thấy lạ không, sao ta không bao giờ nếm món con nấu? ...Ta no rồi. Ăn ít quen rồi.
8. **[Giọng Lão Tương từ sương]:** Lửa trại không chỉ truyền tin đâu. Nó truyền cả đường đi của ngươi.
9. **Gác Lửa:** Con đi vùng nào, ta đều biết. Để ta lo cho con thôi.
10. **Gác Lửa:** Thầy của chúng... ông ấy có một gương mặt hiền lắm. Ta nhớ rõ từng nếp nhăn. *(chạm lên mặt mình)*
11. **[Giọng Bà Hoả từ sương]:** Hỏi lão giữ lửa xem: lão đã bao giờ thấy nóng chưa?
12. **Gác Lửa:** Mảnh thứ ba rồi. Mang về đi con. Bếp đang chờ.

### Hồi 3: ở trại rìa đĩa, với các Bếp Trưởng
13. **Mụ Giấm:** Ta ngâm người làng vì sợ sương nuốt họ. Sai cách, nhưng ta không ác.
14. **Lão Tương:** Ta ủ ký ức để Gác Lửa không đọc được. Giờ trả lại hết rồi.
15. **Bà Hoả:** Hồi nhỏ, thằng bảy từng xin ta một quả ớt. Ta cười nó vì nó không biết cay. ...Ta cũng có lỗi.
16. **Ông Mật:** Ngày phát kẹo, ta quên phần nó. Không phải một lần. Nhiều lần.
17. **Mụ Giấm:** Thầy ơi, thầy không nhớ, nhưng bọn con nhớ: thầy chưa bao giờ gọi nó bằng tên.
18. **Cả trại (trước trận cuối):** Lần này, nấu cho đủ phần. Cho tất cả.

Đoạn 15–17 làm Gác Lửa **đáng thương** trước trận cuối: người chơi hiểu ông là kẻ bị bỏ rơi. Vì vậy lựa chọn "Nấu cho nó" ở kết có sức nặng.

## C. Tám cảnh chuyển hồi ở làng (sau mỗi vùng chữa xong và mốc lớn)

| Sau | Cảnh làng | Lời |
|---|---|---|
| Vùng 1 (Chua) | Cỏ xanh lại, Bà Mơ mở cửa quán | **Bà Mơ:** Khách đầu tiên sau bao năm. Ngồi đi, ta nấu cho. |
| Vùng 2 | Lò rèn đỏ lửa, có tiếng búa | **Thợ rèn:** Nghe tiếng búa chưa? Làng sống lại rồi! |
| Vùng 3 | Ruộng Cô Lúa nảy mầm | **Cô Lúa:** Đất vẫn nhớ. Đất không bao giờ quên. |
| Vùng 4 | Tiệc Canh Đoàn Viên (Cảnh 2.4) | — |
| Tỉnh dậy ở trại | Trại lều, Mụ Giấm đắp thuốc | (Cảnh 3.1) |
| Vị Sét về | Trại có thêm lều xanh, sét chiếu sáng trại | **Thầy Sấm:** Ta theo thầy lần này. Nhưng chỉ lần này. |
| Trước trận cuối | Bếp Trưởng Pháo dựng giàn pháo bên trại | **Pháo:** Đủ thuốc cho một màn cuối. Đẹp lắm, thầy sẽ thấy. |
| Sau trận cuối | Theo 5 kết | (xem Năm kết) |

## D. Mười hai câu khi chết

Gác Lửa nói khi người chơi tỉnh lại cạnh bếp. Ở Hồi 1–2 nghe ân cần; chơi lại mới thấy rợn. Sau cú phản bội, Mụ Giấm nói thay.

**Hồi 1–2 (Gác Lửa):**
1. Lửa kéo con về. Lửa không bỏ ai.
2. Đứng dậy. Mảnh đĩa còn chờ.
3. Ta chưa cho con chết đâu. *(mầm)*
4. Đừng lo, nguyên liệu quý ta giữ cho con rồi.
5. Sương chưa nuốt được con. Tốt.
6. Lần sau đi cẩn thận. Ta cần con. *(mầm)*

**Hồi 3 (Mụ Giấm):**

7. Thuốc chua đây. Rát chút, nhưng sống.
8. Thầy ngã nhiều hơn hồi xưa đấy.
9. Đứng lên. Bọn con không bỏ thầy nữa.
10. Lão Pháo bảo: "Ngã đẹp đấy."
11. Bà Hoả để phần ớt cho thầy. Ăn đi cho ấm.
12. Còn sống là còn nấu được.

## E. Hai nhân vật phụ có chuỗi riêng (tuỳ chọn)

### Lữ Khách Muối
- Người bán dạo đi khắp vành đĩa, gặp ngẫu nhiên ở 4 khu. Lần thứ 4 thì kể ông là **người duy nhất đứng ngoài đĩa** và thấy đĩa nứt từ xa.
- Lần 1: **Muối:** Muối không bao giờ hỏng. Như sự thật vậy. Mua không?
- Lần 2: **Muối:** Ngươi không có mặt mà vẫn nấu được? Lạ. Ta từng biết một người như vậy.
- Lần 3: **Muối:** Đêm đó ta thấy lửa bùng từ giữa đĩa. Có hai bóng người. Một bóng bỏ chạy, mang theo thứ gì sáng lắm.
- Lần 4: **Muối:** Đừng uống thứ người giữ lửa rót. Lưỡi ngươi quý lắm. *(cảnh báo trước cú phản bội, nếu gặp đủ 4 lần trước vùng 4)*

### Con Mèo Mướp
- Con mèo ở làng, đi theo đầu bếp. Chỉ có cảnh, không có lời.
- Hồi 1–2: mèo luôn **gầm gừ khi Gác Lửa tới gần**, người chơi tinh ý sẽ thấy.
- Cảnh phản bội: mèo là con vật duy nhất không đông cứng, chạy theo đầu bếp ra rìa đĩa.
- Hồi 3: mèo ngủ cạnh Mụ Giấm ở trại.
- Kết thật: mèo leo lên đùi Gác Lửa ở Đại Tiệc. Lần đầu nó không gầm gừ.

## F. Ước lượng thời gian sau khi thêm Phần 2

| Nội dung | Số lượng | Thời gian thêm |
|---|---|---|
| Sự kiện khu | 18 × ~45 giây | ~14 phút |
| Trò chuyện lửa trại | 18 × ~30 giây | ~9 phút |
| Cảnh chuyển hồi | 8 × ~30 giây | ~4 phút |
| Nhân vật phụ | 4 + vài cảnh | ~5 phút |
| Đánh và đi khu (gameplay chính) | 12–15 chuyến | ~110–130 phút |
| **Tổng** | | **~140–165 phút** |

Phần lớn thời gian vẫn là **đánh, nấu và chọn đường**. Truyện chen vào ngắn và đều, không có đoạn dài chặn tay người chơi.
