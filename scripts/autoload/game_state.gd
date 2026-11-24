extends Node
## Trạng thái toàn cục: máu, túi nguyên liệu, thực đơn đã tìm, buff món ăn, phím điều khiển.

signal inventory_changed
signal hp_changed(hp: int, max_hp: int)
signal recipe_discovered(recipe: RecipeData)
signal buffs_changed
signal toast(text: String, color: Color)
signal player_hurt

const INGREDIENT_PATHS := [
	"res://data/ingredients/blast_cherry.tres",
	"res://data/ingredients/lightning_corn.tres",
]
const RECIPE_PATHS := [
	"res://data/recipes/cherry_tart.tres",
	"res://data/recipes/thunder_popcorn.tres",
	"res://data/recipes/storm_stew.tres",
]
## Thực đơn của những vùng đất chưa mở — để sổ thực đơn có cảm giác "cả thế giới".
const LOCKED_MENUS := [
	["Singing Cloud Soup", "Floating Isles"],
	["Forgefire Roast", "Forge Mountain"],
	["Everfrost Gelato", "White Tundra"],
	["Deep Sea Dragon Noodles", "Coral Abyss"],
]

var ingredients: Dictionary = {}   # id -> IngredientData
var recipes: Array[RecipeData] = []
var inventory: Dictionary = {}     # id -> số lượng
var discovered: Dictionary = {}    # recipe id -> true
var buffs: Dictionary = {}         # buff id -> giây còn lại
var max_hp := 8
var hp := 8
var wave := 0
## Đang chơi qua mạng (scene thử nghiệm đàn quái)
var net_mode := false

## --- Tiến trình vĩnh viễn (Làng Đầu Bếp), lưu vào máy
const SAVE_PATH := "user://lilchef_save.json"
const BASE_WEAPONS := ["cleaver", "pan", "shaker"]
## Cây Lò Rèn: mỗi cấp Lò Rèn = 1 điểm rèn. Dụng cụ con cần dụng cụ cha.
## requires: mỗi nhóm cần có ít nhất 1 dụng cụ trong nhóm · sibling: nhánh anh em (mở sau tốn x2)
## kế thừa 1 kỹ thuật nấu của cha. Vị trí ô trên cây nằm trong scenes/ui/forge_tree.tscn.
const WEAPON_TREE := {
	"spear": {"requires": [["cleaver"]], "sibling": "sushi", "branch": "Pierce", "cost": 1},
	"sushi": {"requires": [["cleaver"]], "sibling": "spear", "branch": "Precision", "cost": 1},
	"blowtorch": {"requires": [["pan"]], "sibling": "ladle", "branch": "Fire", "cost": 1},
	"ladle": {"requires": [["pan"]], "sibling": "blowtorch", "branch": "Stew", "cost": 1},
	"pepper_mill": {"requires": [["shaker"]], "sibling": "whisk", "branch": "Spice", "cost": 1},
	"whisk": {"requires": [["shaker"]], "sibling": "pepper_mill", "branch": "Vortex", "cost": 1},
	"rolling_pin": {"requires": [["spear", "sushi"], ["blowtorch", "ladle"]], "sibling": "",
		"branch": "Fusion", "cost": 2},
}
var meta := {"coins": 150, "buildings": {}, "loadout": ["cleaver", "pan"], "runs": 0, "best_rooms": 0,
		"forged": []}
## Đang trong một lượt thám hiểm (tầng nhiều phòng)
var run_active := false
var run_coins := 0


func _ready() -> void:
	_setup_input()
	load_meta()
	for p in INGREDIENT_PATHS:
		var d: IngredientData = load(p)
		ingredients[d.id] = d
	for p in RECIPE_PATHS:
		recipes.append(load(p))
	_maybe_capture()


## Kiểm thử: chạy với  -- --capture=D:/shot.png --capture-delay=5 [--demo]
## để tự chụp màn hình rồi thoát. --demo cho người chơi tự đi + chém.
func _maybe_capture() -> void:
	var path := ""
	var delay := 5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			path = a.trim_prefix("--capture=")
		elif a.begins_with("--capture-delay="):
			delay = a.trim_prefix("--capture-delay=").to_float()
		elif a == "--demo":
			_demo()
		elif a == "--demo-chain":
			_demo_chain()
		elif a == "--demo-hold":
			_demo_hold()
		elif a == "--demo-weapons":
			_demo_weapons()
		elif a == "--demo-alt":
			_demo_alt()
		elif a == "--quit-after":
			pass
		elif a == "--give":
			add_item(&"blast_cherry", 2)
			add_item(&"lightning_corn", 2)
		elif a == "--cook":
			get_tree().create_timer(2.0).timeout.connect(func():
				get_tree().call_group(&"cooking_ui", &"open", true))
	if path == "":
		return
	await get_tree().create_timer(delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


## Thử Chuỗi Nấu: chém đều tay, thỉnh thoảng bước một chút để xoay hướng.
func _demo_chain() -> void:
	await get_tree().create_timer(2.0).timeout
	var dirs := [&"move_right", &"move_down", &"move_left", &"move_up"]
	var n := 0
	while _in_dungeon():
		Input.action_press(&"attack")
		await get_tree().create_timer(0.08).timeout
		Input.action_release(&"attack")
		await get_tree().create_timer(0.3).timeout
		n += 1
		if n % 6 == 0:
			var d: StringName = dirs[(n / 6) % 4]
			Input.action_press(d)
			await get_tree().create_timer(0.25).timeout
			Input.action_release(d)


## Thử giữ nút chém: giữ "attack" suốt, thỉnh thoảng đổi hướng đi.
func _demo_hold() -> void:
	await get_tree().create_timer(1.5).timeout
	Input.action_press(&"attack")
	var dirs := [&"move_right", &"move_down", &"move_left", &"move_up"]
	var n := 0
	while _in_dungeon():
		var d: StringName = dirs[n % 4]
		Input.action_press(d)
		await get_tree().create_timer(0.7).timeout
		Input.action_release(d)
		await get_tree().create_timer(0.8).timeout
		n += 1


## Thử Bình Lắc + Chảo Gang: lắc mức 3, ném, đổi sang chảo, lao vào vũng rượu đập chảo, đổi lại.
func _demo_weapons() -> void:
	await get_tree().create_timer(1.5).timeout
	var dirs := [&"move_right", &"move_left", &"move_down", &"move_up"]
	var n := 0
	while _in_dungeon():
		var d: StringName = dirs[n % 4]
		Input.action_press(d)
		await get_tree().create_timer(0.12).timeout
		Input.action_release(d)
		Input.action_press(&"attack")            # lắc bình
		await get_tree().create_timer(0.9).timeout
		Input.action_release(&"attack")          # ném chai mức 3
		await get_tree().create_timer(0.7).timeout
		Input.action_press(&"swap_weapon")       # đổi sang Chảo Gang
		await get_tree().create_timer(0.05).timeout
		Input.action_release(&"swap_weapon")
		Input.action_press(d)                    # lao về phía vũng rượu
		await get_tree().create_timer(0.75).timeout
		Input.action_release(d)
		Input.action_press(&"attack")            # đập chảo
		await get_tree().create_timer(1.2).timeout
		Input.action_release(&"attack")
		Input.action_press(&"swap_weapon")       # đổi lại Bình Lắc
		await get_tree().create_timer(0.05).timeout
		Input.action_release(&"swap_weapon")
		await get_tree().create_timer(0.3).timeout
		n += 1


## Thử 4 dụng cụ mới: giữ chém, cứ 1.2 giây bấm nút phụ (Shift), đổi hướng; 5 vòng thì đổi tay (Q).
func _demo_alt() -> void:
	await get_tree().create_timer(1.5).timeout
	var dirs := [&"move_right", &"move_down", &"move_left", &"move_up"]
	var n := 0
	while _in_dungeon():
		Input.action_press(&"attack")
		var d: StringName = dirs[n % 4]
		Input.action_press(d)
		await get_tree().create_timer(0.3).timeout
		Input.action_release(d)
		await get_tree().create_timer(0.9).timeout
		Input.action_release(&"attack")
		await get_tree().create_timer(0.1).timeout
		Input.action_press(&"attack")             # Dao Phay: thả rồi bấm lại = Băm Nát
		await get_tree().create_timer(0.05).timeout
		Input.action_press(&"guard")
		await get_tree().create_timer(0.05).timeout
		Input.action_release(&"guard")
		n += 1
		if n % 5 == 0:
			Input.action_press(&"swap_weapon")
			await get_tree().create_timer(0.05).timeout
			Input.action_release(&"swap_weapon")


## Bot thử nghiệm chỉ chạy trong hầm; rời hầm (về làng) thì nhả hết phím và dừng.
func _in_dungeon() -> bool:
	var ok := get_tree().get_first_node_in_group(&"horde_game") != null or get_tree().get_first_node_in_group(&"arena") != null
	if not ok:
		for a in [&"attack", &"guard", &"swap_weapon", &"dodge", &"move_left", &"move_right", &"move_up", &"move_down"]:
			Input.action_release(a)
	return ok


func _demo() -> void:
	await get_tree().create_timer(2.0).timeout
	var seq := [[&"move_right", 0.6], [&"move_up", 0.5], [&"attack", 0.1], [&"attack", 0.1],
			[&"attack", 0.3], [&"move_left", 0.8], [&"dodge", 0.1], [&"attack", 0.1], [&"attack", 0.4]]
	while _in_dungeon():
		for s in seq:
			Input.action_press(s[0])
			await get_tree().create_timer(s[1]).timeout
			Input.action_release(s[0])
			await get_tree().create_timer(0.05).timeout


func _process(delta: float) -> void:
	if buffs.is_empty():
		return
	var ended := []
	for k in buffs:
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			ended.append(k)
	for k in ended:
		buffs.erase(k)
	buffs_changed.emit()


# ------------------------------------------------------------------ tiến trình vĩnh viễn
func load_meta() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in d:
			meta[k] = d[k]


func save_meta() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  "))


func building_level(id: String) -> int:
	return int(meta.buildings.get(id, 0))


func unlocked_weapons() -> Array[String]:
	var out: Array[String] = []
	out.assign(BASE_WEAPONS)
	for w in meta.forged:
		out.append(String(w))
	return out


func has_weapon(id: String) -> bool:
	return id in BASE_WEAPONS or id in meta.forged


## Điểm rèn còn lại = cấp Lò Rèn - điểm đã tiêu
func forge_points() -> int:
	var spent := 0
	for w in meta.forged:
		spent += int(meta.get("forge_paid", {}).get(w, 1))
	return building_level("forge") - spent


## Giá mở: nhánh anh em đã mở rồi thì x2
func forge_cost(id: String) -> int:
	var t: Dictionary = WEAPON_TREE[id]
	var c := int(t.cost)
	if t.sibling != "" and has_weapon(t.sibling):
		c *= 2
	return c


func forge_requirements_met(id: String) -> bool:
	for group in WEAPON_TREE[id].requires:
		if not (group as Array).any(func(w): return has_weapon(w)):
			return false
	return true


func can_forge(id: String) -> bool:
	return not has_weapon(id) and forge_requirements_met(id) and forge_points() >= forge_cost(id)


func forge(id: String) -> bool:
	if not can_forge(id):
		return false
	var paid: Dictionary = meta.get("forge_paid", {})
	paid[id] = forge_cost(id)
	meta.forge_paid = paid
	meta.forged.append(id)
	save_meta()
	return true


## Bắt đầu lượt thám hiểm: áp thưởng của các nhà đã xây.
func begin_run() -> void:
	run_active = true
	run_coins = 0
	max_hp = 8 + building_level("kitchen")
	hp = max_hp
	buffs.clear()


## Kết thúc lượt: cộng xu (Chợ Gia Vị thưởng thêm), lưu lại.
func end_run(rooms_cleared: int) -> int:
	var gain := int(run_coins * (1.0 + 0.2 * building_level("market")))
	meta.coins = int(meta.coins) + gain
	meta.runs = int(meta.runs) + 1
	meta.best_rooms = maxi(int(meta.best_rooms), rooms_cleared)
	run_active = false
	max_hp = 8
	hp = max_hp
	save_meta()
	return gain


# ------------------------------------------------------------------ túi đồ
func add_item(id: StringName, n := 1) -> void:
	inventory[id] = inventory.get(id, 0) + n
	inventory_changed.emit()


func remove_item(id: StringName, n := 1) -> bool:
	if inventory.get(id, 0) < n:
		return false
	inventory[id] -= n
	if inventory[id] <= 0:
		inventory.erase(id)
	inventory_changed.emit()
	return true


func count(id: StringName) -> int:
	return inventory.get(id, 0)


func can_cook(r: RecipeData) -> bool:
	for id in r.ingredients:
		if count(id) < int(r.ingredients[id]):
			return false
	return true


func discover(r: RecipeData) -> void:
	if discovered.has(r.id):
		return
	discovered[r.id] = true
	recipe_discovered.emit(r)


# ------------------------------------------------------------------ máu / buff
func damage_player(n: int) -> void:
	hp = max(hp - n, 0)
	hp_changed.emit(hp, max_hp)
	player_hurt.emit()


func heal(n: int) -> void:
	hp = min(hp + n, max_hp)
	hp_changed.emit(hp, max_hp)


func add_buff(id: StringName, duration: float) -> void:
	if id == &"":
		return
	buffs[id] = max(buffs.get(id, 0.0), duration)
	buffs_changed.emit()


func has_buff(id: StringName) -> bool:
	return buffs.has(id) or buffs.has(&"storm")


func reset_run() -> void:
	hp = max_hp
	buffs.clear()
	wave = 0
	hp_changed.emit(hp, max_hp)
	buffs_changed.emit()


func say(text: String, color := Color.WHITE) -> void:
	toast.emit(text, color)


# ------------------------------------------------------------------ hiệu ứng "nặng tay"
## Dừng hình một chút khi chém trúng — tạo cảm giác lực.
func hitstop(duration := 0.06, scale := 0.05) -> void:
	Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func shake(amount: float) -> void:
	get_tree().call_group(&"camera_rig", &"shake", amount)


# ------------------------------------------------------------------ phím
func _setup_input() -> void:
	_bind(&"move_left", [KEY_A, KEY_LEFT], [], [JOY_BUTTON_DPAD_LEFT])
	_bind(&"move_right", [KEY_D, KEY_RIGHT], [], [JOY_BUTTON_DPAD_RIGHT])
	_bind(&"move_up", [KEY_W, KEY_UP], [], [JOY_BUTTON_DPAD_UP])
	_bind(&"move_down", [KEY_S, KEY_DOWN], [], [JOY_BUTTON_DPAD_DOWN])
	_bind(&"attack", [KEY_J], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_X])
	_bind(&"dodge", [KEY_SPACE, KEY_K], [MOUSE_BUTTON_RIGHT], [JOY_BUTTON_A])
	_bind(&"interact", [KEY_E], [], [JOY_BUTTON_Y])
	_bind(&"recipe_book", [KEY_TAB], [], [JOY_BUTTON_BACK])
	_bind(&"swap_weapon", [KEY_Q], [], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind(&"guard", [KEY_SHIFT, KEY_L], [], [JOY_BUTTON_LEFT_SHOULDER])
	_bind(&"prep_strike", [KEY_SPACE, KEY_J], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_A])
	# cần analog
	for pair in [[&"move_left", JOY_AXIS_LEFT_X, -1.0], [&"move_right", JOY_AXIS_LEFT_X, 1.0],
			[&"move_up", JOY_AXIS_LEFT_Y, -1.0], [&"move_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var ev := InputEventJoypadMotion.new()
		ev.axis = pair[1]
		ev.axis_value = pair[2]
		InputMap.action_add_event(pair[0], ev)


func _bind(action: StringName, keys: Array, mouse: Array, joy: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for m in mouse:
		var e := InputEventMouseButton.new()
		e.button_index = m
		InputMap.action_add_event(action, e)
	for j in joy:
		var e := InputEventJoypadButton.new()
		e.button_index = j
		InputMap.action_add_event(action, e)
