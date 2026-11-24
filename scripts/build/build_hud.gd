extends CanvasLayer
## HUD của build: thanh Cảm Hứng (Inspiration), khay thực đơn, cộng hưởng vị.

var _insp_bar: ProgressBar
var _insp_label: Label
var _tray_box: VBoxContainer
var _syn_box: HBoxContainer
var _wpn_box: HBoxContainer
var _build: RunBuild
var _weapons: Array = []
var _held := 0


func _ready() -> void:
	layer = 6
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 16
	top.custom_minimum_size = Vector2(420, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_insp_label = _label("Inspiration", 16, Color(1, 0.88, 0.55))
	_insp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_insp_label)
	_insp_bar = ProgressBar.new()
	_insp_bar.show_percentage = false
	_insp_bar.custom_minimum_size = Vector2(420, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.75, 0.3)
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.07, 0.08, 0.85)
	bg.border_color = Color(0.8, 0.6, 0.3)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)
	_insp_bar.add_theme_stylebox_override(&"fill", fill)
	_insp_bar.add_theme_stylebox_override(&"background", bg)
	top.add_child(_insp_bar)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -16
	panel.offset_bottom = -16
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.06, 0.8)
	sb.border_color = Color(0.6, 0.45, 0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override(&"panel", sb)
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	v.add_child(_label("TOOLS", 14, Color(1, 0.85, 0.5)))
	_wpn_box = HBoxContainer.new()
	_wpn_box.add_theme_constant_override(&"separation", 8)
	v.add_child(_wpn_box)
	v.add_child(_label("MEAL TRAY", 14, Color(1, 0.85, 0.5)))
	_tray_box = VBoxContainer.new()
	v.add_child(_tray_box)
	_syn_box = HBoxContainer.new()
	_syn_box.add_theme_constant_override(&"separation", 10)
	v.add_child(_syn_box)


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 6)
	return l


func set_inspiration(value: float, need: float, level: int) -> void:
	_insp_bar.value = value / need * 100.0
	_insp_label.text = "Inspiration · Chef Lv %d" % level


## Hai dụng cụ đang mang: ô vuông viền màu phẩm chất, ô đang cầm sáng + to hơn; rê chuột = tooltip.
func set_weapons(ws: Array, held: int) -> void:
	_weapons = ws.duplicate()
	_held = held
	_refresh_weapons()


func _refresh_weapons() -> void:
	if _wpn_box == null:
		return
	for c in _wpn_box.get_children():
		c.queue_free()
	for i in _weapons.size():
		var w: String = _weapons[i]
		var held := i == _held
		var cell := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		var rc: Color = Tips.rarity_color(Tips.weapon_rarity(w))
		sb.bg_color = Color(0.12, 0.09, 0.1, 0.95) if held else Color(0.08, 0.06, 0.07, 0.8)
		sb.border_color = rc if held else rc.darkened(0.45)
		sb.set_border_width_all(3 if held else 2)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(4)
		cell.add_theme_stylebox_override(&"panel", sb)
		var t := TextureRect.new()
		t.texture = Icons.weapon(w)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(44, 44) if held else Vector2(34, 34)
		t.modulate = Color.WHITE if held else Color(0.65, 0.65, 0.7)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(t)
		cell.size_flags_vertical = Control.SIZE_SHRINK_END
		RichTip.attach(cell, func(): return Tips.weapon_tip(w, held, _build))
		if held and "--tip-test" in OS.get_cmdline_user_args():
			get_tree().create_timer(4.0).timeout.connect(func():
				if is_instance_valid(cell):
					RichTip.get_inst().pin = cell.global_position
					RichTip.get_inst().show_tip(cell, Tips.weapon_tip(w, true, _build)))
		_wpn_box.add_child(cell)
	var hint := _label("Q swap", 12, Color(0.6, 0.58, 0.55))
	hint.size_flags_vertical = Control.SIZE_SHRINK_END
	_wpn_box.add_child(hint)


func refresh(build: RunBuild) -> void:
	_build = build
	_refresh_weapons()
	for c in _tray_box.get_children():
		c.queue_free()
	for c in _syn_box.get_children():
		c.queue_free()
	for course in ["appetizer", "main", "drink", "dessert"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		var cap: int = DishDB.COURSE_SLOTS[course]
		var head := "%s %d/%s" % [course.capitalize(), build.course_count(course), "∞" if cap > 50 else str(cap)]
		row.add_child(_label(head, 13, Color(0.7, 0.7, 0.75)))
		for id in build.order:
			var d := DishDB.get_dish(id)
			if d.course != course:
				continue
			var lv: int = build.tray[id].level
			var tip: Dictionary = Tips.dish_tip(build, id)
			var dl := _label("%s%s" % [d.icon, "★".repeat(lv + 1)], 16, Tips.rarity_color(tip.rarity))
			var did: String = id
			RichTip.attach(dl, func(): return Tips.dish_tip(build, did))
			row.add_child(dl)
		_tray_box.add_child(row)
	var fc := build.flavor_counts()
	for f in fc:
		var info: Dictionary = DishDB.FLAVORS[f]
		var tier := build.synergy_tier(f)
		var col: Color = info.color if tier > 0 else Color(0.55, 0.55, 0.55)
		var l := _label("%s %d" % [info.icon, fc[f]], 16, col)
		var ff: String = f
		var n: int = fc[f]
		RichTip.attach(l, func():
			var lines: Array[String] = []
			for t in 3:
				var need: int = [2, 4, 6][t]
				var on := t < tier
				lines.append("%s [b]%d[/b]  %s" % ["[color=#ffffff]●[/color]" if on else "[color=#555555]○[/color]", need,
						Tips.colorize(RunBuild.SYNERGY_TEXT[ff][t]) if on else "[color=#777777]%s[/color]" % RunBuild.SYNERGY_TEXT[ff][t]])
			lines.append("[color=#8a8070]%d %s appetizers (held tool style counts)[/color]" % [n, info.name])
			return {"title": "%s %s synergy" % [info.icon, info.name], "rarity": tier, "body": "\n".join(lines)})
		_syn_box.add_child(l)
