extends Node
## Lệnh test nhanh cho Panku Console (phím `). Gõ: c.heal()  c.god()  c.give_all()  c.boss() ...
## Chỉ có khi chơi trong editor / bản debug; bản phát hành Panku tự tắt.

var _god := false


func _ready() -> void:
	var panku := get_node_or_null("/root/Panku")
	if panku:
		panku.gd_exprenv.register_env("c", self)


func _process(_d: float) -> void:
	if not _god:
		return
	GameState.hp = GameState.max_hp
	var p := _player()
	if p:
		p._invuln = 1.0


## Hồi đầy máu
func heal() -> String:
	GameState.heal(GameState.max_hp)
	return "HP %d/%d" % [GameState.hp, GameState.max_hp]


## Bật/tắt bất tử
func god() -> String:
	_god = not _god
	return "god " + ("ON" if _god else "OFF")


## Cho n nguyên liệu theo id, vd c.give("tomato", 5)
func give(id: String, n := 10) -> String:
	if not GameState.ingredients.has(StringName(id)) and not GameState.ingredients.has(id):
		return "không có id: %s  (xem c.ids())" % id
	GameState.add_item(StringName(id), n)
	return "+%d %s" % [n, id]


## Cho mỗi loại nguyên liệu n cái
func give_all(n := 10) -> String:
	for id in GameState.ingredients:
		GameState.add_item(StringName(id), n)
	return "+%d mỗi loại (%d loại)" % [n, GameState.ingredients.size()]


## Danh sách id nguyên liệu
func ids() -> String:
	return ", ".join(GameState.ingredients.keys().map(func(k): return str(k)))


## Thêm xu (làng)
func coins(n := 1000) -> String:
	GameState.meta.coins = int(GameState.meta.coins) + n
	GameState.save_meta()
	return "xu: %d" % GameState.meta.coins


## Mở khoá mọi công thức
func recipes() -> String:
	for r in GameState.recipes:
		GameState.discover(r)
	return "%d công thức" % GameState.recipes.size()


## Giết mọi quái đang có
func kill() -> String:
	var n := 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(e) and not e.dead:
			e.take_hit(99999, Vector3.ZERO, _player())
			n += 1
	return "giết %d quái" % n


## Nhảy thẳng tới phòng boss (đang trong chuyến săn)
func boss() -> String:
	var fr := _find_run(get_tree().current_scene)
	if fr == null:
		return "chưa vào chuyến săn"
	for i in fr.rooms.size():
		if fr.rooms[i].type == "boss":
			fr._enter_room(fr._map_data(), i, -1)
			return "tới phòng boss"
	return "không thấy phòng boss"


## Chậm/nhanh cả game, vd c.speed(0.3); c.speed() để về 1
func speed(s := 1.0) -> String:
	Engine.time_scale = s
	return "time_scale %.2f" % s


func _player() -> Node:
	return get_tree().get_first_node_in_group(&"player")


func _find_run(n: Node) -> FloorRun:
	if n == null:
		return null
	if n is FloorRun:
		return n
	for ch in n.get_children():
		var r := _find_run(ch)
		if r:
			return r
	return null
