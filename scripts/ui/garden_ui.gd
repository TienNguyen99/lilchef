extends CanvasLayer
## Vườn & Hộp Cơm (mở ở Bếp, phím G). Trái: 6 ô vườn + túi hạt giống. Phải: nông sản + Hộp Cơm + thực đơn.
## Trồng: bấm một hạt rồi bấm ô trống. Cây lớn sau mỗi chuyến thám hiểm, 2 nấc là chín -> bấm để thu.
## Nấu: bấm hạng đĩa ở một món -> món vào Hộp Cơm, mở ra ngay đầu chuyến sau. Bấm món trong hộp để trả lại.
## Giao diện ít chữ: toàn ô icon, chi tiết nằm trong tooltip khi rê chuột.

signal closed

var _sel_seed := ""
var _plots: GridContainer
var _seeds: HBoxContainer
var _ranch: HBoxContainer
var _produce_row: HBoxContainer
var _bento: VBoxContainer
var _menu: VBoxContainer
var _hint_row: HBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	GameState.garden_changed.connect(_refresh)


func open() -> void:
	visible = true
	get_tree().paused = true
	_clear(_hint_row)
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
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Ô icon bấm được, viền màu `tint`; badge = chữ nhỏ góc dưới phải (x3, 1/2, ★...)
func _tile(tex: Texture2D, sz: int, tint: Color, cb: Callable, badge := "", dim := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(sz, sz)
	b.icon = tex
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override(&"normal", UISkin.slot(tint, 10))
	b.add_theme_stylebox_override(&"hover", UISkin.slot(tint.lerp(Color.WHITE, 0.45), 10))
	b.add_theme_stylebox_override(&"pressed", UISkin.slot(tint.lerp(Color.WHITE, 0.7), 10))
	b.add_theme_stylebox_override(&"disabled", UISkin.slot(tint.darkened(0.5), 10))
	b.pressed.connect(cb)
	if dim:
		b.modulate = Color(1, 1, 1, 0.45)
	if badge != "":
		var l := _lbl(badge, 14, Color.WHITE)
		l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_right = -5
		l.offset_bottom = -2
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	return b


## Nút hạng đĩa: ô màu đĩa + số nông sản cần
func _plate_btn(d: Dictionary, pl: int, disabled: bool) -> Button:
	var need := 2 + int(GameState.PLATE_EXTRA[pl])
	var col: Color = DishDB.PLATES[pl].color
	var b := Button.new()
	b.text = str(need) + ("★" if pl == 3 else "")
	b.add_theme_font_size_override(&"font_size", UISkin.fs(13))
	b.custom_minimum_size = Vector2(44, 38)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override(&"normal", UISkin.slot(col, 4))
	b.add_theme_stylebox_override(&"hover", UISkin.slot(col.lerp(Color.WHITE, 0.4), 4))
	b.add_theme_stylebox_override(&"pressed", UISkin.slot(col.lerp(Color.WHITE, 0.7), 4))
	b.add_theme_stylebox_override(&"disabled", UISkin.slot(col.darkened(0.6), 4))
	b.disabled = disabled
	b.pressed.connect(_on_cook.bind(d, pl))
	var pn: String = DishDB.PLATES[pl].name
	RichTip.attach(b, func(): return {"title": pn, "body": "%d produce%s" % [need, " + 1 Star" if pl == 3 else ""]})
	return b


func _ftex(f: String) -> Texture2D:
	return Icons.ui("star") if f == "star" else Icons.flavor(GameState.seed_flavor(f))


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
	root.add_theme_constant_override(&"separation", 12)
	pc.add_child(root)
	root.add_child(UISkin.title("GARDEN  ·  BENTO"))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 28)
	root.add_child(cols)
	# --- trái: vườn + túi hạt
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 12)
	cols.add_child(left)
	_plots = GridContainer.new()
	_plots.columns = GameState.GARDEN_COLS
	_plots.add_theme_constant_override(&"h_separation", 8)
	_plots.add_theme_constant_override(&"v_separation", 8)
	left.add_child(_plots)
	_seeds = HBoxContainer.new()
	_seeds.add_theme_constant_override(&"separation", 6)
	left.add_child(_seeds)
	left.add_child(_lbl("RANCH", 14, Color(0.7, 0.8, 0.95)))
	_ranch = HBoxContainer.new()
	_ranch.add_theme_constant_override(&"separation", 6)
	left.add_child(_ranch)
	# --- phải: nông sản, hộp cơm, thực đơn
	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 10)
	cols.add_child(right)
	_produce_row = HBoxContainer.new()
	_produce_row.add_theme_constant_override(&"separation", 6)
	_produce_row.custom_minimum_size.y = 32
	right.add_child(_produce_row)
	_bento = VBoxContainer.new()
	right.add_child(_bento)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 360)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	_menu = VBoxContainer.new()
	sc.add_child(_menu)
	_hint_row = HBoxContainer.new()
	_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint_row.add_theme_constant_override(&"separation", 6)
	_hint_row.custom_minimum_size.y = 34
	root.add_child(_hint_row)
	root.add_child(_lbl("G", 12, Color(0.7, 0.65, 0.6)))


## Dòng phản hồi nhỏ: vài icon + vài ký tự
func _hint(icons: Array, text := "", col := Color(1, 0.85, 0.5)) -> void:
	_clear(_hint_row)
	for t in icons:
		_hint_row.add_child(Icons.rect(t, 28))
	if text != "":
		_hint_row.add_child(_lbl(text, 16, col))


func _fname(f: String) -> String:
	if f == "star":
		return "Star"
	return String(DishDB.FLAVORS[f].name) if DishDB.FLAVORS.has(f) else f


func _fcol(f: String) -> Color:
	f = GameState.seed_flavor(f)
	if f == "star":
		return Color(1, 0.85, 0.3)
	return DishDB.FLAVORS[f].color if DishDB.FLAVORS.has(f) else Color.WHITE


func _clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()


func _refresh() -> void:
	if not visible:
		return
	_refresh_plots()
	_refresh_seeds()
	_refresh_ranch()
	_refresh_produce()
	var bt: Array = GameState.meta.get("bento", [])
	_refresh_bento(bt)
	_refresh_menu(bt)


func _refresh_plots() -> void:
	var g: Array = GameState._gdn()
	_clear(_plots)
	for i in g.size():
		var p: Dictionary = g[i]
		var b: Button
		var tip := {}
		if p.is_empty():
			if _sel_seed != "":
				b = _tile(_ftex(_sel_seed), 96, _fcol(_sel_seed), _on_plot.bind(i), "", true)
			else:
				b = _tile(Icons.ui("plus"), 96, Color(0.45, 0.4, 0.35), _on_plot.bind(i), "", true)
			tip = {"title": "Empty plot", "body": "Pick a seed, then click here."}
		elif int(p.g) >= GameState.RIPE:
			var hy: bool = p.h != ""
			b = _tile(_ftex(p.f), 96, Color(1, 0.85, 0.3) if hy else Color(0.6, 1.0, 0.5), _on_plot.bind(i), "★" if hy else "✓")
			if hy:
				var fu := DishDB.fusion(p.h)
				var t2 := Icons.rect(Icons.flavor(fu.b if fu.a == p.f else fu.a), 34)
				t2.position = Vector2(6, 6)
				b.add_child(t2)
			tip = {"title": ("%s HYBRID" % DishDB.fusion(p.h).name) if hy else _fname(p.f),
					"rarity": 3 if hy else 1, "body": "Ripe. Click to harvest."}
		else:
			# đang lớn: icon nhỏ hơn + tiến độ
			b = _tile(_ftex(p.f), 96, _fcol(p.f).darkened(0.35), _on_plot.bind(i), "%d/%d" % [int(p.g), GameState.RIPE])
			b.expand_icon = false
			tip = {"title": _fname(p.f), "body": "Grows one stage per expedition (ripe at %d).\nPairing neighbours may cross-breed into a HYBRID." % GameState.RIPE}
		var tt: Dictionary = tip
		RichTip.attach(b, func(): return tt)
		_plots.add_child(b)


func _refresh_seeds() -> void:
	_clear(_seeds)
	var s: Dictionary = GameState.meta.get("seeds", {})
	for q in [2, 1, 0]:
		for fl in DishDB.WHEEL:
			var f := GameState.seed_key(fl, q)
			var n := int(s.get(f, 0))
			if n <= 0:
				continue
			var sel: bool = f == _sel_seed
			var tint: Color = GameState.SEED_Q[q].color if q > 0 else _fcol(f).darkened(0.35)
			var b := _tile(_ftex(f), 56 if sel else 50, Color.WHITE if sel else tint, _on_seed.bind(f), "x%d" % n)
			var fn := ("%s %s" % [GameState.SEED_Q[q].name, _fname(fl)]).strip_edges()
			var body := "Click, then click an empty plot."
			if q > 0:
				body = "Harvest +%d%s.\n" % [q, " and a Star" if q == 2 else ", 50% Star"] + body
			RichTip.attach(b, func(): return {"title": "%s seed" % fn, "rarity": q + 1, "body": body})
			_seeds.add_child(b)
	if _seeds.get_child_count() == 0:
		var q := Icons.rect(Icons.ui("question"), 40)
		q.modulate.a = 0.5
		q.mouse_filter = Control.MOUSE_FILTER_STOP
		RichTip.attach(q, func(): return {"title": "No seeds", "body": "Elites and bosses drop seeds on expeditions."})
		_seeds.add_child(q)


## Chuồng nuôi: con đang nuôi + ô mua (giá xu)
func _refresh_ranch() -> void:
	_clear(_ranch)
	var r := GameState.ranch()
	for id in r:
		var a: Dictionary = GameState.ANIMALS[id]
		var b := _tile(GameState.animal_tex(id), 56, _fcol(a.flavor).darkened(0.3), func(): pass)
		var tt := {"title": a.name, "body": "Every expedition: +2 %s (%s), sometimes a Star." % [_fname(a.flavor), a.item]}
		RichTip.attach(b, func(): return tt)
		_ranch.add_child(b)
	if r.size() >= GameState.RANCH_MAX:
		return
	for id in GameState.ANIMALS:
		var a: Dictionary = GameState.ANIMALS[id]
		var can := int(GameState.meta.coins) >= int(a.cost)
		var b := _tile(GameState.animal_tex(id), 48, Color(0.4, 0.46, 0.58), _on_buy.bind(id), str(a.cost), true)
		if not can:
			b.disabled = true
		var tt := {"title": "Buy %s · %d coins" % [a.name, a.cost], "body": "Every expedition: +2 %s (%s), sometimes a Star." % [_fname(a.flavor), a.item]}
		RichTip.attach(b, func(): return tt)
		_ranch.add_child(b)


func _on_buy(id: String) -> void:
	if GameState.buy_animal(id):
		Sfx.play(&"chain_done", -6.0, 1.2, 0.0, 1.0)
		_hint([GameState.animal_tex(id)], "+1", Color(0.7, 1, 0.55))
	else:
		_hint([Icons.ui("coin")], "x", Color(1, 0.5, 0.4))


func _refresh_produce() -> void:
	_clear(_produce_row)
	var pr: Dictionary = GameState.meta.get("produce", {})
	for k in pr:
		if int(pr[k]) <= 0:
			continue
		var ic := Icons.rect(_ftex(k), 30)
		ic.mouse_filter = Control.MOUSE_FILTER_STOP
		var nm := _fname(k)
		RichTip.attach(ic, func(): return {"title": "%s produce" % nm, "body": "Spent to cook bento dishes of this flavor."})
		_produce_row.add_child(ic)
		_produce_row.add_child(_lbl(str(int(pr[k])), 18, _fcol(k)))


func _refresh_bento(bt: Array) -> void:
	_clear(_bento)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	_bento.add_child(row)
	var cl := Icons.rect(Icons.ui("cloche"), 40)
	cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cl)
	for i in GameState.bento_slots():
		var b: Button
		if i < bt.size():
			var d := DishDB.get_dish(String(bt[i].id))
			var pl: Dictionary = DishDB.PLATES[int(bt[i].plate)]
			b = _tile(Icons.dish(d.id), 64, pl.color, GameState.uncook_bento.bind(i))
			var dn: String = d.name
			var pn: String = pl.name
			RichTip.attach(b, func(): return {"title": dn, "body": "%s\nClick to unpack." % pn})
		else:
			b = _tile(Icons.ui("plus"), 64, Color(0.45, 0.4, 0.35), func(): pass, "", true)
			RichTip.attach(b, func(): return {"title": "Bento slot", "body": "Cook a dish below. It opens at the start of the next expedition."})
		row.add_child(b)


## Thực đơn: lưới 2 cột, mỗi món = icon món + icon vị + 4 nút hạng đĩa (số = nông sản cần)
func _refresh_menu(bt: Array) -> void:
	_clear(_menu)
	var full := bt.size() >= GameState.bento_slots()
	var have := {}
	for e in bt:
		have[e.id] = true
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 22)
	grid.add_theme_constant_override(&"v_separation", 6)
	_menu.add_child(grid)
	for d in DishDB.DISHES:
		var r := HBoxContainer.new()
		r.add_theme_constant_override(&"separation", 4)
		var di := Icons.rect(Icons.dish(d.id), 44)
		di.mouse_filter = Control.MOUSE_FILTER_STOP
		var dd: Dictionary = d
		RichTip.attach(di, func(): return {"title": dd.name, "icon": Icons.dish(dd.id),
				"body": "%s%s\n%s" % [String(dd.course).capitalize(), ("  ·  " + _fname(dd.flavor)) if dd.flavor != "" else "",
				Tips.colorize(Icons.strip(DishDB.text(dd, 0, RunBuild.scaled(dd, float(dd.lv[0]), 1.0))))]})
		r.add_child(di)
		var fi := Icons.rect(Icons.flavor(d.flavor) if d.flavor != "" else null, 18)
		fi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(fi)
		for pl in DishDB.PLATES.size():
			r.add_child(_plate_btn(d, pl, full or have.has(d.id) or GameState.bento_cost(d, pl).is_empty()))
		grid.add_child(r)


func _on_seed(f: String) -> void:
	_sel_seed = "" if _sel_seed == f else f
	_refresh()


func _on_plot(i: int) -> void:
	var p: Dictionary = GameState._gdn()[i]
	if p.is_empty():
		if _sel_seed == "":
			_hint([Icons.ui("question")])
			return
		var f := _sel_seed
		if GameState.plant(i, f):
			Sfx.play(&"tech_season", -4.0, 0.9, 0.05, 0.5)
			var fv := GameState.seed_flavor(f)
			if int(GameState.meta.seeds.get(f, 0)) <= 0:
				_sel_seed = ""
			# cây kề nhau ghép được -> hiện icon hai vị có thể lai
			var icons: Array = [_ftex(f)]
			for j in GameState.garden_neighbors(i):
				var q: Dictionary = GameState._gdn()[j]
				if not q.is_empty() and GameState.fusion_of(fv, q.f) != "":
					icons.append(Icons.ui("plus"))
					icons.append(_ftex(q.f))
			_hint(icons)
	elif int(p.g) >= GameState.RIPE:
		var got := GameState.harvest(i)
		var icons: Array = []
		var tot := 0
		for k in got:
			icons.append(_ftex(k))
			tot += int(got[k])
		_hint(icons, "+%d" % tot, Color(0.7, 1, 0.55))
		Sfx.play(&"chain_done", -6.0, 1.1, 0.0, 1.0)
	else:
		_hint([_ftex(p.f)], "%d/%d" % [int(p.g), GameState.RIPE])


func _on_cook(d: Dictionary, plate: int) -> void:
	if GameState.cook_bento(d, plate):
		Sfx.play(&"tech_pan", -4.0, 1.0, 0.06, 0.6)
		_hint([Icons.ui("cloche"), Icons.dish(d.id)], "", DishDB.PLATES[plate].color)
