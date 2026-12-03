extends CanvasLayer
## Menu mang theo (Bếp Làng): chọn tối đa GameState.CARRY_SLOTS món của nhân vật để mang vào ván.
## Camp Stove và Cloche chỉ dùng các món này. Ô sáng = đang mang; số = cấp thành thạo vĩnh viễn.

const SLOT := preload("res://scenes/ui/icon_slot.tscn")

var _grid: HFlowContainer
var _count: Label


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	if "--carry-open" in OS.get_cmdline_user_args():
		get_tree().create_timer(2.0).timeout.connect(open)


func open() -> void:
	visible = true
	_refresh()


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UISkin.INK, 0.88)
	sb.shadow_color = Color(UISkin.INK, 0.88)
	sb.shadow_size = 70
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(28)
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.custom_minimum_size = Vector2(620, 0)
	center.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	pc.add_child(v)
	var t := Label.new()
	t.text = "Carry Menu"
	t.add_theme_font_override(&"font", UISkin.serif())
	t.add_theme_font_size_override(&"font_size", 36)
	t.add_theme_color_override(&"font_color", UISkin.CREAM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_count = Label.new()
	_count.add_theme_font_size_override(&"font_size", 20)
	_count.add_theme_color_override(&"font_color", UISkin.MIST)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_count)
	_grid = HFlowContainer.new()
	_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_grid.add_theme_constant_override(&"h_separation", 10)
	_grid.add_theme_constant_override(&"v_separation", 10)
	v.add_child(_grid)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override(&"separation", 6)
	foot.add_child(UISkin.keycap("Esc"))
	var fl := Label.new()
	fl.text = "Close"
	fl.add_theme_font_size_override(&"font_size", 20)
	fl.add_theme_color_override(&"font_color", UISkin.MIST)
	foot.add_child(fl)
	v.add_child(foot)


func _refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var cur := GameState.carry_menu()
	_count.text = "Pick dishes to bring: %d / %d" % [cur.size(), GameState.CARRY_SLOTS]
	for d in GameState.carry_pool():
		var on: bool = d.id in cur
		var s: IconSlot = SLOT.instantiate()
		s.diamond = true
		s.slot_size = 64
		s.icon_ratio = 0.5
		s.tex = Icons.dish(d.id)
		s.tint = UISkin.GOLD if on else Color(0.4, 0.42, 0.5)
		s.dim = not on
		var lv := GameState.mastery_level(d.id)
		s.badge = str(lv + 1) if lv > 0 else ""
		var nx: int = GameState.MASTERY_NEED[mini(lv + 1, 2)]
		s.tooltip_text = "%s\n%s\nMastery Lv %d (%d / %d)" % [d.name,
				String(DishDB.text(d, lv, float(d.lv[lv]))).get_slice("\n", 0), lv + 1,
				GameState.mastery_points(d.id), nx]
		var id: String = d.id
		s.pressed.connect(func():
			if not GameState.toggle_carry(id):
				GameState.say("Menu full", UISkin.MIST)
			_refresh())
		_grid.add_child(s)
