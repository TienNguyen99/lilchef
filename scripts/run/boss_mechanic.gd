class_name BossMechanic
extends Node3D
## Cơ chế riêng của boss (khung chung).
## Cách gắn: kéo scene cơ chế (vd. scenes/run/mechanics/fuse_pits.tscn) làm con của sân boss
## (scenes/run/boss_arena.tscn). Có node này = boss có cơ chế đó; xoá node đi = boss đánh như cũ.
## Có thể gắn nhiều cơ chế cùng lúc.
##
## FloorRun gọi các hàm dưới trên máy chủ phòng. Cơ chế mới: tạo script "extends BossMechanic"
## rồi viết lại các hàm cần dùng.

## Đoạn chạy khu thám hiểm (để gọi cảnh báo đất, nổ, gây sát thương người chơi...)
var run: FloorRun
## Số thứ tự boss trong bầy quái (horde)
var boss := -1
var boss_max := 1.0


## Boss vừa xuất hiện.
func begin(r: FloorRun, idx: int, max_hp: float) -> void:
	run = r
	boss = idx
	boss_max = max_hp
	_begin()


func _begin() -> void:
	pass


## Mỗi khung hình khi đang đánh boss.
func host_tick(_delta: float) -> void:
	pass


## true = boss tạm ngưng tung chiêu thường (đang choáng, đang gồng chiêu riêng...).
func blocks_skills() -> bool:
	return false


## true = cơ chế đang chạy pha riêng; các cơ chế khác chờ (không tung pha chồng lên nhau).
func busy() -> bool:
	return false


## Có cơ chế khác (cùng sân boss) đang bận không.
func others_busy() -> bool:
	if get_parent() == null:
		return false
	for c in get_parent().get_children():
		if c != self and c is BossMechanic and c.busy():
			return true
	return false


## Người chơi vừa chém trúng quanh `origin` (bán kính `radius`).
func on_player_hit(_origin: Vector2, _radius: float) -> void:
	pass


## Người chơi `peer` bấm F (tay không) đứng ở `at`: trả true nếu cơ chế đưa cho họ một quả bom để cầm.
func lift(_peer: int, _at: Vector2) -> bool:
	return false


## Người chơi `peer` bấm F để ném thứ đang cầm của cơ chế này (vd. ngòi Chuyền Ngòi) tới `to`.
## Trả true nếu cơ chế tự xử lý cú ném.
func throw_held(_peer: int, _from: Vector2, _to: Vector2) -> bool:
	return false


## Boss gục hoặc rời sân.
func end() -> void:
	pass


## FloorRun trên mọi máy (máy khách không được gọi begin).
func _floor() -> FloorRun:
	if run == null and get_parent() and get_parent().get_parent():
		run = get_parent().get_parent().get(&"floor_run")
	return run


## Vị trí boss trên mặt đất (mọi máy).
func boss_pos() -> Vector3:
	var r := _floor()
	if r == null or boss < 0:
		return global_position
	var p: Vector2 = r.horde.pos[boss]
	return Vector3(p.x, 0, p.y)
