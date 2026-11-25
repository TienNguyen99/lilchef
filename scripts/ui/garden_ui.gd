extends CanvasLayer
## Vườn & Hộp Cơm (mở ở Bếp, phím G). Trái: 6 ô vườn + túi hạt giống. Phải: nông sản + Hộp Cơm + thực đơn.
## Trồng: bấm một hạt rồi bấm ô trống. Cây lớn sau mỗi chuyến thám hiểm, 2 nấc là chín -> bấm để thu.
## Nấu: bấm hạng đĩa ở một món -> món vào Hộp Cơm, mở ra ngay đầu chuyến sau. Bấm món trong hộp để trả lại.

signal closed

var _sel_seed := ""
var _plots: GridContainer
var _seeds: HBoxContainer
var _produce: Label
var _bento: VBoxContainer
var _menu: VBoxContainer
var _hint: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	GameState.garden_changed.connect(_refresh)


func open() -> void:
	visible = true
	get_tree().paused = true
	_refresh()


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or (event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_G):
		close()
		get_viewport().set_input_as_handled()


func _lbl(text: String, size := 16, col := Color(0.95, 0.9, 0.82)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _btn(text: String, cb: Callable, size := 14) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(&"panel", UISkin.panel(18))
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.custom_minimum_size = Vector2(1240, 700)
	pc.position = -pc.custom_minimum_size / 2.0
	pc.anchor_left = 0.5
	pc.anchor_top = 0.5
	add_child(pc)
	var root := VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 10)
	pc.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	var title := _lbl("KITCHEN GARDEN  &  BENTO", 26, Color(1, 0.85, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(_btn("Close [G]", close, 16))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 24)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)
	# --- trái: vườn
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 470
	left.add_theme_constant_override(&"separation", 8)
	cols.add_child(left)
	left.add_child(_lbl("GARDEN", 20, Color(0.7, 1.0, 0.55)))
	left.add_child(_lbl("Plants grow one stage per expedition, ripe after 2. Neighbours whose flavors pair on the Flavor Wheel may cross-breed into a rare HYBRID: bigger harvest + a Star for Golden Plates.", 13, Color(0.8, 0.8, 0.75)))
	_plots = GridContainer.new()
	_plots.columns = GameState.GARDEN_COLS
	_plots.add_theme_constant_override(&"h_separation", 8)
	_plots.add_theme_constant_override(&"v_separation", 8)
	left.add_child(_plots)
	left.add_child(_lbl("SEED BAG  (pick one, then click an empty plot)", 15, Color(0.9, 0.85, 0.7)))
	_seeds = HBoxContainer.new()
	_seeds.add_theme_constant_override(&"separation", 6)
	left.add_child(_seeds)
	_hint = _lbl("", 14, Color(1, 0.8, 0.5))
	left.add_child(_hint)
	# --- phải: hộp cơm
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 8)
	cols.add_child(right)
	right.add_child(_lbl("BENTO  (opens at the start of your next expedition)", 20, Color(1, 0.75, 0.5)))
	_produce = _lbl("", 15)
	right.add_child(_produce)
	_bento = VBoxContainer.new()
	right.add_child(_bento)
	right.add_child(_lbl("MENU  (cost = produce of the dish's flavor; better plates cost more)", 15, Color(0.9, 0.85, 0.7)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	_menu = VBoxContainer.new()
	_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu.add_theme_constant_override(&"separation", 4)
	sc.add_child(_menu)


func _fname(f: String) -> String:
	if f == "star":
		return "Star"
	return String(DishDB.FLAVORS[f].name) if DishDB.FLAVORS.has(f) else f


func _fcol(f: String) -> Color:
	if f == "star":
		return Color(1, 0.85, 0.3)
	return DishDB.FLAVORS[f].color if DishDB.FLAVORS.has(f) else Color.WHITE


func _clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()


func _refresh() -> void:
	if not visible:
		return
	var g: Array = GameState._gdn()
	_clear(_plots)
	for i in g.size():
		var p: Dictionary = g[i]
		var b: Button
		if p.is_empty():
			b = _btn("Empty plot" + ("\n[plant %s]" % _fname(_sel_seed) if _sel_seed != "" else ""), _on_plot.bind(i))
		elif int(p.g) >= GameState.RIPE:
			var nm := _fname(p.f)
			if p.h != "":
				nm = "%s HYBRID" % DishDB.fusion(p.h).name
			b = _btn("%s\nRIPE! harvest" % nm, _on_plot.bind(i))
			b.add_theme_color_override(&"font_color", Color(1, 0.9, 0.4) if p.h != "" else Color(0.7, 1, 0.55))
		else:
			b = _btn("%s\ngrowing %d/%d" % [_fname(p.f), int(p.g), GameState.RIPE], _on_plot.bind(i))
			b.add_theme_color_override(&"font_color", _fcol(p.f))
		b.custom_minimum_size = Vector2(148, 86)
		_plots.add_child(b)
	_clear(_seeds)
	var s: Dictionary = GameState.meta.get("seeds", {})
	var any := false
	for f in DishDB.WHEEL:
		var n := int(s.get(f, 0))
		if n <= 0:
			continue
		any = true
		var b := _btn("%s x%d" % [_fname(f), n], _on_seed.bind(f))
		b.add_theme_color_override(&"font_color", _fcol(f))
		if f == _sel_seed:
			b.add_theme_stylebox_override(&"normal", UISkin.slot(_fcol(f)))
		_seeds.add_child(b)
	if not any:
		_seeds.add_child(_lbl("No seeds yet. Elites and bosses drop them on expeditions.", 13, Color(0.7, 0.7, 0.7)))
	# nông sản
	var pr: Dictionary = GameState.meta.get("produce", {})
	var parts: PackedStringArray = []
	for k in pr:
		if int(pr[k]) > 0:
			parts.append("%s %d" % [_fname(k), int(pr[k])])
	_produce.text = "Produce: " + (", ".join(parts) if parts.size() > 0 else "none - harvest the garden first")
	# hộp cơm
	_clear(_bento)
	var bt: Array = GameState.meta.get("bento", [])
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	_bento.add_child(row)
	for i in GameState.bento_slots():
		var b: Button
		if i < bt.size():
			var d := DishDB.get_dish(String(bt[i].id))
			b = _btn("%s\n%s  (click: return)" % [d.name, DishDB.PLATES[int(bt[i].plate)].name], GameState.uncook_bento.bind(i), 13)
			b.add_theme_color_override(&"font_color", DishDB.PLATES[int(bt[i].plate)].color)
		else:
			b = _btn("empty slot", func(): pass, 13)
			b.disabled = true
		b.custom_minimum_size = Vector2(170, 56)
		row.add_child(b)
	# thực đơn
	_clear(_menu)
	var full := bt.size() >= GameState.bento_slots()
	var have := {}
	for e in bt:
		have[e.id] = true
	for d in DishDB.DISHES:
		var r := HBoxContainer.new()
		r.add_theme_constant_override(&"separation", 6)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head := _lbl("%s  ·  %s%s" % [d.name, String(d.course).capitalize(),
				("  ·  " + _fname(d.flavor)) if d.flavor != "" else ""], 15, _fcol(d.flavor) if d.flavor != "" else Color(0.95, 0.9, 0.82))
		info.add_child(head)
		info.add_child(_lbl(Icons.strip(DishDB.text(d, 0, RunBuild.scaled(d, float(d.lv[0]), 1.0))), 12, Color(0.78, 0.76, 0.7)))
		r.add_child(info)
		for pl in DishDB.PLATES.size():
			var cost := GameState.bento_cost(d, pl)
			var need := 2 + int(GameState.PLATE_EXTRA[pl])
			var label := "%s\n%d%s" % [String(DishDB.PLATES[pl].name).replace(" Plate", ""), need, " +Star" if pl == 3 else ""]
			var b := _btn(label, _on_cook.bind(d, pl), 12)
			b.custom_minimum_size = Vector2(78, 44)
			b.add_theme_color_override(&"font_color", DishDB.PLATES[pl].color)
			b.disabled = full or have.has(d.id) or cost.is_empty()
			r.add_child(b)
		_menu.add_child(r)


func _on_seed(f: String) -> void:
	_sel_seed = "" if _sel_seed == f else f
	_hint.text = ("Click an empty plot to plant %s." % _fname(f)) if _sel_seed != "" else ""
	_refresh()


func _on_plot(i: int) -> void:
	var p: Dictionary = GameState._gdn()[i]
	if p.is_empty():
		if _sel_seed == "":
			_hint.text = "Pick a seed from the bag first."
			return
		if GameState.plant(i, _sel_seed):
			Sfx.play(&"tech_season", -4.0, 0.9, 0.05, 0.5)
			if int(GameState.meta.seeds.get(_sel_seed, 0)) <= 0:
				_sel_seed = ""
			var near: PackedStringArray = []
			for j in GameState.garden_neighbors(i):
				var q: Dictionary = GameState._gdn()[j]
				if not q.is_empty() and GameState.fusion_of(p.get("f", GameState._gdn()[i].f), q.f) != "":
					near.append(DishDB.fusion(GameState.fusion_of(GameState._gdn()[i].f, q.f)).name)
			_hint.text = ("Planted! Cross-breed chance with neighbours: " + ", ".join(near)) if near.size() > 0 else "Planted! Put a pairing flavor next to it to try for a hybrid."
	elif int(p.g) >= GameState.RIPE:
		var got := GameState.harvest(i)
		var parts: PackedStringArray = []
		for k in got:
			parts.append("+%d %s" % [int(got[k]), _fname(k)])
		_hint.text = "Harvested: " + ", ".join(parts)
		Sfx.play(&"chain_done", -6.0, 1.1, 0.0, 1.0)
	else:
		_hint.text = "Still growing. Go on an expedition to let it grow."


func _on_cook(d: Dictionary, plate: int) -> void:
	if GameState.cook_bento(d, plate):
		Sfx.play(&"tech_pan", -4.0, 1.0, 0.06, 0.6)
		_hint.text = "%s packed into the bento (%s)." % [d.name, DishDB.PLATES[plate].name]
