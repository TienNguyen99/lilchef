extends CanvasLayer
## Bảng Nồi Làng (GAME_DESIGN 7.2). Trên: Kho nguyên liệu (bấm để bỏ vào nồi). Giữa: 4 ô nồi + nút Nấu.
## Dưới trái: các lần nấu trước, mỗi ô tô màu kiểu đoán chữ: xanh = có trong công thức,
## vàng = đúng vị sai loại, xám = không có. Dưới phải: câu đố các công thức chưa tìm (vùng đã mở).
## Ít chữ: toàn ô icon, tên nằm trong tooltip.

signal closed

const C_HIT := Color(0.45, 0.9, 0.45)
const C_NEAR := Color(1.0, 0.82, 0.3)
const C_MISS := Color(0.42, 0.45, 0.52)
const LOG_MAX := 6

var pot: VillagePot
var _slots: Array[String] = []
var _larder_row: HFlowContainer
var _pot_row: HBoxContainer
var _cook_btn: Button
var _log: VBoxContainer
var _riddles: VBoxContainer
var _msg: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func open() -> void:
	visible = true
	get_tree().paused = true
	_slots.clear()
	_msg.text = ""
	_refresh()


func close() -> void:
	# nguyên liệu đang trong nồi trả về kho
	for id in _slots:
		GameState.larder_add(id, 1)
	_slots.clear()
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact")):
		close()
		get_viewport().set_input_as_handled()


func _lbl(text: String, size := 16, col := Color(0.92, 0.94, 0.98)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.03, 0.04, 0.08))
	l.add_theme_constant_override(&"outline_size", 4)
	return l


func _tile(tex: Texture2D, sz: int, tint: Color, cb: Callable, badge := "", dim := false) -> IconSlot:
	var s: IconSlot = preload("res://scenes/ui/icon_slot.tscn").instantiate()
	s.slot_size = sz
	s.tex = tex
	s.tint = tint
	s.badge = badge
	s.dim = dim
	s.pressed.connect(cb)
	return s


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(&"panel", UISkin.ornate())
	center.add_child(pc)
	var root := VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 14)
	pc.add_child(root)
	root.add_child(UISkin.title("VILLAGE POT"))
	_larder_row = HFlowContainer.new()
	_larder_row.custom_minimum_size = Vector2(760, 64)
	_larder_row.add_theme_constant_override(&"h_separation", 6)
	_larder_row.add_theme_constant_override(&"v_separation", 6)
	root.add_child(_larder_row)
	var mid := HBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override(&"separation", 18)
	root.add_child(mid)
	_pot_row = HBoxContainer.new()
	_pot_row.add_theme_constant_override(&"separation", 8)
	mid.add_child(_pot_row)
	_cook_btn = Button.new()
	_cook_btn.text = "COOK"
	_cook_btn.custom_minimum_size = Vector2(130, 72)
	_cook_btn.focus_mode = Control.FOCUS_NONE
	_cook_btn.add_theme_font_size_override(&"font_size", UISkin.fs(20))
	for st in [&"normal", &"hover", &"pressed", &"disabled"]:
		var col := Color(1.0, 0.82, 0.4)
		match st:
			&"hover": col = col.lerp(Color.WHITE, 0.35)
			&"pressed": col = col.lerp(Color.WHITE, 0.6)
			&"disabled": col = col.darkened(0.6)
		_cook_btn.add_theme_stylebox_override(st, UISkin.slot(col, 6))
	_cook_btn.pressed.connect(_cook)
	mid.add_child(_cook_btn)
	# Menu mang theo vào ván (docs/menu_build_design.md)
	var carry := CanvasLayer.new()
	carry.set_script(load("res://scripts/ui/carry_menu_ui.gd"))
	add_child(carry)
	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(130, 72)
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.add_theme_font_size_override(&"font_size", UISkin.fs(20))
	menu_btn.tooltip_text = "Pick the dishes you bring into runs"
	menu_btn.pressed.connect(carry.open)
	mid.add_child(menu_btn)
	_msg = _lbl("", 15, Color(1, 0.9, 0.6))
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_msg)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 28)
	root.add_child(cols)
	_log = VBoxContainer.new()
	_log.add_theme_constant_override(&"separation", 6)
	_log.custom_minimum_size.x = 330
	cols.add_child(_log)
	_riddles = VBoxContainer.new()
	_riddles.add_theme_constant_override(&"separation", 6)
	_riddles.custom_minimum_size.x = 420
	cols.add_child(_riddles)


func _clear(c: Node) -> void:
	for ch in c.get_children():
		ch.queue_free()


func _refresh() -> void:
	_clear(_larder_row)
	var lar := GameState.larder()
	if lar.is_empty():
		_larder_row.add_child(_lbl("Larder empty: ingredients you carry home from hunts land here.", 14, C_MISS))
	for id in LarderData.ING:
		var n := int(lar.get(id, 0))
		if n <= 0:
			continue
		var t := _tile(LarderData.icon(id), 56, DishDB.FLAVORS[LarderData.flavor(id)].color, _add.bind(id), "x%d" % n)
		var nm := LarderData.ing_name(id)
		var fl: String = DishDB.FLAVORS[LarderData.flavor(id)].name
		RichTip.attach(t, func(): return {"title": nm, "body": "%s · click to add" % fl})
		_larder_row.add_child(t)
	_clear(_pot_row)
	for i in LarderData.POT_SLOTS:
		if i < _slots.size():
			var id := _slots[i]
			_pot_row.add_child(_tile(LarderData.icon(id), 72, Color(0.9, 0.95, 1.0), _remove.bind(i)))
		else:
			_pot_row.add_child(_tile(null, 72, Color(0.35, 0.4, 0.5), func(): pass, "", true))
	_cook_btn.disabled = _slots.size() < 2
	_refresh_log()
	_refresh_riddles()


func _refresh_log() -> void:
	_clear(_log)
	_log.add_child(_lbl("TRIES", 14, Color(0.7, 0.8, 0.95)))
	var lg: Array = GameState.meta.get("pot_log", [])
	if lg.is_empty():
		_log.add_child(_lbl("Green: in the recipe. Gold: right flavor.", 13, C_MISS))
	for k in range(lg.size() - 1, maxi(lg.size() - LOG_MAX, 0) - 1, -1):
		var e: Dictionary = lg[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		var items: Array = e.get("items", [])
		var marks: Array = e.get("marks", [])
		for j in items.size():
			var m := int(marks[j]) if j < marks.size() else 0
			var col := C_HIT if m == 2 else (C_NEAR if m == 1 else C_MISS)
			row.add_child(_tile(LarderData.icon(String(items[j])), 40, col, func(): pass, "", m == 0))
		var rid := String(e.get("rid", ""))
		if LarderData.RECIPES.has(rid):
			var rd: String = LarderData.RECIPES[rid].riddle
			RichTip.attach(row, func(): return {"title": "Judged against", "body": "\"%s\"" % rd})
		_log.add_child(row)


func _refresh_riddles() -> void:
	_clear(_riddles)
	_riddles.add_child(_lbl("LOST RECIPES", 14, Color(0.7, 0.8, 0.95)))
	var hints: Dictionary = GameState.meta.get("hints", {})
	var shown := 0
	for i in MenuBookData.CHAPTERS.size():
		if i < 6 and not WorldData.is_unlocked(i):
			continue
		if i == 6 and not WorldData.is_unlocked(6):
			continue
		for rec in MenuBookData.CHAPTERS[i].recipes:
			if GameState.discovered.has(StringName(rec.id)) or not LarderData.RECIPES.has(rec.id):
				continue
			var lr: Dictionary = LarderData.RECIPES[rec.id]
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 6)
			var ic := Icons.rect(Icons.dish(rec.icon), 32)
			ic.modulate = Color(0.25, 0.3, 0.42)
			row.add_child(ic)
			var l := _lbl("\"%s\"" % lr.riddle, 13)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 300
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			# gợi ý đã lộ (từ phần thưởng bản đồ thế giới)
			var nh := mini(int(hints.get(rec.id, 0)), (lr.ings as Array).size())
			for h in nh:
				row.add_child(Icons.rect(LarderData.icon(String(lr.ings[h])), 26))
			_riddles.add_child(row)
			shown += 1
	if shown == 0:
		_riddles.add_child(_lbl("Every open recipe is found. Explore new regions.", 13, C_MISS))


func _add(id: String) -> void:
	if _slots.size() >= LarderData.POT_SLOTS or int(GameState.larder().get(id, 0)) <= 0:
		return
	GameState.larder_add(id, -1)
	_slots.append(id)
	Sfx.play(&"pop", -6.0, 1.2)
	_refresh()


func _remove(i: int) -> void:
	if i >= _slots.size():
		return
	GameState.larder_add(_slots[i], 1)
	_slots.remove_at(i)
	_refresh()


func _recipe_info(id: String) -> Dictionary:
	for c in MenuBookData.CHAPTERS:
		for r in c.recipes:
			if r.id == id:
				return r
	return {}


func _cook() -> void:
	if _slots.size() < 2:
		return
	var items := _slots.duplicate()
	var rid := LarderData.match_recipe(items)
	if rid != "" and GameState.discovered.has(StringName(rid)):
		_msg.text = "You already know this one: %s." % _recipe_info(rid).get("name", rid)
		return
	_slots.clear()
	StoryData.on_cook()
	if rid != "":
		GameState.find_recipe(rid)
		var rec := _recipe_info(rid)
		if pot:
			pot.burst(true)
		Sfx.play(&"reward", 0.0)
		UnlockReveal.show_reward(self, {"kind": "Lost Recipe found", "body": "%s added to the Menu Book." % rec.get("name", rid),
				"icon": Icons.dish(String(rec.get("icon", ""))), "color": Color(1, 0.82, 0.4)})
		_msg.text = ""
	else:
		# sai: chấm theo công thức chưa tìm gần giống nhất, trả lại 1 nguyên liệu ngẫu nhiên
		var target := LarderData.closest_open(items)
		var marks: Array = LarderData.judge(items, target) if target != "" else []
		var lg: Array = GameState.meta.get("pot_log", [])
		lg.append({"items": items, "marks": marks, "rid": target})
		while lg.size() > 20:
			lg.pop_front()
		GameState.meta["pot_log"] = lg
		var back: String = items[randi() % items.size()]
		GameState.larder_add(back, 1)
		if pot:
			pot.burst(false)
		Sfx.play(&"tech_sizzle", -6.0)
		_msg.text = "Not quite. %s came back. Check the colors." % LarderData.ing_name(back)
		GameState.save_meta()
	_refresh()
