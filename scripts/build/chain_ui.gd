extends CanvasLayer
## Giao diện Chuỗi Nấu: dải các bước ở giữa dưới màn hình + bảng sửa chuỗi (phím Tab).

signal editor_toggled(open: bool)

var chain: ChainCook
## Build của người chơi (khay món để gắn vào bước)
var build: RunBuild
## Hàm cho biết dụng cụ nào đánh một kỹ thuật (do scene cung cấp)
var performer_for: Callable
var natives: Dictionary = {}
var _ribbon: HBoxContainer
var _gap_bar: ProgressBar
var _note: Label
var _portion: Label
var _editor: PanelContainer
var _slots_box: VBoxContainer
var _recipes_box: VBoxContainer
var _cells: Array[PanelContainer] = []


func _ready() -> void:
	layer = 7
	_build()


func setup(c: ChainCook) -> void:
	chain = c
	chain.step_done.connect(_on_step)
	chain.chain_broken.connect(_on_broken)
	chain.changed.connect(_rebuild)
	_rebuild()


func is_editing() -> bool:
	return _editor.visible


func toggle_editor() -> void:
	_editor.visible = not _editor.visible
	if _editor.visible:
		_rebuild_editor()
	editor_toggled.emit(_editor.visible)


func _process(_delta: float) -> void:
	if chain:
		_gap_bar.value = chain.gap_ratio() * 100.0
		for i in _cells.size():
			var done := i < chain.index
			_cells[i].modulate = Color(1, 1, 1, 1) if done or chain.index == 0 else Color(0.6, 0.6, 0.65, 0.85)
			_cells[i].scale = Vector2.ONE * (1.12 if i == chain.index and chain.index > 0 else 1.0)


func show_portions(n: int) -> void:
	_portion.text = "🍽 %d portions" % n
	_portion.modulate.a = 1.0
	var tw := _portion.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(_portion, "modulate:a", 0.0, 0.6)


# ------------------------------------------------------------------ dựng giao diện
func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build() -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -58
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_note = _label("", 22, Color(1, 0.9, 0.5))
	bottom.add_child(_note)
	_portion = _label("", 18, Color(1, 0.8, 0.6))
	bottom.add_child(_portion)
	_ribbon = HBoxContainer.new()
	_ribbon.alignment = BoxContainer.ALIGNMENT_CENTER
	_ribbon.add_theme_constant_override(&"separation", 6)
	bottom.add_child(_ribbon)
	_gap_bar = ProgressBar.new()
	_gap_bar.show_percentage = false
	_gap_bar.custom_minimum_size = Vector2(380, 6)
	_gap_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_gap_bar)
	bottom.add_child(_label("[Tab] edit Cooking Chain", 13, Color(0.7, 0.7, 0.7)))

	# --- bảng sửa chuỗi
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_editor = PanelContainer.new()
	_editor.custom_minimum_size = Vector2(980, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.07, 0.97)
	sb.border_color = Color(0.8, 0.62, 0.35)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(18)
	_editor.add_theme_stylebox_override(&"panel", sb)
	_editor.visible = false
	center.add_child(_editor)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	_editor.add_child(v)
	v.add_child(_label("🔪 COOKING CHAIN", 26, Color(1, 0.85, 0.5)))
	v.add_child(_label("Each slash is a cooking step. Prep → Cook → Season → Plate. Finish the chain to serve a dish!", 14, Color(0.8, 0.78, 0.74)))
	var hint := _label("Attach appetizers to steps: they fire x2 when that step lands. Right category ✦ x1.5 (Spicy/Shock→Cook, Sour/Boom→Prep, Sweet→Season, Umami→Plate). Dishes before a Season (after Cook) count as 2 flavor sources.", 13, Color(1, 0.8, 0.5))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(720, 0)
	v.add_child(hint)
	_slots_box = VBoxContainer.new()
	v.add_child(_slots_box)
	var len_row := HBoxContainer.new()
	len_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(len_row)
	for pair in [["− step", -1], ["+ step", 1]]:
		var b := Button.new()
		b.text = pair[0]
		var d: int = pair[1]
		b.pressed.connect(func(): chain.resize(chain.steps.size() + d))
		len_row.add_child(b)
	v.add_child(_label("— Lost recipes (riddles from the old cookbook) —", 15, Color(1, 0.8, 0.5)))
	_recipes_box = VBoxContainer.new()
	v.add_child(_recipes_box)
	var close := Button.new()
	close.text = "Done [Tab]"
	close.pressed.connect(toggle_editor)
	v.add_child(close)


func _rebuild() -> void:
	for c in _ribbon.get_children():
		c.queue_free()
	_cells.clear()
	for i in chain.steps.size():
		var s: Dictionary = chain.steps[i]
		var t: Dictionary = ChainCook.TECH[s.tech]
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(64, 64)
		cell.pivot_offset = Vector2(32, 32)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.1, 0.08, 0.09, 0.9)
		st.border_color = _cat_color(t.cat)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		cell.add_theme_stylebox_override(&"panel", st)
		var vv := VBoxContainer.new()
		vv.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(vv)
		var ti := Icons.rect(Icons.tech(s.tech), 30)
		ti.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vv.add_child(ti)
		var perf_t := ""
		var native_t := false
		if performer_for.is_valid():
			perf_t = performer_for.call(s.tech)
			native_t = s.tech in natives.get(perf_t, [])
		var si := i
		var sd := s
		var pf := perf_t
		var nt := native_t
		RichTip.attach(cell, func(): return Tips.chain_step_tip(si, sd, pf, nt, chain.steps.size()))
		if i == 1 and "--tip-test=chain" in OS.get_cmdline_user_args():
			get_tree().create_timer(4.0).timeout.connect(func():
				if is_instance_valid(cell):
					RichTip.get_inst().pin = cell.global_position + Vector2(0, -330)
					RichTip.get_inst().show_tip(cell, Tips.chain_step_tip(si, sd, pf, nt, chain.steps.size())))
		var nrow := HBoxContainer.new()
		nrow.alignment = BoxContainer.ALIGNMENT_CENTER
		nrow.add_theme_constant_override(&"separation", 2)
		nrow.add_child(_label(t.name, 11, _cat_color(t.cat)))
		if s.flavor != "":
			nrow.add_child(Icons.rect(Icons.flavor(s.flavor), 12))
		vv.add_child(nrow)
		# món Khai Vị gắn vào bước này (viền vàng chữ = đúng ái lực)
		var g: Dictionary = build.garnish_at(i) if build else {}
		if not g.is_empty():
			var gl := HBoxContainer.new()
			gl.alignment = BoxContainer.ALIGNMENT_CENTER
			gl.add_child(Icons.rect(Icons.dish(g.dish.id), 18))
			if g.aff:
				gl.add_child(_label("✦", 12, Color(1, 0.85, 0.3)))
			vv.add_child(gl)
		if performer_for.is_valid():
			var perf: String = performer_for.call(s.tech)
			var is_native: bool = s.tech in natives.get(perf, [])
			# icon dụng cụ sẽ ra tay (+ ★ nếu là đòn sở trường của nó)
			var hb := HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override(&"separation", 2)
			var ic := TextureRect.new()
			ic.texture = Icons.weapon(perf)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(18, 18)
			ic.modulate = Color(1, 0.85, 0.3) if is_native else Color(0.8, 0.8, 0.8)
			hb.add_child(ic)
			if is_native:
				hb.add_child(_label("★", 12, Color(1, 0.85, 0.3)))
			vv.add_child(hb)
			if is_native:
				st.border_color = Color(1, 0.85, 0.3)
				st.set_border_width_all(3)
		_ribbon.add_child(cell)
		_cells.append(cell)
		if i < chain.steps.size() - 1:
			_ribbon.add_child(_label("›", 22, Color(0.6, 0.55, 0.5)))
	if _editor.visible:
		_rebuild_editor()


func _rebuild_editor() -> void:
	for c in _slots_box.get_children():
		c.queue_free()
	for i in chain.steps.size():
		var s: Dictionary = chain.steps[i]
		var t: Dictionary = ChainCook.TECH[s.tech]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		row.add_child(_label("%d." % (i + 1), 18))
		var tb := Button.new()
		tb.text = "%s  (%s)" % [t.name, ChainCook.CAT_NAMES[t.cat]]
		if performer_for.is_valid():
			var perf: String = performer_for.call(s.tech)
			tb.text += "  ★" if s.tech in natives.get(perf, []) else "  "
			tb.icon = Icons.weapon(perf)
			tb.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tb.add_theme_constant_override(&"icon_max_width", 20)
		tb.custom_minimum_size = Vector2(230, 38)
		tb.tooltip_text = t.desc
		var idx := i
		tb.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					chain.cycle_tech(idx, 1)
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					chain.cycle_tech(idx, -1))
		row.add_child(tb)
		var fb := Button.new()
		if s.flavor == "":
			fb.text = "no ingredient"
		else:
			var f: Dictionary = DishDB.FLAVORS[s.flavor]
			fb.text = f.name
			fb.icon = Icons.flavor(s.flavor)
			fb.add_theme_constant_override(&"icon_max_width", 20)
		fb.custom_minimum_size = Vector2(150, 38)
		fb.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					chain.cycle_flavor(idx, 1)
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					chain.cycle_flavor(idx, -1))
		row.add_child(fb)
		var gb := Button.new()
		var g: Dictionary = build.garnish_at(i) if build else {}
		if g.is_empty():
			gb.text = "+ attach dish"
		else:
			gb.text = "%s%s" % [g.dish.name, " ✦x1.5" if g.aff else ""]
			gb.icon = Icons.dish(g.dish.id)
			gb.add_theme_constant_override(&"icon_max_width", 20)
		gb.custom_minimum_size = Vector2(200, 38)
		gb.disabled = build == null
		gb.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and build:
				var pool: Array = []
				for id in build.order:
					if DishDB.get_dish(id).course == "appetizer":
						pool.append(id)
				if ev.button_index == MOUSE_BUTTON_LEFT:
					chain.cycle_garnish(idx, pool, 1)
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					chain.cycle_garnish(idx, pool, -1))
		RichTip.attach(gb, func(): return Tips.chain_step_tip(idx, chain.steps[idx], "", false, chain.steps.size()))
		row.add_child(gb)
		var desc := _label(t.desc, 13, Color(0.75, 0.72, 0.7))
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(desc)
		_slots_box.add_child(row)
	for c in _recipes_box.get_children():
		c.queue_free()
	for r in ChainCook.RECIPES:
		var known: bool = chain.discovered.has(r.id)
		var txt: String
		if known:
			var parts: Array[String] = []
			for st in r.steps:
				var p: PackedStringArray = st.split(":")
				parts.append(ChainCook.TECH[p[0]].name + ("(" + DishDB.FLAVORS[p[1]].name + ")" if p[1] != "" else ""))
			txt = "✔ %s: %s" % [r.name, " → ".join(PackedStringArray(parts))]
		else:
			txt = "❔ \"%s\"" % r.riddle
		var l := _label(txt, 14, Color(0.6, 1, 0.6) if known else Color(0.85, 0.8, 0.7))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(700, 0)
		_recipes_box.add_child(l)


static func _cat_color(cat: String) -> Color:
	match cat:
		"prep": return Color(0.6, 0.85, 1.0)
		"cook": return Color(1.0, 0.55, 0.3)
		"season": return Color(0.9, 0.9, 0.5)
		"plate": return Color(1.0, 0.82, 0.3)
	return Color.WHITE


func _on_step(info: Dictionary) -> void:
	var txt: String = info.note
	if info.complete:
		var dish_name: String = ChainCook.DISH_NAMES.get(info.get("dish", ""), "Dish")
		if info.has("recipe"):
			txt = "✨ %s! ✨" % info.recipe_name
		else:
			txt = "🍽 %s served!" % dish_name
	if txt != "":
		_flash_note(txt, Color(1, 0.4, 0.35) if info.mult < 1.0 else Color(1, 0.9, 0.5))


func _on_broken() -> void:
	_flash_note("Chain broken", Color(0.7, 0.7, 0.7))


func _flash_note(txt: String, col: Color) -> void:
	_note.text = txt
	_note.add_theme_color_override(&"font_color", col)
	_note.modulate.a = 1.0
	_note.scale = Vector2.ONE
	var tw := _note.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(_note, "modulate:a", 0.0, 0.4)
