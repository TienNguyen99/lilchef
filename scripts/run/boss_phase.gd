class_name BossPhase
extends Resource
## Một phase của boss, dùng chung cho mọi boss. Phase bắt đầu khi máu boss <= `at`.
## Gắn vào BossArena.phases (Inspector), theo thứ tự máu giảm dần.

## Phase bắt đầu khi máu còn <= tỉ lệ này (phase đầu = 1.0)
@export_range(0.0, 1.0) var at := 1.0
## Chữ lớn khi vào phase (để trống ở phase đầu)
@export var banner := ""
## Câu thoại của boss khi vào phase
@export var line := ""
@export var color := Color(1.0, 0.45, 0.3)
## Bộ chiêu được dùng trong phase (tên chiêu, lặp tên = hay ra hơn)
@export var skills: Array[String] = ["slam", "barrage", "dash", "fan"]
## Nhân hồi chiêu (nhỏ hơn = ra chiêu dồn dập hơn)
@export var cd_mult := 1.0
## Gọi lính: mỗi bao nhiêu giây, bao nhiêu con
@export var minion_every := 9.0
@export var minion_count := 12
## Số bom thêm quanh mỗi người chơi trong chiêu Mưa Bom
@export var barrage_extra := 2
## Bất tử bao lâu khi vào phase
@export var invuln := 1.6
## Sân boss đổi màu nổi giận khi vào phase này
@export var enrage := false
@export_group("Shield")
## Khiên bật khi vào phase (tỉ lệ máu tối đa của boss; 0 = không có). Còn khiên thì boss không mất máu.
@export_range(0.0, 1.0) var shield := 0.0
## Cách phá khiên: frost = đòn Chill x3, Vỡ Băng x6 · fire = đòn gây cháy x3 · cuts = ném giáo trúng
## Prime Cut x8 · any = mọi đòn x1. Đòn sai cách chỉ ăn 15%.
@export_enum("frost", "fire", "cuts", "any") var shield_break := "frost"
@export var shield_name := "Shield"
## Màu bong bóng (gợi ý cách phá: cam nóng = cần băng, tím mực = cần lửa, vàng = nhắm điểm yếu)
@export var shield_color := Color(1.0, 0.55, 0.2)
