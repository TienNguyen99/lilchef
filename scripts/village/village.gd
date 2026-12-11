extends Node3D
## Làng Đầu Bếp: nơi về sau mỗi lượt thám hiểm. Dùng xu kiếm được để xây và nâng cấp nhà,
## mỗi nhà cho một thưởng vĩnh viễn. Cổng Thám Hiểm ở phía bắc đưa vào tầng nhiều phòng.
##
## Toàn bộ cảnh nằm trong scenes/village.tscn (kéo thả trong editor). Script này chỉ lo luật chơi:
## đứng gần thứ gì (nhà / cổng / giá dụng cụ) thì hiện lời nhắc, bấm [E] thì xây, đi săn, đổi dụng cụ.
## Thêm nhà mới: kéo scenes/village/building.tscn vào node Buildings rồi điền thông số ở Inspector.

@onready var player: Player = $Player
@onready var _rig: Node3D = $CameraRig
@onready var _gate: Node3D = $Gate
var _world: WorldMap
@onready var _rack: Node3D = $ToolRack
@onready var _pot: VillagePot = $VillagePot
## Bảng Nồi Làng
const DEFAULT_MENU := ["acid_lime", "dragon_chili", "blast_cherry", "abyss_salt", "hail_candy"]
var _pot_ui: CanvasLayer
@onready var _coins: Label = %Coins
@onready var _info: Label = %Info
@onready var _prompt: Label = %Prompt
@onready var _forge_tree: ForgeTree = %ForgeTree
## Vườn & Hộp Cơm (phím G ở Bếp)
var _garden: CanvasLayer

## Thứ người chơi đang đứng gần (null = không có gì)
var _near: Node = null


func _ready() -> void:
	if IsoRoom.enabled():
		IsoRoom.apply_camera(self)
	GameState.net_mode = false
	GameState.run_active = false
	# HUD v4: đĩa level + 2 vành chiếm góc trái trên đến ~y150 → xu và dòng Runs nằm dưới, cùng lề 28
	var cc := get_node_or_null(^"VillageUI/CoinCounter") as Control
	if cc:
		cc.position = Vector2(28, 172)
	_info.position = Vector2(28, 226)
	var ws: Array[String] = []
	ws.assign(GameState.meta.loadout)
	player.weapons = ws
	player.weapon_idx = 0
	player.peaceful = true
	player._update_weapon_label()
	_rig.call(&"set_target", player)
	# mọi vùng tương tác trong làng (nhà, cổng, giá) báo về đây
	for zone in find_children("*", "InteractZone", true, false):
		zone.player_entered.connect(_on_near)
		zone.player_exited.connect(_on_leave)
	_forge_tree.closed.connect(func(): get_tree().paused = false; _refresh_prompt())
	_forge_tree.forged.connect(func(_id): _refresh_ui())
	_garden = CanvasLayer.new()
	_garden.set_script(load("res://scripts/ui/garden_ui.gd"))
	add_child(_garden)
	_garden.closed.connect(_refresh_prompt)
	_pot_ui = CanvasLayer.new()
	_pot_ui.set_script(load("res://scripts/ui/village_pot_ui.gd"))
	add_child(_pot_ui)
	_pot_ui.set(&"pot", _pot)
	_pot_ui.connect(&"closed", func(): _refresh_prompt(); _story_check())
	var board := get_node_or_null(^"OrderBoard")
	if board:
		board.connect(&"changed", func(): _refresh_ui(); _refresh_prompt(); _story_check())
		if "--board-test" in OS.get_cmdline_user_args():
			get_tree().create_timer(1.5).timeout.connect(board.call.bind(&"interact", player))
	if "--pot-ui" in OS.get_cmdline_user_args():
		# thử: kho trống thì tạm bỏ mỗi loại 2 (không lưu)
		if GameState.larder().is_empty():
			for id in LarderData.ING:
				GameState.larder()[id] = 2
		get_tree().create_timer(1.0).timeout.connect(_pot_ui.call.bind(&"open"))
	# bản đồ thế giới (Cổng Thám Hiểm): tranh đảo, sương mù, cột mốc. Chọn vùng -> vào khu vòng 1 của vùng đó trên Đĩa
	_world = WorldMap.new()
	add_child(_world)
	_world.travel.connect(func(i: int):
		# chọn vùng là lên đường luôn, mang thực đơn đã viết ở Bếp [M]
		_world.close_map()
		GameState.menu_start = saved_menu()
		WorldData.set_cur(i)
		PlateData.start_run(PlateData.entry_zone(i))
		GameState.begin_run()
		get_tree().change_scene_to_file(_gate.hunt_scene))
	if "--menu-village" in OS.get_cmdline_user_args():   # thử: mở thẳng màn viết thực đơn ở Bếp
		get_tree().create_timer(1.0).timeout.connect(open_menu)
	if "--world-map" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.0).timeout.connect(_world.open)
	# chuồng nuôi cạnh Bếp
	for b in buildings():
		if b.id == "kitchen":
			var pen := Node3D.new()
			pen.set_script(load("res://scripts/village/ranch_pen.gd"))
			add_child(pen)
			pen.global_position = b.global_position + Vector3(3.5, 0, 2.5)
	_refresh_ui()
	_refresh_prompt()
	GameState.hp = GameState.max_hp
	GameState.hp_changed.emit(GameState.hp, GameState.max_hp)
	get_tree().create_timer(0.6).timeout.connect(func():
		GameState.say("Lilchef Village", Color(1, 0.85, 0.55)))
	_maybe_autotest()
	get_tree().create_timer(1.2).timeout.connect(_story_check)


# =================================================================== CỐT TRUYỆN
var _talking := false


## Phát cảnh làng đang chờ (mở đầu, dân làng mới, mở đường Mụ Giấm). Một cảnh mỗi lần, nối tiếp nhau.
func _story_check() -> void:
	if _talking or not is_inside_tree():
		return
	var id := StoryData.village_pending()
	# Cảnh 0.2 + 0.3: nấu món đầu tiên -> Bà Mơ ghim phiếu đầu
	if id == "" and StoryData.seen("0.1") and not StoryData.seen("0.2") and int(StoryData.s().get("cooks", 0)) > 0:
		id = "0.2"
	if id == "":
		if StoryData.tea_due():
			_serve_tea()
		return
	StoryData.mark(id)
	var lines: Array = StoryData.lines(id)
	if id == "0.1":
		for k in StoryData.STARTER:
			GameState.larder_add(k, StoryData.STARTER[k])
		GameState.save_meta()
	elif id == "0.2":
		StoryData.mark("0.3")
		lines = lines + StoryData.lines("0.3")
		StoryData.s().active = "plum"
		StoryData.s().prog = 0
		StoryData.s().step = 1
		GameState.save_meta()
	_talking = true
	DialogueBox.play(self, lines).finished.connect(func():
		_talking = false
		_refresh_ui()
		_refresh_prompt()
		_story_check())


## Trà Lửa: Bé Tiêu bưng, Gác Lửa mời. Uống thì nhãn vị chớp xám nửa giây (màn hình mất màu thoáng qua).
func _serve_tea() -> void:
	_talking = true
	var box := DialogueBox.play(self, StoryData.tea_lines(), 0.0, StoryData.TEA_CHOICES)
	box.chosen.connect(func(idx: int):
		var reply := StoryData.tea_answer(idx)
		if idx == 0:
			_tea_flash()
			GameState.say("Warm tongue: +%d HP next run" % StoryData.TEA_HP, Color(1.0, 0.75, 0.45))
		_after_tea.call_deferred(reply))


func _after_tea(reply: Array) -> void:
	if reply.is_empty():
		_talking = false
		_refresh_ui()
		return
	DialogueBox.play(self, reply).finished.connect(func():
		_talking = false
		_refresh_ui())


func _tea_flash() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 39
	add_child(cl)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/tea_grey.gdshader")
	rect.material = mat
	cl.add_child(rect)
	# chén đầu chỉ thoáng nhạt màu; càng uống nhiều càng xám lâu (mầm gieo cho cú phản bội)
	var n := int(StoryData.s().get("tea_drunk", 1))
	var peak := minf(0.3 + 0.08 * n, 0.9)
	var hold := minf(0.2 + 0.05 * n, 0.8)
	var tw := cl.create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"amount", v), 0.0, peak, 0.08)
	tw.tween_interval(hold)
	tw.tween_method(func(v: float): mat.set_shader_parameter(&"amount", v), peak, 0.0, 0.25)
	tw.tween_callback(cl.queue_free)


func buildings() -> Array[VillageBuilding]:
	var out: Array[VillageBuilding] = []
	out.assign(find_children("*", "VillageBuilding", true, false))
	return out


func _process(_d: float) -> void:
	if _near is GardenField:   # ruộng: lời nhắc đổi theo ô đang đứng
		_refresh_prompt()


func _on_near(target: Node) -> void:
	_near = target
	_refresh_prompt()


func _on_leave(target: Node) -> void:
	if _near == target:
		_near = null
		_refresh_prompt()


# =================================================================== TƯƠNG TÁC
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_R and _near == _rack:
		_cycle_tool(1)
	elif event is InputEventKey and event.pressed and not event.echo 			and event.physical_keycode == KEY_F and _near is VillageBuilding and _near.id == "forge" 			and _near.level() > 0:
		open_forge_tree()
	elif event is InputEventKey and event.pressed and not event.echo 			and event.physical_keycode == KEY_G and _near is VillageBuilding and _near.id == "kitchen" 			and not _garden.visible:
		_garden.call(&"open")
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo 			and event.physical_keycode == KEY_M and _near is VillageBuilding and _near.id == "kitchen":
		open_menu()
		get_viewport().set_input_as_handled()


## Thực đơn đã viết (lưu trong meta), chưa viết thì dùng thực đơn gợi ý.
func saved_menu() -> Array:
	var mm: Array = GameState.meta.get("menu_start", [])
	return (mm if not mm.is_empty() else DEFAULT_MENU).duplicate()


## Viết Thực Đơn ở Bếp [M]: sắp 5 món mang theo chuyến sau.
func open_menu() -> void:
	var ui := MenuUI.new()
	add_child(ui)
	var m := ChefMenu.new(saved_menu())
	ui.menu = m
	ui.open_edit(GameState.menu_pantry(), "Write your menu", true)
	ui.closed.connect(func():
		GameState.meta["menu_start"] = m.dishes.duplicate()
		GameState.save_meta()
		ui.queue_free())


func open_forge_tree() -> void:
	get_tree().paused = true
	_forge_tree.open()


## Vùng tương tác sinh ra lúc chạy (lông chim rơi...) gọi vào đây để làng biết.
func track_zone(owner_node: Node) -> void:
	for zone in owner_node.find_children("*", "InteractZone", true, false):
		zone.player_entered.connect(_on_near)
		zone.player_exited.connect(_on_leave)


func _interact() -> void:
	if _near == null:
		return
	if _near == _gate:
		if not StoryData.seen("1.1"):
			# Cảnh 1.1: lần đầu mở Đĩa Thế Giới
			StoryData.mark("1.1")
			DialogueBox.play(self, StoryData.lines("1.1")).finished.connect(_world.open)
			return
		_world.open()
	elif _near == _pot:
		_pot_ui.call(&"open")
	elif _near == _rack:
		_cycle_tool(0)
	elif _near.has_method(&"interact"):   # sinh vật, ruộng, đồ nhặt (Critter, GardenField)
		_near.call(&"interact", player)
		_refresh_prompt()
	elif _near is VillageBuilding:
		_build(_near)


func _build(b: VillageBuilding) -> void:
	var lv := b.level()
	if lv >= b.max_level():
		GameState.say("MAX", Color(0.8, 0.8, 0.8))
		return
	var cost := b.next_cost()
	if int(GameState.meta.coins) < cost:
		GameState.say("%dc ✕" % cost, Color(1, 0.5, 0.4))
		return
	GameState.meta.coins = int(GameState.meta.coins) - cost
	GameState.meta.buildings[b.id] = lv + 1
	GameState.check_quests()
	GameState.save_meta()
	b.play_build_fx()
	GameState.say("%s Lv%d!" % [b.display_name, lv + 1], Color(1, 0.85, 0.4))
	_refresh_ui()
	_refresh_prompt()


## Đổi dụng cụ ở giá: slot 0 = dụng cụ chính [E], slot 1 = dụng cụ phụ [R].
func _cycle_tool(slot: int) -> void:
	var un := GameState.char_weapons()   # chỉ dụng cụ sở trường của nhân vật đang chọn
	if un.is_empty():
		return
	var lo: Array = GameState.meta.loadout.duplicate()
	var k := un.find(lo[slot])
	for step in un.size():
		k = (k + 1) % un.size()
		if un[k] != lo[1 - slot] or un.size() == 1:
			break
	lo[slot] = un[k]
	GameState.meta.loadout = lo
	GameState.save_meta()
	var ws: Array[String] = []
	ws.assign(lo)
	player.weapons = ws
	player.weapon_idx = 0
	player._update_weapon_label()
	_rack.call(&"sparkle")
	_refresh_ui()


func _tool_text(w: String) -> String:
	var info: Dictionary = Player.WEAPON_INFO[w]
	return info.name


# =================================================================== UI
func _refresh_ui() -> void:
	_coins.text = "%d coins" % int(GameState.meta.coins)
	var lo: Array = GameState.meta.loadout
	# gọn: số chuyến + kỷ lục (dụng cụ hiện trên giá, tim hiện trên HUD)
	_info.text = "Runs %d  ·  Best %d  ·  Fame %d" % [int(GameState.meta.runs), int(GameState.meta.best_rooms), StoryData.fame()]
	_info.visible = false   # HUD gọn: số liệu xem ở Bảng Đơn / Nhật Ký
	if StoryData.ticket_line() != "":
		_info.text += "
Order: " + StoryData.ticket_line()
	_rack.call(&"show_loadout", lo[0], lo[1])


func _refresh_prompt() -> void:
	if _near == null:
		_prompt.text = ""
	elif _near == _gate:
		_prompt.text = "[E] World Map"
	elif _near == _pot:
		_prompt.text = "[E] Village Pot"
	elif _near == _rack:
		_prompt.text = "[E] / [R]  %s + %s" % [_tool_text(GameState.meta.loadout[0]), _tool_text(GameState.meta.loadout[1])]
	elif _near.has_method(&"prompt"):
		_prompt.text = _near.call(&"prompt")
	elif _near is VillageBuilding:
		var b: VillageBuilding = _near
		var lv := b.level()
		# gọn: tên + cấp + giá; phần mô tả dài bỏ đi
		if lv >= b.max_level():
			_prompt.text = "%s Lv%d MAX" % [b.display_name, lv]
		else:
			var cost := b.next_cost()
			var can := int(GameState.meta.coins) >= cost
			_prompt.text = "[E] %s  Lv%d  %dc%s" % [b.display_name, lv + 1, cost, "" if can else " ✕"]
		if b.id == "forge" and lv > 0:
			_prompt.text = "[F] Tools (%d)   " % GameState.forge_points() + _prompt.text
		if b.id == "kitchen":
			_prompt.text = "[M] Menu   [G] Garden   " + _prompt.text


## Kiểm thử: --village-test xây Lò Rèn và Bếp.
func _maybe_autotest() -> void:
	if "--garden-test" in OS.get_cmdline_user_args():
		# kiểm thử Vườn: vài hạt, trồng 3 ô, cho lớn 2 chuyến, có nông sản sẵn rồi mở bảng (CHÚ Ý: ghi đè save)
		GameState.meta.seeds = {"boom": 1, "spicy": 1, "sweet@2": 1}
		GameState.meta.garden = []
		GameState.meta.produce = {"boom": 6, "spicy": 4, "star": 1}
		GameState.meta.bento = []
		GameState.meta.coins = 120
		GameState.plant(0, "boom")
		GameState.plant(1, "spicy")
		GameState.plant(4, "sweet@2")
		GameState.grow_garden()
		GameState.grow_garden()
		GameState.meta.ranch = ["thunder_pig", "ember_hen"]
		GameState.meta.seeds = {"boom@2": 1, "spicy@1": 2, "sweet": 1}
		GameState.garden_changed.emit()
		await get_tree().create_timer(0.8).timeout
		_garden.call(&"open")
		return
	if "--built-all" in OS.get_cmdline_user_args():   # kiểm thử hình: mọi trạm hiện cấp 1
		for b in buildings():
			b.show_level(1)
	if not "--village-test" in OS.get_cmdline_user_args():
		return
	await get_tree().create_timer(1.0).timeout
	for b in buildings():
		if b.id in ["forge", "kitchen"]:
			_build(b)
			await get_tree().create_timer(0.3).timeout
	player.global_position = _rack.global_position + Vector3(0, 0, 1.1)
	if "--forge-tree" in OS.get_cmdline_user_args():
		GameState.meta.buildings["forge"] = 8
		GameState.forge("spear")
		GameState.choose_style("cleaver", 0)
		GameState.master_style("cleaver", 0)
		GameState.choose_style("spear", 1)
		open_forge_tree()
