# Cốt truyện Lilchef: Đĩa Thế Giới

Bản thiết kế (2026-12-04, **viết lại 2026-12-09: cú phản bội = mất vị giác**, bỏ việc gom 6 mảnh vì quá giống 6 viên Đá Vô Cực). Bản 04/12 đã duyệt; bản viết lại chờ duyệt. Chưa làm code. Đi kèm `docs/world_map_design.md` (bản đồ) và `docs/menu_build_design.md` (build).

Mục tiêu: **một lượt chơi hết truyện mất 2–3 tiếng**, sau đó có phần chơi tiếp để chơi lại. Chữ trong game vẫn ngắn: mỗi đoạn truyện 1–2 câu, kể qua món ăn, phiếu gọi món và vài câu của Bếp Trưởng.

---

## 1. Bối cảnh

- Thế giới là một **chiếc đĩa sứ khổng lồ**. Trên đĩa đặt **Bánh Xe Vị**, món giữ cho muôn loài còn biết ngon và biết đói.
- Người giữ đĩa là **Đầu Bếp Cả**. Dưới ông có 6 học trò, mỗi người theo một vị: Nổ, Cay, Ngọt, Chua, Umami, Sét. (Và một cậu học trò thứ bảy mà truyện cố tình không nhắc tới.)
- **Một đêm**, chiếc đĩa nứt làm 6 mảnh theo 6 vị. Từ vết nứt rỉ ra **sương Vô Vị**: món ăn nhạt dần, người mất cảm giác, nguyên liệu sống dậy thành quái và đi lang thang.
- 6 học trò chạy theo 6 mảnh, mỗi người canh mảnh của vùng mình và trở thành **Bếp Trưởng** của vùng đó. Ở một mình quá lâu với một vị, **thiếu vị đối của nó**, họ dần bị vị đó nuốt.
- Mảnh đĩa **không ai mang đi đâu cả**: nó nằm yên ở vùng, như chiếc đĩa vỡ chờ được hàn. Người chơi không gom món đồ nào; người chơi **chữa vùng** bằng món ăn.
- 6 vị đi theo **3 cặp đối nhau**: Ngọt · Chua, Cay · Umami, Nổ · Sét. Một vị đứng một mình thì nuốt người; có vị đối thì cân bằng.
- Sổ công thức của Đầu Bếp Cả rách tung, các trang bay khắp đĩa. Đây là **trang công thức thất lạc**: 19 món trong Sổ Menu.

## 2. Nhân vật chính

- **Người đầu bếp không mặt** tỉnh dậy cạnh bếp lửa của ngôi làng cuối cùng ở lòng đĩa và không nhớ gì.
- Không có mặt nghĩa là không còn "vị" của riêng mình. Đây là luật nghệ thuật của game (đầu bếp vô diện), giờ có lý do trong truyện.
- Đầu bếp mất trí nhớ nhưng **còn cái lưỡi**: nếm gì cũng đoán ra ngay. Mỗi món mới nếm, lưỡi nhớ lại thêm một chút (luật "món mới nếm = +1% sát thương"). Đây là thứ duy nhất người chơi tự hào về nhân vật, và cũng là thứ bị cướp.
- Mỗi nhân vật chơi được (tank, dps, healer, support) đều là "một người đầu bếp không mặt". Khi chơi chung, mỗi người là một phần của cùng một bếp, nên cốt truyện vẫn khớp.

## 3. Sự thật: ba lớp lật kèo

Người chơi được dẫn đi tin một câu chuyện, rồi bị lật ba lần.

**Lớp 1, điều người chơi tin lúc đầu:** 6 Bếp Trưởng hoá điên giữ vùng của mình, còn **Ông Gác Lửa** hiền hậu giúp mình chữa từng vùng.

**Trà Lửa (gieo từ phút đầu):** mỗi lần về làng, Gác Lửa rót cho đầu bếp một chén **Trà Lửa** nấu từ bếp làng: "Uống đi, cho ấm lưỡi." Uống vào hồi đầy máu và nếm món tinh hơn (+ buff chuyến sau). Người chơi quen tay uống mỗi lần về, như một nghi thức ấm áp.
- Sự thật: trà nấu bằng nước từ **nồi Vị Thứ Bảy** dưới bếp. Mỗi chén **gắn lưỡi đầu bếp vào nồi** thêm một sợi.
- Dấu vết cho người tinh ý: uống xong, nhãn một vị trên HUD chớp xám nửa giây. Trà có vị "hơi nhạt" dù bếp làng là nơi duy nhất còn lửa.

**Lớp 2, cú phản bội (cuối Hồi 2): chén Canh Đoàn Viên.**
- Chữa xong vùng thứ 4, cả làng mở tiệc. Gác Lửa tự tay bưng ra một chén canh đặc biệt: "Chén này ta nấu cả đời. Con xứng đáng uống đầu tiên."
- Đầu bếp uống trước mặt cả làng. Không có vị gì. Rồi tất cả các vị trên HUD tắt xám, từng cái một.
- Gác Lửa múc một muỗng từ nồi, nếm, và lần đầu trong đời ông **khóc vì ngon**: "Cảm ơn con. Giờ ta mới biết món ăn có vị."
- Ông cần một cái lưỡi hoàn hảo, và không lưỡi nào hoàn hảo bằng lưỡi của Đầu Bếp Cả. Ông để người chơi đi khắp đĩa nếm từng vị cho lưỡi **chín lại**, rồi mới hái. Cả Hồi 1–2 là ông đang nuôi lưỡi mình.
- Nồi sôi bằng vị giác bị cướp, sương Vô Vị tràn khắp làng, dân làng đứng bất động. **Bé Tiêu** đứng sau lưng ông: "Con xin lỗi... ông hứa dạy con." Chính nó là đứa pha trà mỗi lần.
- Gác Lửa quay lại. Lần đầu thấy rõ mặt ông: **gương mặt trong các ký ức**, mặt của Đầu Bếp Cả. "Thầy vẫn chưa nhận ra à? Mặt này của thầy. Giờ cả cái lưỡi cũng vậy." Người chơi hiểu ra: **mình chính là Đầu Bếp Cả.**
- Đầu bếp bị đánh văng ra rìa đĩa. **Mất vị giác, mất làng.**

**Lớp 3, sự thật cuối (Hồi 3):**
- Gác Lửa là **học trò thứ bảy**, người duy nhất **sinh ra không nếm được vị nào**. Bị gọi là "đứa Vô Vị", ông ghen với 6 người kia.
- Đêm đó chính ông xúi thầy nấu vị thứ 7, rồi cố tình **đổ thêm củi** cho lửa bùng làm đĩa nứt. Khi thầy ngã, ông **lấy gương mặt của thầy**. Nhưng mặt không cho ông vị giác, nên ông chờ.
- Thầy Sấm từng nói "Chính thầy đặt nồi". Đó là nửa sự thật: đầu bếp đặt nồi, còn Gác Lửa thổi lửa.
- Ông không muốn thống trị đĩa. Ông chỉ muốn **một lần được nếm**. Kẻ ác buồn hơn, thật hơn.

## 3b. Chuỗi lật bàn (cứ ~20 phút một cú)

Không để người chơi yên tâm quá lâu. Mỗi cú lật làm người chơi nhìn lại điều vừa tin.

| # | Lúc | Cú lật | Người chơi vừa tin gì | Giờ phải tin gì |
|---|---|---|---|---|
| 1 | ~30' | Mụ Giấm thua: "Ta không điên. Ta ngâm làng để giấu họ khỏi sương." | Bếp Trưởng là kẻ xấu | Họ đang che chở ai đó |
| 2 | ~60' | Bà Mơ: "Đêm đó có hai người bên nồi, một người không có mặt." | Mình là nạn nhân mất trí | Mình có mặt ở đêm nứt đĩa |
| 3 | ~85' | Tìm thấy công thức Trà Lửa trong trang sổ thất lạc. **Nét chữ là của chính mình.** | Trà Lửa là quà của Gác Lửa | Chính mình từng nghĩ ra thứ trà này |
| 4 | ~105' | **Chén Canh Đoàn Viên**: mất vị giác, mình là Đầu Bếp Cả, Bé Tiêu pha trà | Gác Lửa là người tốt | Ông nuôi lưỡi mình để hái |
| 5 | ~125' | Thầy Sấm: "Thầy đặt nồi để nấu vị thứ 7, dù biết đĩa không chịu nổi." | Mình vô tội | Tham vọng của mình làm đĩa nứt |
| 6 | ~135' | Bếp Trưởng Pháo nổ thành pháo hoa phá nắp nồi | Ai cũng sẽ được cứu | Có người không về |
| 7 | trận cuối | Gác Lửa tháo mặt thầy: bên dưới cũng không có mặt. **Ông không sinh ra vô vị.** Năm xưa thầy lấy vị giác của đứa học trò nhỏ nhất làm lửa cho Bánh Xe Vị, và Trà Lửa chính là công thức thầy dùng. | Gác Lửa là kẻ cướp | **Mình là kẻ cướp đầu tiên.** Ông chỉ lấy lại thứ của mình, theo đúng cách mình đã dạy |

Cú 7 chỉ hiện rõ nếu đã mở Ký ức 7 trọn vẹn (đủ 6 ký ức + chuỗi phiếu Gác Lửa). Không đủ thì Gác Lửa chỉ nói nửa câu, người chơi vẫn đánh như đánh kẻ ác.

## 3c. Năm kết thúc

Kết phụ thuộc vào **lựa chọn trong truyện**, không chỉ đòn cuối.

**Lựa chọn uống hay không uống Trà Lửa:** mỗi lần về làng có thể **từ chối chén trà** (mất buff chuyến sau, Gác Lửa buồn: "Con chê trà ta à?"). Từ chối từ 5 lần trở lên thì lưỡi chưa gắn hẳn vào nồi.

| Kết | Điều kiện | Chuyện gì xảy ra |
|---|---|---|
| **1. Lưỡi Của Ta** | Mặc định, chọn "lấy lại" ở đòn cuối | Đầu bếp lấy lại vị giác và gương mặt. Gác Lửa trở về vô vị rồi tan thành sương. Đĩa liền, nhưng Bé Tiêu đi theo ông và không bao giờ về. Thắng mà trống rỗng. |
| **2. Chia Đôi** (kết thật) | Đủ chuỗi phiếu Bé Tiêu + Gác Lửa, chọn "chia" | Mỗi người nếm nửa vị. Gác Lửa trả lại mặt, đầu bếp không nhận: "Vị của ta là vị của mọi người." Ai cũng về làng; sau truyện nhân vật nấu kém đi một chút mãi mãi. |
| **3. Trả Lại** | Đã thấy cú lật 7, chọn "trả" | Đầu bếp trả hết vị giác cho Gác Lửa, vì nó vốn là của ông. Đầu bếp không bao giờ nếm được nữa, ở lại làng giữ bếp và rót trà cho người khác: thành Gác Lửa mới. Vòng lặp đảo chiều. Buồn nhất. |
| **4. Vô Vị** | Thua trận cuối, hoặc ở cảnh cuối chọn "uống nồi" | Gác Lửa nếm trọn mọi vị, cả đĩa thành màu xám. Đầu bếp ngồi xuống bên nồi làm **học trò thứ tám**. Kết xấu, mở lại từ trước trận cuối. |
| **5. Chén Không Uống** | Từ chối Trà Lửa ≥ 5 lần | Ở tiệc, đầu bếp **đặt chén canh xuống**. Gác Lửa không lấy được lưỡi, quay sang lấy lưỡi của **Bé Tiêu**. Hồi 3 đổi hẳn: mình còn vị giác, nhưng đi cứu một đứa trẻ mất vị. Kết: đầu bếp dạy Bé Tiêu nấu bằng ký ức, nó thành đầu bếp giỏi nhất đĩa dù không nếm được, đúng điều Gác Lửa ngày xưa không có ai làm cho. |

Kết 3 và 5 không ai đoán được ở lượt đầu, nên chơi lại là để tìm chúng. Sổ Menu có tab **Kết** hiện ô "???" cho kết chưa mở.

## 4. Cấu trúc 3 hồi (khoảng 150 phút)

Mỗi **chuyến đi** mất 10–15 phút (3–5 khu, mỗi khu 2–4 phút, có nấu ở lửa trại). Hết truyện cần khoảng **12–15 chuyến**, tính cả những lần chết.

| Phần | Thời gian | Nơi chơi | Mục tiêu truyện | Bếp Trưởng |
|---|---|---|---|---|
| Mở đầu | 0–10' | Làng + Suối Chanh (vòng 1) | Tỉnh dậy, thắp lại bếp làng, chuyến đầu có hướng dẫn | — |
| Hồi 1 | 10–50' | Vòng 1, cả 6 vùng | Gặp dân làng, học Đường Ghép, mở vòng 2 | Mụ Giấm (Chua) |
| Hồi 2 | 50–115' | Vòng 2 và một phần vòng 3 | Làng lớn dần, nghi ngờ, **cú phản bội**: chén Canh Đoàn Viên, mất vị giác và mất làng | Lão Tương (Umami), Bà Hoả (Cay), Ông Mật (Ngọt) |
| Hồi 3 | 115–150' | Trại ở rìa đĩa, vòng 3, cầu Tương Phản | Chơi khi không còn vị giác, lấy lại từng cặp vị, sự thật, hy sinh, 2 kết | Thầy Sấm (Sét), Bếp Trưởng Pháo (Nổ), trận cuối: Ông Gác Lửa |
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
- Gom đủ 3 danh tiếng thì Ông Gác Lửa kể: "Phía nam, Mụ Giấm bị vị chua nuốt rồi."
- **Trùm hồi 1: Mụ Giấm (Chua)** ở vành nam. Thắng bằng vị đối (Ngọt): vùng Chua lành lại.
  - Làng có lại màu xanh lá.
  - Ký ức 1: "Ta dạy con bé ngâm chua để giữ món qua mùa đông."

### Hồi 2: Ba người học trò (50–115 phút)
- Mở vòng 2. Lửa trại cho phép xuất phát từ xa.
- Ba Bếp Trưởng, người chơi chọn thứ tự. Mỗi trận thắng mở thêm một nhà trong làng.
- **Gieo nghi ngờ (người chơi tinh ý sẽ thấy):**
  - Lão Tương thua và thì thầm: "Đừng uống gì ở bếp làng."
  - Bà Mơ: "Đêm đó ta thấy hai người bên nồi, một người không có mặt."
  - Phiếu của Gác Lửa luôn dẫn tới vùng có vị người chơi **chưa từng nếm**.
  - Từ vùng thứ 3, Trà Lửa nhạt hẳn; HUD chớp xám lâu hơn.
- **CÚ PHẢN BỘI (khoảng 105 phút):** tiệc mừng vùng thứ 4, chén **Canh Đoàn Viên** (xem mục 3, lớp 2). Mất vị giác, mất làng.
- Từ đây làng không còn là nơi an toàn. Màn hình chính chuyển sang **trại tạm ở rìa đĩa**.

### Hồi 3: Nấu bằng ký ức (115–150 phút)
- Tỉnh dậy ở vành đĩa. Người cứu mình là **Mụ Giấm**, Bếp Trưởng đầu tiên mình đánh. Bà nếm thử món của mình rồi im lặng một lúc: "Con... không nếm được nữa phải không."
- **Chơi khi mất vị giác** (xem mục 8b): tên vị, màu vị, gợi ý món kết hợp hiện "???", món nấu ra màu xám, Nếm không còn báo mạnh yếu. Chỉ còn Sổ Thực Đơn (công thức đã nấu ở Hồi 1–2), màu khói và tia lửa trên chảo, và **Mụ Giấm nếm hộ** bằng một câu ngắn.
- Các Bếp Trưởng đã chữa về trại và **thành đồng đội**. Mỗi người không trả lại vị, mà **dạy nấu lại một cặp vị bằng ký ức**:
  - Ông Mật + Mụ Giấm: **Ngọt · Chua** quay lại trước (vị ngọt về đầu tiên).
  - Bà Hoả + Lão Tương: **Cay · Umami**.
  - Mỗi cặp quay lại thì màu, tên vị và gợi ý trên HUD sáng lại theo cặp.
- Cầu Tương Phản mở. Cặp cuối **Nổ · Sét** nằm ở hai Bếp Trưởng chưa chữa:
  - **Thầy Sấm** không tin ai, phải đánh khi chưa có lại vị Sét. Trước trận: "Thầy đặt nồi. Đừng giả vờ vô tội." Thua xong ông kể nửa còn lại: Gác Lửa thổi lửa.
  - **Bếp Trưởng Pháo** không đánh. Ông đi theo vào trận cuối và **hy sinh**: cả người nổ thành pháo hoa phá nắp nồi, trả lại vị Nổ.
- **Trận cuối ở làng cũ, quanh nồi Vị Thứ Bảy:** Gác Lửa đeo mặt thầy, mang lưỡi thầy, nếm ra mọi món người chơi định nấu và nấu trước để chặn.
  - Giữa trận, **Bé Tiêu quay đầu**, hất đổ ấm Trà Lửa vào bếp, dập lửa nồi. Gác Lửa mất khiên.
  - Đòn quyết định là **Món Ký Ức**: món chỉ nấu được khi không còn vị giác, nấu từ ký ức bữa ăn với 6 học trò. Gác Lửa có cái lưỡi hoàn hảo nhưng chưa từng có một bữa ăn với ai, nên không nếm ra, không chặn được.
- **Kết thúc:** 5 kết, xem mục 3c.

### Sau truyện: Đĩa Vàng
- Chơi lại bản đồ với quái mạnh hơn, mỗi vùng có điều kiện riêng.
- Món bí mật (ô "???" trong Sổ Menu) chỉ có ở Đĩa Vàng.
- Các Bếp Trưởng ở làng làm NPC: bán đồ, dạy món.

## 5. Sáu Bếp Trưởng

Mỗi người: vì sao canh mảnh, bị vị nuốt thế nào (vì thiếu vị đối), thắng bằng vị nào, nói gì trước trận. Khiên trùm của mỗi người phá bằng vị đối. Hình boss vẽ 96px (theo luật nghệ thuật).

| Bếp Trưởng | Vùng | Vì sao canh mảnh | Bị vị nuốt | Kiểu đánh | Câu trước trận |
|---|---|---|---|---|---|
| Mụ Giấm | Chua | Canh vùng khỏi Gác Lửa; sợ mất mát | Ngâm cả người làng vào hũ để "giữ mãi" | Hũ giấm làm chậm, sàn chua ăn mòn giáp | "Để ta giữ con. Mãi mãi." |
| Lão Tương | Umami | Canh vùng; biết Gác Lửa nhưng không dám nói | Ủ ký ức người khác trong hầm tối | Vũng lên men lớn dần, triệu nấm con | "Chưa đủ lâu. Chưa bao giờ đủ lâu." |
| Bà Hoả | Cay | Muốn mọi người còn biết cảm giác | Đốt tất cả để ai cũng phải đau | Vùng nóng, càng lâu càng cay, ớt nổ | "Ít ra cái nóng còn thật." |
| Ông Mật | Ngọt | Muốn an ủi người mất vị | Cho cả vùng ngủ trong đường mật | Mật dính chân, ru ngủ, sinh ong đường | "Ngủ đi. Ở đây không ai buồn." |
| Thầy Sấm | Sét | Biết sự thật, giận thầy | Nhanh và nóng nảy, không chờ ai | Sét nối chuỗi, dịch chuyển, đòn nhanh | "Thầy quên rồi sao? Chính thầy đặt nồi." |
| Bếp Trưởng Pháo | Nổ | Biết sự thật, vẫn thương thầy | Muốn nổ một màn pháo hoa cuối để quên | Bom hẹn giờ, mưa pháo (vùng Rừng Pháo Hoa đã có) | "Một lần cuối, cho đẹp, rồi ta trả thầy." |

Đánh xong, Bếp Trưởng **không chết** mà tỉnh lại, vùng của họ lành lại (mảnh đĩa vẫn nằm yên ở đó). Sau cú phản bội, họ về trại ở rìa đĩa, thành đồng đội và dạy nấu lại vị bằng ký ức. Riêng Bếp Trưởng Pháo hy sinh ở trận cuối.

Điều Bếp Trưởng nói trước trận ở Hồi 1–2 nghe như lời kẻ xấu, nhưng chơi lại sẽ thấy đó là lời cảnh báo.

## 6. Dân làng và chuỗi phiếu (15 phiếu)

Mỗi người 3 phiếu. Giao xong một phiếu thì được một đoạn truyện 1–2 câu, một phần thưởng vĩnh viễn và danh tiếng.

| Dân làng | Vai | Phiếu 1 | Phiếu 2 | Phiếu 3 (lộ truyện) | Thưởng chính |
|---|---|---|---|---|---|
| Ông Gác Lửa | Giữ bếp làng, rót Trà Lửa; **kẻ phản bội** | Củi khô (Nổ v1) | Than đỏ (Cay v2) | "Món ta chưa từng nếm được": hé lộ ông không có vị (cần cho kết thật) | Mở lửa trại xuất phát xa |
| Bà Mơ | Quán trọ, chứng kiến đêm đó | Chanh rừng (Chua v1) | Nấm + rong (Umami v1–2) | "Người cầm nồi không có mặt" | +1 ô menu mang theo |
| Thợ rèn Đồng | Rèn dao cho 6 học trò | Ngô sét (Sét v1) | Bột nổ (Nổ v2) | Dao của Đầu Bếp Cả vẫn treo trong lò | Cây rèn (đã có) mở tầng mới |
| Cô Lúa | Trồng trọt, biết các vùng | Mật hoa (Ngọt v1) | Hạt giống từ 3 vùng | Ruộng làng mọc lại khi sương lùi | Vườn làng (đã có) cho nguyên liệu quý |
| Bé Tiêu | Đứa trẻ muốn học nấu, pha Trà Lửa; **tai mắt của Gác Lửa** | Ớt (Cay v1) | Món tự nấu bất kỳ | "Con muốn nấu được vị của riêng con" (cần cho kết thật: nó quay đầu ở trận cuối) | Mở Món Đôi (co-op) / món bí mật |

Bé Tiêu là **gương soi** của Gác Lửa: một đứa trẻ thèm "vị của riêng mình" đến mức phản bội. Nếu người chơi đối tốt với nó (giao đủ chuỗi phiếu), nó quay đầu. Gác Lửa ngày xưa đã không có ai làm điều đó cho mình.

## 7. Bảy ký ức (kể bằng món ăn)

Mỗi vùng chữa xong mở một **món đặc trưng**. Nấu món đó lần đầu thì hiện một cảnh ký ức: 1 hình (vẽ PixelLab) và 1–2 câu.

1. **Chua:** dạy Mụ Giấm ngâm chua để giữ món qua đông.
2. **Umami:** cùng Lão Tương chờ nồi tương một năm.
3. **Cay:** Bà Hoả khóc vì ớt, cả hai cười.
4. **Ngọt:** Ông Mật nấu kẹo cho làng ngày mất mùa.
5. **Sét:** Thầy Sấm hỏi "Sao thầy không hài lòng với 6 vị?"
6. **Nổ:** Bếp Trưởng Pháo bắn pháo hoa mừng Bánh Xe hoàn thành.
7. **Cuối, sau trận cuối:** đặt nồi giữa đĩa. Lần này ký ức hiện rõ một bóng người đứng sau ném củi vào lửa, và đó là cậu học trò thứ bảy.

Ký ức 1–6 cố tình **không có Gác Lửa trong khung hình** (cắt mép, bị che). Chơi lại sẽ thấy bóng ông ở rìa mọi ký ức.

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
| Chết vẫn mang nguyên liệu quý về | Ông Gác Lửa kéo đầu bếp về, vì ông cần cái lưỡi còn sống |
| Trà Lửa mỗi lần về làng (hồi máu + buff) | Mỗi chén gắn lưỡi vào nồi Vị Thứ Bảy thêm một sợi |
| Hồi 3 HUD vị hiện "???" | Mất vị giác; lấy lại theo từng cặp vị đối |
| Khiên trùm phá bằng vị đối | Bếp Trưởng bị một vị nuốt vì thiếu vị đối của nó |
| Làng lớn dần | Mỗi vùng chữa xong trả lại một màu và một ngôi nhà |

## 8b. Chơi khi mất vị giác (Hồi 3)

Đi theo 7 trạng thái của một đầu bếp mất vị giác: hoảng, mất bản thân, giấu, dựa vào người khác, dùng giác quan khác, ăn mất niềm vui, tìm ra cách nấu mới.

| Trạng thái | Trong game |
|---|---|
| Hoảng | Ngay sau chén canh: nếm món của chính mình, đứng im, HUD vị tắt xám từng cái. Không thoại. |
| Mất bản thân | Lời ở lửa trại đổi: "Món này... ngon không?" |
| Giấu | Dân làng sót lại khen món, không biết khen thật hay khen cho vui. |
| Dựa vào người khác | Mụ Giấm nếm hộ: "Chua quá." "Thiếu cay." Kẻ thù cũ thành cái lưỡi của mình. |
| Giác quan khác | Chảo vẫn có màu khói, tia lửa, độ cháy; người chơi học đọc chảo bằng mắt. Công thức trong Sổ Thực Đơn vẫn đúng. |
| Mất niềm vui | Món ăn hồi máu ít hơn ở Hồi 3: ăn chỉ để sống. |
| Cách nấu mới | Món Ký Ức: chỉ nấu được khi mất vị giác, là đòn quyết định trận cuối. |

**Hình ảnh vị:** không dùng viên đá / kim cương màu phát sáng cho 6 vị (tránh giống Đá Vô Cực). Mỗi vị là một biểu tượng nguyên liệu (ớt, mật, chanh, nấm, pháo, ngô sét) trắng / vàng trên nền bạc theo HUD.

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
