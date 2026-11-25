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
## Hiệu ứng combo: nảy (pop), nháy sáng (flash > 0 trắng, < 0 đỏ khi đứt chuỗi), bộ đếm bước
var _pop: Array[float] = []
var _flash: Array[float] = []
var _combo: Label
var _combo_pop := 0.0
var _t := 0.0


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


func _process(delta: float) -> void:
	if chain == null:
		return
	_t += delta
	var g := chain.gap_ratio()
	_gap_bar.value = g * 100.0
	# thanh thời gian nối chuỗi: xanh -> vàng -> đỏ, gần hết thì rung nhẹ
	var gc := Color(1.0, 0.3, 0.25).lerp(Color(1.0, 0.85, 0.3), clampf(g * 2.0, 0.0, 1.0)) if g < 0.5 \
			else Color(1.0, 0.85, 0.3).lerp(Color(0.45, 1.0, 0.45), (g - 0.5) * 2.0)
	(_gap_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = gc
	_gap_bar.visible = chain.index > 0
	for i in _cells.size():
		var c := _cells[i]
		c.pivot_offset = c.size / 2.0
		_pop[i] = maxf(_pop[i] - delta * 4.0, 0.0)
		_flash[i] = move_toward(_flash[i], 0.0, delta * 3.0)
		var done := i < chain.index
		var nxt := i == chain.index
		var sc := 1.0 + _pop[i] * 0.45
		var m := Color(1, 1, 1, 1)
		if chain.index > 0:
			if done:
				m = Color(1.15, 1.12, 1.0)
			elif nxt:
				sc += 0.07 * (0.5 + 0.5 * sin(_t * 12.0))
				m = Color(1, 1, 1, 1)
			else:
				m = Color(0.5, 0.5, 0.55, 0.8)
		else:
			m = Color(0.85, 0.85, 0.9, 0.9)
		if _flash[i] > 0.0:
			m = m.lerp(Color(2.2, 2.0, 1.4, 1.0), _flash[i])
		elif _flash[i] < 0.0:
			m = m.lerp(Color(1.6, 0.25, 0.2, 1.0), -_flash[i])
		c.modulate = m
		c.scale = Vector2.ONE * sc
	# bộ đếm combo
	_combo_pop = maxf(_combo_pop - delta * 3.5, 0.0)
	_combo.pivot_offset = _combo.size / 2.0
	_combo.scale = Vector2.ONE * (1.0 + _combo_pop * 0.6)
	if chain.index > 0:
		_combo.text = "COMBO %d/%d" % [chain.index, chain.steps.size()]
		_combo.add_theme_color_override(&"font_color", Color(1, 1, 1).lerp(Color(1, 0.8, 0.25), float(chain.index) / chain.steps.size()))
		_combo.modulate.a = 1.0
	elif _combo_pop <= 0.0:
		_combo.modulate.a = move_toward(_combo.modulate.a, 0.0, delta * 2.0)


func show_portions(n: int) -> void:
	_portion.text = "%d portions" % n
	_portion.modulate.a = 1.0
	var tw := _portion.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(_portion, "modulate:a", 0.0, 0.6)


# ------------------------------------------------------------------ dựng giao diện
func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = Icons.strip(text)
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", maxi(3, UISkin.fs(size) / 4))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build() -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -24
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_note = _label("", 18, Color(1, 0.9, 0.5))
	bottom.add_child(_note)
	_portion = _label("", 15, Color(1, 0.8, 0.6))
	bottom.add_child(_portion)
	_combo = _label("", 30, Color(1, 0.9, 0.5))
	_combo.modulate.a = 0.0
	bottom.add_child(_combo)
	_ribbon = HBoxContainer.new()
	_ribbon.alignment = BoxContainer.ALIGNMENT_CENTER
	_ribbon.add_theme_constant_override(&"separation", 6)
	bottom.add_child(_ribbon)
	_gap_bar = ProgressBar.new()
	_gap_bar.show_percentage = false
	_gap_bar.custom_minimum_size = Vector2(300, 15)
	_gap_bar.add_theme_stylebox_override(&"fill", UISkin.bar_fill(Color(0.45, 1.0, 0.45)))
	_gap_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_gap_bar)

	# --- bảng sửa chuỗi
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_editor = PanelContainer.new()
	_editor.custom_minimum_size = Vector2(980, 0)
	_editor.add_theme_stylebox_override(&"panel", UISkin.panel(20))
	_editor.visible = false
	center.add_child(_editor)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	_editor.add_child(v)
	v.add_child(_label("COOKING CHAIN [Tab]", 20, Color(1, 0.85, 0.5)))
	var hint := _label("Slash = step: Prep → Cook → Season → Plate. Attached dish fires x2 on its step; right category ✦ x1.5.", 12, Color(1, 0.8, 0.5))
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
	v.add_child(_label("— Lost recipes —", 13, Color(1, 0.8, 0.5)))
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
	_pop.clear()
	_flash.clear()
	for i in chain.steps.size():
		var s: Dictionary = chain.steps[i]
		var t: Dictionary = ChainCook.TECH[s.tech]
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(52, 52)
		cell.pivot_offset = Vector2(32, 32)
		var st := UISkin.slot(_cat_color(t.cat), 5)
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
				st.modulate_color = Color(1, 0.85, 0.3)
		_ribbon.add_child(cell)
		_cells.append(cell)
		_pop.append(0.0)
		_flash.append(0.0)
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
			txt = "+ %s: %s" % [r.name, " → ".join(PackedStringArray(parts))]
		else:
			txt = "? \"%s\"" % r.riddle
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
	var i: int = info.index
	if i < _cells.size():
		_pop[i] = 1.0
		_flash[i] = 1.0 if info.mult >= 1.0 else -0.8
	_combo_pop = 1.0
	# mỗi bước nấu cao dần một nốt, bước chốt món có tiếng riêng
	Sfx.play(&"step", -6.0, 1.0 + 0.12 * i, 0.0, 0.6)
	if info.complete:
		Sfx.play(&"chain_done", -2.0, 1.0, 0.0, 1.5)
	if info.complete:
		# chuỗi xong: làn sóng sáng vàng chạy qua các ô + chữ SERVED to
		_combo.text = "SERVED!"
		_combo.add_theme_color_override(&"font_color", Color(1, 0.82, 0.25))
		_combo.modulate.a = 1.0
		_combo_pop = 1.6
		for k in _cells.size():
			var kk := k
			get_tree().create_timer(0.06 * k).timeout.connect(func():
				if kk < _cells.size():
					_pop[kk] = 1.0
					_flash[kk] = 1.0)
		GameState.shake(0.25)
	var txt: String = info.note
	if info.complete:
		var dish_name: String = ChainCook.DISH_NAMES.get(info.get("dish", ""), "Dish")
		if info.has("recipe"):
			txt = "%s!" % info.recipe_name
		else:
			txt = "%s served!" % dish_name
	if txt != "":
		_flash_note(txt, Color(1, 0.4, 0.35) if info.mult < 1.0 else Color(1, 0.9, 0.5))


func _on_broken() -> void:
	Sfx.play(&"chain_break", -4.0, 1.0, 0.06, 1.0)
	_flash_note("Chain broken", Color(1, 0.45, 0.4))
	for k in _cells.size():
		_flash[k] = -1.0
	_combo.text = "BROKEN"
	_combo.add_theme_color_override(&"font_color", Color(1, 0.4, 0.35))
	_combo.modulate.a = 1.0
	_combo_pop = 0.6


func _flash_note(txt: String, col: Color) -> void:
	_note.text = txt
	_note.add_theme_color_override(&"font_color", col)
	_note.modulate.a = 1.0
	_note.scale = Vector2.ONE
	var tw := _note.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(_note, "modulate:a", 0.0, 0.4)
