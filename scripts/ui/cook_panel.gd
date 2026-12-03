extends CanvasLayer
## Bảng nấu trong ván (phím C, chỉ khi phòng đã sạch quái). Bố cục ở scenes/ui/cook_panel.tscn,
## mỗi dòng món là scenes/ui/cook_row.tscn, mỗi ô là scenes/ui/icon_slot.tscn: chỉnh trong editor.
## Cùng luật giá với Hộp Cơm: 2 nguyên liệu cùng vị (+ thêm cho đĩa xịn, Đĩa Vàng cần 1 Sao).

signal cooked(dish: Dictionary, plate: int)

const ROW := preload("res://scenes/ui/cook_row.tscn")
const SLOT := preload("res://scenes/ui/icon_slot.tscn")

var build: RunBuild


func _ready() -> void:
	# HUD v3: nền tối mờ dần ra mép, không viền; tiêu đề serif giữa hai chỉ vàng có hạt
	var sb := StyleBoxFlat.new()   # mép mềm nhờ bóng cùng màu, không viền
	sb.bg_color = Color(UISkin.INK, 0.88)
	sb.shadow_color = Color(UISkin.INK, 0.88)
	sb.shadow_size = 70
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(26)
	%Panel.add_theme_stylebox_override(&"panel", sb)
	var vbox: VBoxContainer = %Header.get_parent()
	vbox.add_child(_rule())
	vbox.move_child(vbox.get_child(vbox.get_child_count() - 1), 0)
	var t := Label.new()
	t.text = "Camp Stove"
	t.add_theme_font_override(&"font", UISkin.serif())
	t.add_theme_font_size_override(&"font_size", 24)
	t.add_theme_color_override(&"font_color", UISkin.CREAM)
	t.add_theme_color_override(&"font_outline_color", UISkin.INK)
	t.add_theme_constant_override(&"outline_size", 6)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	%Header.add_child(t)
	%Header.move_child(t, 0)
	for c in %Header.get_children():
		if c != t:
			c.visible = false
	%Close.visible = false
	vbox.add_child(_rule())
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override(&"separation", 6)
	foot.add_child(UISkin.keycap("C"))
	var fl := Label.new()
	fl.text = "Close"
	fl.add_theme_font_size_override(&"font_size", 15)
	fl.add_theme_color_override(&"font_color", UISkin.MIST)
	foot.add_child(fl)
	vbox.add_child(foot)


## Chỉ vàng ngang hết bề rộng, hạt ở hai đầu + giữa
func _rule() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 12)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		UISkin.draw_rule(c, Vector2(6, 5), c.size.x - 12)
		UISkin.draw_bead(c, Vector2(c.size.x * 0.5, 6)))
	return c


func toggle() -> void:
	if visible:
		close_panel()
	else:
		open()


func open() -> void:
	visible = true
	refresh()
	# mở ra: bảng nảy nhẹ từ 0.92
	var p: Control = %Panel
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2.ONE * 0.92
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.12)


func close_panel() -> void:
	visible = false


func refresh() -> void:
	for c in %List.get_children():
		c.queue_free()
	var rows := 0
	for d in DishDB.DISHES:
		if build and not build.can_offer(d):
			continue
		# menu riêng của nhân vật: chỉ món thuộc 2 vị của họ (món không vị vẫn hiện)
		if d.flavor != "" and not d.flavor in MenuBookData.CHAR_FLAVORS.get(GameState.menu_role(), []):
			continue
		var any := false
		for pl in 4:
			if not GameState.cook_cost(d, pl, GameState.pantry).is_empty():
				any = true
		if not any and d.flavor != "" and int(GameState.pantry.get(d.flavor, 0)) == 0:
			continue   # chưa có nguyên liệu vị này: ẩn cho gọn
		%List.add_child(_row(d))
		rows += 1
	if rows == 0:
		var l := Label.new()
		l.text = "No ingredients. Monsters drop them."
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		%List.add_child(l)


func _row(d: Dictionary) -> Control:
	var r: PanelContainer = ROW.instantiate()
	var rsb := StyleBoxFlat.new()   # HUD v3: dòng không khung, chỉ vạch vàng mảnh bên trái
	rsb.bg_color = Color(UISkin.CREAM, 0.05)
	rsb.border_color = Color(UISkin.GOLD, 0.6)
	rsb.border_width_left = 2
	rsb.set_content_margin_all(8)
	r.add_theme_stylebox_override(&"panel", rsb)
	var lv := build.level_of(d.id) if build else -1
	var nx := mini(lv + 1, 2)
	var dish: IconSlot = r.get_node("%Dish")
	dish.visible = false   # thay bằng ô kim cương
	var dia := Icons.rect(Icons.dish(d.id), 32)   # icon trần, không khung
	dia.custom_minimum_size = Vector2(48, 32)
	dia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dish.add_sibling(dia)
	(r.get_node("%Name") as Label).add_theme_color_override(&"font_color", UISkin.CREAM)
	(r.get_node("%Desc") as Label).add_theme_color_override(&"font_color", UISkin.MIST)
	(r.get_node("%Name") as Label).text = d.name + ("  " + "★".repeat(lv + 1) if lv >= 0 else "")
	(r.get_node("%Desc") as Label).text = String(DishDB.text(d, nx, float(d.lv[nx]))).get_slice("\n", 0)
	var plates: HBoxContainer = r.get_node("%Plates")
	for pl in 4:
		var cost := GameState.cook_cost(d, pl, GameState.pantry)
		var s: IconSlot = SLOT.instantiate()
		s.diamond = true
		s.slot_size = 48
		s.icon_ratio = 0.5
		s.tex = Icons.flavor(d.flavor) if d.flavor != "" else Icons.ui("plus")
		s.tint = DishDB.PLATES[pl].color
		s.badge = str(2 + int(GameState.PLATE_EXTRA[pl])) + ("★" if pl == 3 else "")
		s.disabled = cost.is_empty()
		s.dim = cost.is_empty()
		s.tooltip_text = "%s · %s" % [DishDB.PLATES[pl].name, _cost_text(d, pl)]
		s.pressed.connect(func(): cooked.emit(d, pl))
		plates.add_child(s)
	return r


func _cost_text(d: Dictionary, pl: int) -> String:
	var n := 2 + int(GameState.PLATE_EXTRA[pl])
	var f: String = DishDB.FLAVORS[d.flavor].name if d.flavor != "" else "any flavor"
	return "%d %s%s" % [n, f, " + 1 Star" if pl == 3 else ""]


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()
