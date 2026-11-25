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
