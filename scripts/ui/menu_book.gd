extends CanvasLayer
## Sổ Menu: cuốn sách hai trang. Mở bằng [B] hoặc bấm dòng Menu trên HUD.
## Lật trang: A/D, ←/→, bấm góc trang, hoặc bấm ruy băng (Menu · 4 nhánh vai trò · Bản đồ).
## Lật = trang phải co về gáy, trang mới bung ra phía bên kia (đổi tỉ lệ ngang quanh gáy + tối dần).
## Dữ liệu: MenuBookData.

const PAGE := Vector2(500, 600)
const EDGE := 26.0
const INK := Color(0.15, 0.2, 0.29)
const INK_SOFT := Color(0.36, 0.44, 0.55)
const FLIP_T := 0.19

var _root: Control
var _book: Control
var _left: Panel
var _right: Panel
var _spread := 0
var _busy := false
var _spreads: Array = []
var _ribbons: Array = []
var _sel := {}   # trang đôi -> id món đang xem
const SVG := "res://assets/ui/svg/"
const GOOD := Color(0.24, 0.42, 0.14)
const BAD := Color(0.6, 0.16, 0.1)
const COURSE_NAME := {"appetizer": "Appetizer", "main": "Main course", "drink": "Drink", "dessert": "Dessert"}
const COURSE_RULE := {
	"appetizer": "4 slots · x1.5 on its technique step",
	"main": "2 slots · changes your chop",
	"drink": "1 slot · fires on a timer",
	"dessert": "No slot limit",
}
const TECH_NAME := {"cook": "Cook", "prep": "Prep", "season": "Season", "plate": "Plate"}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_spreads = [{"kind": "menu"}]
	# thực đơn riêng của từng nhân vật, rồi các món bếp nào cũng nấu
	for r in MenuBookData.ROLE_ORDER:
		_spreads.append({"kind": "dishes", "role": r})
	_spreads.append({"kind": "dishes", "courses": ["main", "drink"], "title": "MAINS & DRINKS"})
	_spreads.append({"kind": "dishes", "courses": ["dessert"], "title": "DESSERTS"})
	for r in MenuBookData.ROLE_ORDER:
		_spreads.append({"kind": "role", "id": r})
	for i in MenuBookData.CHAPTERS.size():
		_spreads.append({"kind": "chapter", "i": i})
	_build()
	# thử: --book=N mở sách ở trang đôi N; --book-taste đánh dấu vài món đã nếm
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--book="):
			var n := int(arg.trim_prefix("--book="))
			if "--book-taste" in OS.get_cmdline_user_args():
				for k in 4:
					MenuBookData.mark_tasted(DishDB.DISHES[k * 3].id, k % 3)
			get_tree().create_timer(1.0).timeout.connect(func():
				_spread = n
				open())
			# --book-flip=S: lật sang trang sau ở giây S (chụp giữa lúc lật)
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--book-flip="):
					var tm := Timer.new()
					tm.wait_time = float(a2.trim_prefix("--book-flip="))
					tm.autostart = true
					tm.timeout.connect(func(): flip_to(_spread + 1 if _spread < 3 else 1))
					add_child(tm)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	_set_pages(_spread)
	_busy = true
	_book.scale = Vector2(0.92, 0.92)
	_book.modulate.a = 0.0
	# bìa trước đậy trang phải rồi lật mở về gáy; trang trái bung ra sau
	var cover := Panel.new()
	cover.add_theme_stylebox_override(&"panel", _svg_box("book_front"))
	cover.position = _right.position - Vector2(0, EDGE)
	cover.size = PAGE + Vector2(EDGE, EDGE * 2)
	var ttl := _ink("GRAND MENU", 30, Color(0.98, 0.85, 0.5))
	ttl.add_theme_color_override(&"font_outline_color", Color(0.06, 0.08, 0.12))
	ttl.add_theme_constant_override(&"outline_size", 6)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.position = Vector2(11, cover.size.y * 0.74 + 8)
	ttl.size = Vector2(cover.size.x, 44)
	cover.add_child(ttl)
	cover.pivot_offset = Vector2(0, cover.size.y / 2)
	_book.add_child(cover)
	_left.scale.x = 0.0
	var tw := create_tween()
	tw.tween_property(_book, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_book, "modulate:a", 1.0, 0.12)
	tw.tween_property(cover, "scale:x", 0.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(cover, "modulate", Color(0.5, 0.5, 0.5), 0.2)
	tw.tween_property(_left, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		cover.queue_free()
		_busy = false)


func close() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.tween_property(_book, "scale", Vector2(0.94, 0.94), 0.1)
	tw.parallel().tween_property(_book, "modulate:a", 0.0, 0.1)
	tw.tween_callback(func():
		visible = false
		_busy = false
		get_tree().paused = false)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode
	if k == KEY_B:
		var fr := get_tree().get_first_node_in_group(&"floor_run")
		if fr and int(fr.get(&"zone")) >= 0 and not visible:
			return   # trong chuyến: B mở Nhật Ký (FloorRun); Sổ Menu mở bằng dòng Menu
		toggle()
	elif not visible:
		return
	elif k == KEY_ESCAPE:
		close()
	elif k in [KEY_D, KEY_RIGHT, KEY_E]:
		flip_to(_spread + 1)
	elif k in [KEY_A, KEY_LEFT, KEY_Q]:
		flip_to(_spread - 1)
	else:
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ dựng sách
func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close())
	_root.add_child(dim)

	_book = Control.new()
	var bs := PAGE * Vector2(2, 1) + Vector2(EDGE * 2, EDGE * 2)
	_book.set_anchors_preset(Control.PRESET_CENTER)
	_book.offset_left = -bs.x / 2
	_book.offset_right = bs.x / 2
	_book.offset_top = -bs.y / 2 + 16
	_book.offset_bottom = bs.y / 2 + 16
	_book.pivot_offset = bs / 2
	_root.add_child(_book)

	var cover := Panel.new()
	cover.add_theme_stylebox_override(&"panel", _svg_box("book_back"))
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.add_child(cover)

	_left = _page_panel(false)
	_left.position = Vector2(EDGE, EDGE)
	_left.pivot_offset = Vector2(PAGE.x, 0)
	_book.add_child(_left)
	_right = _page_panel(true)
	_right.position = Vector2(EDGE + PAGE.x, EDGE)
	_book.add_child(_right)

	# ruy băng đánh dấu: Menu, 4 nhánh vai trò, Bản đồ — treo ở mép trên
	var marks: Array = [[0, Icons.ui("star"), Color(1.0, 0.82, 0.4)]]
	for i in MenuBookData.ROLE_ORDER.size():
		var r: Dictionary = MenuBookData.ROLES[MenuBookData.ROLE_ORDER[i]]
		marks.append([1 + i, Icons.flavor(r.flavor), r.color])
	marks.append([1 + MenuBookData.ROLE_ORDER.size(), Icons.dish("flan"), Color(0.8, 0.85, 0.91)])
	for k in _spreads.size():
		if _spreads[k].kind == "chapter":
			marks.append([k, Icons.ui("crown"), Color(0.6, 0.45, 0.95)])
			break
	for j in marks.size():
		var rb := _Ribbon.new()
		rb.color = marks[j][2]
		rb.icon = marks[j][1]
		rb.position = Vector2(EDGE + PAGE.x + 40 + j * 46, -30)
		rb.size = Vector2(36, 70)
		var target: int = marks[j][0]
		rb.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				flip_to(target))
		_book.add_child(rb)
		_ribbons.append([rb, target])

	# góc trang gấp: bấm để lật
	for fwd in [false, true]:
		var c := _Corner.new()
		c.forward = fwd
		c.size = Vector2(40, 40)
		c.position = Vector2(EDGE + PAGE.x * 2 - 40, EDGE + PAGE.y - 40) if fwd else Vector2(EDGE, EDGE + PAGE.y - 40)
		c.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				flip_to(_spread + (1 if fwd else -1)))
		_book.add_child(c)


func _page_panel(right: bool) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override(&"panel", _svg_box("book_page_r" if right else "book_page_l"))
	p.size = PAGE
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


func _put(page: Panel, content: Control) -> void:
	for c in page.get_children():
		c.queue_free()
	page.add_child(content)


func _set_pages(i: int) -> void:
	_spread = i
	_put(_left, _content(i, false))
	_put(_right, _content(i, true))
	_mark_ribbons()


func _mark_ribbons() -> void:
	for pair in _ribbons:
		var rb: _Ribbon = pair[0]
		var t: int = pair[1]
		var nxt := t + 1
		for q in _ribbons:
			if q[1] > t:
				nxt = q[1]
				break
		rb.active = _spread >= t and (_spread < nxt or pair == _ribbons.back())
		rb.queue_redraw()


# ------------------------------------------------------------------ lật trang
func flip_to(to: int) -> void:
	if _busy or to == _spread or to < 0 or to >= _spreads.size():
		return
	_busy = true
	var fwd := to > _spread
	# Lật thật: trang cũ cuộn lên từ mép ngoài vào gáy (shader page_curl), rồi trang mới hạ xuống từ gáy ra.
	# Mỗi trang bọc trong CanvasGroup để shader đọc được ảnh của cả trang.
	var src := _right if fwd else _left      # trang bị lật đi
	var dst := _left if fwd else _right      # trang nhận nội dung mới ở mặt kia
	var leaving := _curl_group(_page_panel(fwd), src.position, not fwd)
	for c in src.get_children():
		c.reparent(leaving.get_child(0), false)
	_put(src, _content(to, fwd))             # dưới tờ đang lật đã là trang mới
	var arriving := _curl_group(_page_panel(not fwd), dst.position, fwd)
	arriving.get_child(0).add_child(_content(to, not fwd))
	(arriving.material as ShaderMaterial).set_shader_parameter(&"fold", 0.0)
	arriving.visible = false
	Sfx.play(&"page_flip", -6.0, randf_range(0.95, 1.08))
	var lm := leaving.material as ShaderMaterial
	var am := arriving.material as ShaderMaterial
	var tw := create_tween()
	tw.tween_method(func(v: float): lm.set_shader_parameter(&"fold", v), 1.0, -0.15, FLIP_T * 1.4) 			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): arriving.visible = true)
	tw.tween_method(func(v: float): am.set_shader_parameter(&"fold", v), -0.15, 1.2, FLIP_T * 1.4) 			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		for c in dst.get_children():
			c.queue_free()
		for c in arriving.get_child(0).get_children():
			c.reparent(dst, false)
		leaving.queue_free()
		arriving.queue_free()
		_spread = to
		_mark_ribbons()
		_busy = false)


## Bọc một trang trong CanvasGroup có shader lật trang. spine_right: gáy nằm bên phải trang này.
func _curl_group(page: Panel, at: Vector2, spine_right: bool) -> CanvasGroup:
	var g := CanvasGroup.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/page_curl.gdshader")
	m.set_shader_parameter(&"page_size", PAGE)
	m.set_shader_parameter(&"spine_right", spine_right)
	m.set_shader_parameter(&"fold", 1.0)
	g.material = m
	g.position = at
	page.position = Vector2.ZERO
	g.add_child(page)
	_book.add_child(g)
	return g


# ------------------------------------------------------------------ nội dung trang
func _content(i: int, right: bool) -> Control:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 34)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	m.add_child(v)
	var sp: Dictionary = _spreads[i]
	match sp.kind:
		"menu":
			_page_rank(v) if not right else _page_roles(v)
		"role":
			_page_role(v, sp.id) if not right else _page_ladder(v, sp.id)
		"chapter":
			_page_region(v, sp.i) if not right else _page_recipes(v, sp.i)
		"dishes":
			_page_dish_list(v, i) if not right else _page_dish_detail(v, i)
	var foot := _ink("%d" % (i * 2 + (2 if right else 1)), 13, INK_SOFT)
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(foot)
	return m


func _page_rank(v: VBoxContainer) -> void:
	v.add_child(_center(UISkin.title("MY MENU", 18)))
	v.add_child(_ink("The Thousand-Flavor Menu was swallowed by the Hollow Gourmand. Its pages became monsters. Win them back, one dish at a time.", 15, INK_SOFT, true))
	var found := MenuBookData.found_count()
	var total := MenuBookData.total_recipes()
	var ri := MenuBookData.rank_index(found)
	var rk: Dictionary = MenuBookData.RANKS[ri]
	v.add_child(_gap(6))
	v.add_child(_ink(rk.name, 26, INK))
	v.add_child(_ink("%d / %d recipes found" % [found, total], 15, INK_SOFT))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.add_theme_stylebox_override(&"background", UISkin.bar_bg())
	bar.add_theme_stylebox_override(&"fill", UISkin.bar_fill(Color(0.95, 0.7, 0.3)))
	var nxt: Dictionary = MenuBookData.RANKS[mini(ri + 1, MenuBookData.RANKS.size() - 1)]
	var lo := float(rk.need)
	var hi := float(nxt.need) if ri + 1 < MenuBookData.RANKS.size() else float(total)
	bar.max_value = maxf(hi - lo, 1.0)
	bar.value = float(found) - lo
	v.add_child(bar)
	if ri + 1 < MenuBookData.RANKS.size():
		v.add_child(_ink("Next: %s at %d" % [nxt.name, nxt.need], 14, INK_SOFT))
	v.add_child(_gap(8))
	v.add_child(_row(Icons.ui("star"), "Rare plate luck  +%d%%" % int(rk.luck)))
	v.add_child(_row(Icons.flavor("boom"), "Risky dishes unlocked  %d" % int(rk.risky)))
	v.add_child(_gap(4))
	v.add_child(_ink("Prime ingredients", 18, INK))
	v.add_child(_ink("Elites and bosses drop them. Drag one out of your bag to give a teammate.", 13, INK_SOFT, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 14)
	for rid in MenuBookData.ROLE_ORDER:
		var pr: Dictionary = MenuBookData.PRIMES[rid]
		grid.add_child(_row(MenuBookData.prime_tex(rid), "%s ×%d" % [pr.name, MenuBookData.prime_count(rid)]))
	v.add_child(grid)


func _page_roles(v: VBoxContainer) -> void:
	v.add_child(_center(UISkin.title("CHOOSE A MENU", 18)))
	var cur := GameState.menu_role()
	for id in MenuBookData.ROLE_ORDER:
		var r: Dictionary = MenuBookData.ROLES[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 104)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(r.color, 0.16 if id != cur else 0.34)
		sb.border_color = r.color.darkened(0.25) if id == cur else Color(INK_SOFT, 0.5)
		sb.set_border_width_all(4 if id == cur else 2)
		sb.set_corner_radius_all(2)
		for st in [&"normal", &"hover", &"pressed", &"focus"]:
			b.add_theme_stylebox_override(st, sb)
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 12
		h.offset_right = -12
		h.add_theme_constant_override(&"separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := Icons.rect(Icons.flavor(r.flavor), 48)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(_ink("%s  ·  %s" % [r.name, r.role], 18, INK))
		col.add_child(_ink("Lv %d · %s" % [MenuBookData.menu_level(id), MenuBookData.perk_text(id, MenuBookData.menu_level(id))], 13, INK_SOFT, true))
		h.add_child(col)
		if id == cur:
			var st := Icons.rect(Icons.ui("star"), 28)
			st.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(st)
		b.add_child(h)
		b.pressed.connect(func():
			GameState.set_menu_role(id)
			_put(_right, _content(_spread, true)))
		v.add_child(b)


func _page_role(v: VBoxContainer, id: String) -> void:
	var r: Dictionary = MenuBookData.ROLES[id]
	v.add_child(_center(UISkin.title(r.role.to_upper(), 18)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 12)
	h.add_child(Icons.rect(Icons.flavor(r.flavor), 56))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_ink(r.name, 22, r.color.darkened(0.45)))
	col.add_child(_ink(r.desc, 14, INK_SOFT, true))
	h.add_child(col)
	v.add_child(h)
	var lv := MenuBookData.menu_level(id)
	var pr: Dictionary = MenuBookData.PRIMES[id]
	v.add_child(_row(Icons.ui("star"), MenuBookData.perk_text(id, lv)))
	v.add_child(_row(MenuBookData.prime_tex(id), "Cooked from %s  ×%d   Lv %d/%d" % [pr.name, MenuBookData.prime_count(id), lv, MenuBookData.PRIME_MAX]))
	if lv < MenuBookData.PRIME_MAX:
		v.add_child(_ink("Next level: %s" % MenuBookData.perk_text(id, lv + 1), 13, INK_SOFT, true))
	v.add_child(_gap(4))
	v.add_child(_ink("Branch recipes", 16, INK))
	for c in MenuBookData.CHAPTERS:
		for rec in c.recipes:
			if rec.role != id:
				continue
			var got := _has(rec.id)
			var row := _row(Icons.dish(rec.icon), rec.name if got else "???", not got)
			if not got:
				row.add_child(_ink("· %s" % c.region, 12, INK_SOFT))
			v.add_child(row)


func _page_ladder(v: VBoxContainer, id: String) -> void:
	var r: Dictionary = MenuBookData.ROLES[id]
	v.add_child(_ink("Menu ranks", 18, INK))
	var ri := MenuBookData.rank_index(MenuBookData.found_count())
	for i in MenuBookData.RANKS.size():
		var rk: Dictionary = MenuBookData.RANKS[i]
		var line := "%s   %d+   luck +%d%%" % [rk.name, rk.need, int(rk.luck)]
		var l := _ink(line, 15, INK if i <= ri else Color(INK_SOFT, 0.55))
		if i == ri:
			l.add_theme_color_override(&"font_color", r.color.darkened(0.4))
		v.add_child(l)
	v.add_child(_gap(8))
	v.add_child(_ink("Risky dishes", 18, INK))
	v.add_child(_ink("Huge power with a price. More pages, more of them on your menu.", 13, INK_SOFT, true))
	var rd: Dictionary = MenuBookData.RISKY[id]
	if id in MenuBookData.risky_unlocked():
		var on: bool = id in MenuBookData.risky_active()
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 64)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.85, 0.25, 0.15, 0.3 if on else 0.08)
		sb.border_color = Color(0.6, 0.15, 0.1) if on else Color(INK_SOFT, 0.5)
		sb.set_border_width_all(3 if on else 2)
		for st in [&"normal", &"hover", &"pressed", &"focus"]:
			b.add_theme_stylebox_override(st, sb)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 10
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(_ink("%s   [%s]" % [rd.name, "ON" if on else "OFF"], 16, INK))
		col.add_child(_ink(rd.text, 13, INK_SOFT, true))
		b.add_child(col)
		b.pressed.connect(func():
			MenuBookData.toggle_risky(id)
			_put(_right, _content(_spread, true)))
		v.add_child(b)
	else:
		# vị trí mở: nhánh đang chọn trước, các nhánh khác theo thứ tự
		var order: Array = [GameState.menu_role()]
		for o in MenuBookData.ROLE_ORDER:
			if o != order[0]:
				order.append(o)
		var pos := order.find(id)
		var need := ""
		for rk in MenuBookData.RANKS:
			if int(rk.risky) > pos:
				need = rk.name
				break
		v.add_child(_row(Icons.flavor("boom"), "??? (rank %s)" % need, true))


func _page_region(v: VBoxContainer, i: int) -> void:
	var c: Dictionary = MenuBookData.CHAPTERS[i]
	var open := i == 0
	v.add_child(_center(UISkin.title(c.region.to_upper(), 17)))
	v.add_child(_ink(c.story, 15, INK_SOFT, true))
	if not open:
		v.add_child(_ink("Not yet reachable", 14, Color(0.6, 0.2, 0.15)))
	v.add_child(_gap(6))
	if c.guardian != "":
		v.add_child(_row(Icons.room("boss"), "Gate: " + c.guardian, not open))
		v.add_child(_ink(c.guardian_mech, 13, INK_SOFT, true))
	v.add_child(_row(Icons.room("boss"), "Lord: " + c.boss, not open))
	v.add_child(_ink(c.boss_mech, 13, INK_SOFT, true))
	for e in c.elites:
		v.add_child(_row(Icons.room("elite"), e, not open))


func _page_recipes(v: VBoxContainer, i: int) -> void:
	var c: Dictionary = MenuBookData.CHAPTERS[i]
	v.add_child(_ink("Lost pages", 18, INK))
	for rec in c.recipes:
		var got := _has(rec.id)
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.18)
		sb.border_color = Color(INK_SOFT, 0.45)
		sb.set_border_width_all(2)
		sb.set_content_margin_all(10)
		card.add_theme_stylebox_override(&"panel", sb)
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 12)
		var ic := Icons.rect(Icons.dish(rec.icon), 56)
		if not got:
			ic.modulate = Color(0.15, 0.2, 0.29, 0.75)
		h.add_child(ic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(_ink(rec.name if got else "???", 17, INK))
		# câu đố công thức (nấu ở Nồi Làng); đã tìm thì hiện luôn bộ nguyên liệu
		var lr: Dictionary = LarderData.RECIPES.get(rec.id, {})
		if got and not lr.is_empty():
			var names: Array[String] = []
			for g in lr.ings:
				names.append(LarderData.ing_name(g))
			col.add_child(_ink(" + ".join(names), 13, INK_SOFT, true))
		elif not lr.is_empty():
			col.add_child(_ink("\"%s\"" % lr.riddle, 13, INK_SOFT, true))
		h.add_child(col)
		if rec.role != "":
			var r: Dictionary = MenuBookData.ROLES[rec.role]
			var chip := _ink(r.role, 13, r.color.darkened(0.5))
			h.add_child(chip)
		card.add_child(h)
		v.add_child(card)


# ------------------------------------------------------------------ trang món ăn
func _spread_dishes(i: int) -> Array:
	var sp: Dictionary = _spreads[i]
	if sp.has("role"):
		return MenuBookData.char_appetizers(sp.role)
	var out: Array = []
	for c in sp.courses:
		for d in DishDB.DISHES:
			if d.course == c:
				out.append(d)
	return out


func _selected(i: int) -> Dictionary:
	var list := _spread_dishes(i)
	if list.is_empty():
		return {}
	var id: String = _sel.get(i, list[0].id)
	for d in list:
		if d.id == id:
			return d
	return list[0]


func _page_dish_list(v: VBoxContainer, i: int) -> void:
	var sp: Dictionary = _spreads[i]
	var list := _spread_dishes(i)
	var tasted := 0
	for d in list:
		if MenuBookData.tasted_level(d.id) >= 0:
			tasted += 1
	if sp.has("role"):
		var r: Dictionary = MenuBookData.ROLES[sp.role]
		v.add_child(_center(UISkin.title(r.name.to_upper(), 17)))
		var me := "  ·  your chef" if sp.role == GameState.menu_role() else ""
		v.add_child(_center(_ink("%s%s  ·  tasted %d/%d" % [r.role, me, tasted, list.size()], 14, (r.color as Color).darkened(0.45))))
		# dụng cụ sở trường của nhân vật (mờ = chưa rèn)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override(&"separation", 8)
		h.add_child(_ink("Tools:", 14, INK_SOFT))
		for w in MenuBookData.CHAR_WEAPONS[sp.role]:
			var ic := Icons.rect(Icons.weapon(w), 30)
			if not GameState.has_weapon(w):
				ic.modulate = Color(0.15, 0.2, 0.29, 0.55)
			h.add_child(ic)
			var el: Dictionary = Player.ELEMENTS.get(Player.WEAPON_INFO[w].get("element", ""), {})
			h.add_child(_ink(Player.WEAPON_INFO[w].name, 13, INK if GameState.has_weapon(w) else Color(INK_SOFT, 0.6)))
			if not el.is_empty():
				h.add_child(_ink(el.name, 12, (el.color as Color).darkened(0.45)))
		v.add_child(h)
	else:
		v.add_child(_center(UISkin.title(sp.title, 17)))
		v.add_child(_center(_ink("Any chef can cook these  ·  tasted %d/%d" % [tasted, list.size()], 14, INK_SOFT)))
	# hai cột: theo vị (thực đơn nhân vật) hoặc theo loại món
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 8)
	var groups: Array = []
	if sp.has("role"):
		for f in MenuBookData.CHAR_FLAVORS[sp.role]:
			groups.append({"name": DishDB.FLAVORS[f].name, "icon": Icons.flavor(f), "col": DishDB.FLAVORS[f].color,
				"items": list.filter(func(d): return d.flavor == f)})
	elif sp.courses.size() == 2:
		for c in sp.courses:
			groups.append({"name": COURSE_NAME[c] + "s", "icon": null, "col": INK,
				"items": list.filter(func(d): return d.course == c)})
	else:
		var half := ceili(list.size() / 2.0)
		groups.append({"name": "", "icon": null, "col": INK, "items": list.slice(0, half)})
		groups.append({"name": "", "icon": null, "col": INK, "items": list.slice(half)})
	var cur := _selected(i)
	for g in groups:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override(&"separation", 2)
		if g.name != "":
			var hh := HBoxContainer.new()
			hh.alignment = BoxContainer.ALIGNMENT_CENTER
			if g.icon:
				hh.add_child(Icons.rect(g.icon, 22))
			hh.add_child(_ink(g.name, 16, (g.col as Color).darkened(0.45)))
			col.add_child(hh)
		for d in g.items:
			col.add_child(_dish_cell(i, d, d.id == cur.get("id", "")))
		cols.add_child(col)
	v.add_child(cols)


func _dish_cell(i: int, d: Dictionary, sel: bool) -> Control:
	var lv := MenuBookData.tasted_level(d.id)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 86 if _spread_dishes(i).size() <= 6 else 80)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.82, 0.4, 0.28) if sel else Color(0, 0, 0, 0)
	sb.set_corner_radius_all(6)
	for st in [&"normal", &"pressed", &"focus"]:
		b.add_theme_stylebox_override(st, sb)
	var hv := sb.duplicate() as StyleBoxFlat
	hv.bg_color = Color(1.0, 0.82, 0.4, 0.34 if sel else 0.14)
	b.add_theme_stylebox_override(&"hover", hv)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override(&"separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := _plate(d, 60, sel, lv < 0)
	h.add_child(plate)
	Selector.follow(b)
	# rê chuột: đĩa phóng nhẹ quanh tâm
	b.mouse_entered.connect(func():
		plate.pivot_offset = plate.size * 0.5
		plate.create_tween().tween_property(plate, "scale", Vector2.ONE * 1.12, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func():
		plate.create_tween().tween_property(plate, "scale", Vector2.ONE, 0.1))
	var tx := VBoxContainer.new()
	tx.alignment = BoxContainer.ALIGNMENT_CENTER
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := _ink(d.name, 15, INK if lv >= 0 else INK_SOFT, true)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.add_child(nm)
	var st := _ink(DishDB.LEVEL_NAMES[lv] if lv >= 0 else "not tasted", 13, GOOD if lv >= 0 else Color(BAD, 0.8))
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tx.add_child(st)
	h.add_child(tx)
	b.add_child(h)
	b.pressed.connect(func():
		_sel[i] = d.id
		_put(_left, _content(i, false))
		_put(_right, _content(i, true)))
	return b


## Đĩa SVG + icon món; chưa nếm: icon mờ, dấu sáp đỏ ở góc
func _plate(d: Dictionary, px: int, sel: bool, locked: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pl := TextureRect.new()
	pl.texture = load(SVG + ("book_plate_big.svg" if px > 90 else ("book_plate_sel.svg" if sel else "book_plate.svg")))
	pl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pl.stretch_mode = TextureRect.STRETCH_SCALE
	pl.size = Vector2(px, px)
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pl)
	var tex: Texture2D = Icons.dish(d.id)
	if tex == null and d.flavor != "":
		tex = Icons.flavor(d.flavor)
	var ic := Icons.rect(tex, int(px * 0.62))
	ic.position = Vector2(px, px) * 0.19
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		ic.modulate = Color(0.45, 0.5, 0.58, 0.6)
	c.add_child(ic)
	if locked:
		var s := TextureRect.new()
		s.texture = load(SVG + "book_seal.svg")
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.size = Vector2(px, px) * 0.42
		s.position = Vector2(px, px) * 0.6
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(s)
	return c


func _page_dish_detail(v: VBoxContainer, i: int) -> void:
	var d := _selected(i)
	if d.is_empty():
		return
	var lv := MenuBookData.tasted_level(d.id)
	var show_lv := maxi(lv, 0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	head.add_child(_plate(d, 116, true, lv < 0))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_ink(d.name, 25, INK, true))
	var kind: String = COURSE_NAME[d.course]
	if d.flavor != "":
		kind += "  ·  " + DishDB.FLAVORS[d.flavor].name
	col.add_child(_ink(kind, 15, (DishDB.FLAVORS[d.flavor].color as Color).darkened(0.5) if d.flavor != "" else INK_SOFT))
	if lv >= 0:
		col.add_child(_ink("Tasted · %s" % DishDB.LEVEL_NAMES[lv], 14, GOOD))
	else:
		col.add_child(_ink("Not tasted yet", 14, BAD, true))
	var who: Array = []
	for r in MenuBookData.ROLE_ORDER:
		if MenuBookData.char_can_cook(r, d):
			who.append(MenuBookData.ROLES[r].role)
	col.add_child(_ink(("Every chef" if who.size() == 4 else ", ".join(who)), 13, INK_SOFT, true))
	head.add_child(col)
	v.add_child(head)
	v.add_child(_rule())
	# một dòng lợi (xanh) + một dòng hại (đỏ)
	var good: String = String(d.desc) % ([d.lv[show_lv], d.x[show_lv]] if d.has("x") else d.lv[show_lv])
	v.add_child(_effect_row(good.replace("%%", "%"), true))
	if d.has("con"):
		v.add_child(_effect_row(d.con, false))
	# giá trị theo cấp
	var lvt := HBoxContainer.new()
	lvt.add_theme_constant_override(&"separation", 14)
	for k in 3:
		var l := _ink("%s %s" % [DishDB.LEVEL_NAMES[k], str(d.lv[k])], 14, INK if k <= lv else Color(INK_SOFT, 0.6))
		if k == lv:
			l.add_theme_color_override(&"font_color", GOOD)
		lvt.add_child(l)
	v.add_child(lvt)
	v.add_child(_rule())
	v.add_child(_ink(COURSE_RULE[d.course], 13, INK_SOFT, true))


func _effect_row(text: String, good: bool, size := 15) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	var ic := TextureRect.new()
	ic.texture = load(SVG + ("book_up.svg" if good else "book_down.svg"))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.custom_minimum_size = Vector2(18, 18)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(ic)
	var l := _ink(text, size, GOOD if good else BAD, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _rule() -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(SVG + "book_rule.svg")
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.custom_minimum_size = Vector2(0, 16)
	return r


# ------------------------------------------------------------------ tiện ích
## Khung SVG vẽ đúng cỡ (tools/gen_book_svg.py): không cắt 9 mảnh
func _svg_box(name: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(SVG + name + ".svg")
	sb.set_content_margin_all(0)
	return sb



## 9-slice có cạnh + nền lát lặp (không kéo giãn đốm giấy / vân da thành ô to)
func _tiled(name: String, margin: int) -> StyleBoxTexture:
	var sb := UISkin.box(name, margin)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


func _has(id: String) -> bool:
	return GameState.discovered.has(StringName(id)) or GameState.discovered.has(id)


func _ink(text: String, size: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 120
	return l


func _row(tex: Texture2D, text: String, dim := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 10)
	var ic := Icons.rect(tex, 32)
	if dim:
		ic.modulate = Color(0.15, 0.2, 0.29, 0.7)
	h.add_child(ic)
	var l := _ink(text, 16, INK_SOFT if dim else INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h


func _center(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


## Ruy băng đánh dấu trang: dải màu, đuôi khía chữ V, icon nhánh
class _Ribbon extends Control:
	var color := Color.WHITE
	var icon: Texture2D
	var active := false

	func _draw() -> void:
		var w := size.x
		var h := size.y + (10.0 if active else 0.0)
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(w / 2, h - 10), Vector2(0, h)])
		draw_colored_polygon(pts, color.darkened(0.05 if active else 0.3))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0.06, 0.08, 0.12), 2.0)
		draw_line(Vector2(4, 0), Vector2(4, h - 3), color.lightened(0.3), 2.0)
		if icon:
			draw_texture_rect(icon, Rect2(w / 2 - 12, h - 40, 24, 24), false)


## Góc trang gấp (bấm để lật)
class _Corner extends Control:
	var forward := true

	func _draw() -> void:
		var s := size
		var tri := PackedVector2Array([Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(0, s.y)]) if forward \
				else PackedVector2Array([Vector2(0, 0), Vector2(s.x, s.y), Vector2(0, s.y)])
		var fold := PackedVector2Array([Vector2(s.x, 0), Vector2(0, s.y), Vector2(0, 0)]) if forward \
				else PackedVector2Array([Vector2(0, 0), Vector2(s.x, s.y), Vector2(s.x, 0)])
		draw_colored_polygon(tri, Color(0.06, 0.08, 0.12, 0.35))
		draw_colored_polygon(fold, Color(0.8, 0.85, 0.91))
		var ol := fold.duplicate()
		ol.append(fold[0])
		draw_polyline(ol, Color(0.36, 0.44, 0.55), 2.0)
