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
	_editor.add_theme_stylebox_override(&"panel", UISkin.panel(18))
	_editor.visible = false
	center.add_child(_editor)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	_editor.add_child(v)
	# ít chữ: tiêu đề + ô icon; mọi giải thích nằm trong tooltip khi rê chuột
	v.add_child(_label("COOKING CHAIN", 20, Color(1, 0.85, 0.5)))
	var steps_row := HBoxContainer.new()
	steps_row.alignment = BoxContainer.ALIGNMENT_CENTER
	steps_row.add_theme_constant_override(&"separation", 6)
	v.add_child(steps_row)
	_slots_box = VBoxContainer.new()  # giữ tên cũ: chứa hàng cột bước
	steps_row.add_child(_slots_box)
	var len_col := VBoxContainer.new()
	len_col.alignment = BoxContainer.ALIGNMENT_CENTER
	steps_row.add_child(len_col)
	for pair in [["plus", 1], ["minus", -1]]:
		var b := _icon_btn(Icons.ui(pair[0]), 34)
		var d: int = pair[1]
		b.pressed.connect(func(): chain.resize(chain.steps.size() + d))
		RichTip.attach(b, func(): return {"title": "Add step" if d > 0 else "Remove step", "body": "Chain length %d" % chain.steps.size()})
		len_col.add_child(b)
	_recipes_box = VBoxContainer.new()
	_recipes_box.add_theme_constant_override(&"separation", 4)
	v.add_child(_recipes_box)
	v.add_child(_label("Tab", 12, Color(0.7, 0.65, 0.6)))


## Ô vuông bấm được chỉ có icon (trái/phải chuột để đổi)
func _icon_btn(tex: Texture2D, size: int, tint := Color(0.75, 0.7, 0.65)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.icon = tex
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_stylebox_override(&"normal", UISkin.slot(tint, 6))
	b.add_theme_stylebox_override(&"hover", UISkin.slot(tint.lerp(Color.WHITE, 0.45), 6))
	b.add_theme_stylebox_override(&"pressed", UISkin.slot(tint.lerp(Color.WHITE, 0.7), 6))
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	return b


func _cycle_on(b: Control, f: Callable) -> void:
	b.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				f.call(1)
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				f.call(-1))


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
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	_slots_box.add_child(row)
	for i in chain.steps.size():
		var s: Dictionary = chain.steps[i]
		var t: Dictionary = ChainCook.TECH[s.tech]
		var idx := i
		var perf := ""
		var native := false
		if performer_for.is_valid():
			perf = performer_for.call(s.tech)
			native = s.tech in natives.get(perf, [])
		var tip := func(): return Tips.chain_step_tip(idx, chain.steps[idx], perf, native, chain.steps.size())
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 4)
		col.add_child(_label(str(i + 1), 13, Color(0.75, 0.7, 0.65)))
		# kỹ thuật: ô lớn màu theo nhóm, góc có icon dụng cụ (+ sao vàng nếu sở trường)
		var tb := _icon_btn(Icons.tech(s.tech), 64, Color(1, 0.85, 0.3) if native else _cat_color(t.cat))
		if perf != "":
			var wi := Icons.rect(Icons.weapon(perf), 20)
			wi.position = Vector2(40, 40)
			tb.add_child(wi)
			if native:
				var si := Icons.rect(Icons.ui("star"), 16)
				si.position = Vector2(2, 2)
				tb.add_child(si)
		_cycle_on(tb, func(d): chain.cycle_tech(idx, d))
		RichTip.attach(tb, tip)
		col.add_child(tb)
		# nguyên liệu (vị)
		var fb := _icon_btn(Icons.flavor(s.flavor) if s.flavor != "" else Icons.ui("plus"), 46,
				Color(DishDB.FLAVORS[s.flavor].color) if s.flavor != "" else Color(0.45, 0.42, 0.42))
		if s.flavor == "":
			fb.modulate.a = 0.6
		fb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_cycle_on(fb, func(d): chain.cycle_flavor(idx, d))
		RichTip.attach(fb, tip)
		col.add_child(fb)
		# món gắn vào bước (✦ = đúng ái lực x1.5)
		var g: Dictionary = build.garnish_at(i) if build else {}
		var gb := _icon_btn(Icons.dish(g.dish.id) if not g.is_empty() else Icons.ui("plus"), 46,
				Color(1, 0.85, 0.3) if (not g.is_empty() and g.aff) else Color(0.45, 0.42, 0.42))
		if g.is_empty():
			gb.modulate.a = 0.6
		gb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		gb.disabled = build == null
		_cycle_on(gb, func(d):
			if build == null:
				return
			var pool: Array = []
			for id in build.order:
				if DishDB.get_dish(id).course == "appetizer":
					pool.append(id)
			chain.cycle_garnish(idx, pool, d))
		RichTip.attach(gb, tip)
		col.add_child(gb)
		row.add_child(col)
		if i < chain.steps.size() - 1:
			var arrow := _label("›", 26, Color(0.6, 0.55, 0.5))
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
	# công thức thất truyền: hàng icon (đã biết = các bước; chưa biết = dấu ?), câu đố trong tooltip
	for c in _recipes_box.get_children():
		c.queue_free()
	var rrow := HBoxContainer.new()
	rrow.alignment = BoxContainer.ALIGNMENT_CENTER
	rrow.add_theme_constant_override(&"separation", 18)
	_recipes_box.add_child(rrow)
	for r in ChainCook.RECIPES:
		var known: bool = chain.discovered.has(r.id)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override(&"panel", UISkin.slot(Color(0.5, 0.9, 0.5) if known else Color(0.55, 0.5, 0.45), 4))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override(&"separation", 1)
		box.add_child(hb)
		if known:
			for st in r.steps:
				var p: PackedStringArray = st.split(":")
				hb.add_child(Icons.rect(Icons.tech(p[0]), 22))
				if p[1] != "":
					hb.add_child(Icons.rect(Icons.flavor(p[1]), 14))
		else:
			for k in r.steps.size():
				var q := Icons.rect(Icons.ui("question"), 22)
				q.modulate.a = 0.7
				hb.add_child(q)
		var rr: Dictionary = r
		RichTip.attach(box, func(): return {"title": rr.name if known else "Lost recipe",
				"rarity": 2 if known else 0, "body": "" if known else "\"%s\"" % rr.riddle})
		rrow.add_child(box)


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
