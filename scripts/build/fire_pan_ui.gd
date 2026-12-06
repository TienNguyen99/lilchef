class_name FirePanUI
extends CanvasLayer
## Giao diện Chảo Lửa: lưới 4×4 bên trái màn hình (vẽ bằng code), Nắp Vung chọn 1 trong 3, màn trúng đậm Hoàng Kim,
## và màn chọn 3 nguyên liệu khởi đầu ở làng.
## Chuột: kéo ô sang ô khác = đổi chỗ (đảo chảo). Chuột phải ô cháy khét = bỏ. Ở lửa trại: kéo ra ngoài chảo = bỏ 1 món.

signal lid_closed
signal start_picked(ids: Array)

const CELL := 46.0
const GAP := 4.0
const HEAT_COL := [Color(0.16, 0.18, 0.27), Color(0.22, 0.24, 0.34), Color(0.42, 0.2, 0.17), Color(0.62, 0.22, 0.12), Color(0.85, 0.32, 0.1)]

var pan: FirePan
var discard_left := 0          # lửa trại: còn bỏ được bao nhiêu món
var taste_ready := false        # thanh Nếm đầy (vẽ nhắc E)
var tasting := 0.0              # còn bao nhiêu giây Nếm
var _panel: Control
## Icon ô chảo là TextureRect con (vẽ tay draw_texture_rect ra ô trắng trên máy này)
var _icons: Array[TextureRect] = []
var _ghost: TextureRect
var _t := 0.0
var _drag := -1
var _drag_pos := Vector2.ZERO
var _pending: Dictionary = {}   # đồ vừa chọn ở Nắp Vung khi chảo đầy: bấm ô để đặt đè
var _lid: Control
var _lid_opts: Array = []
var _start_mode := false
var _start_sel: Array = []


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = Control.new()
	_panel.position = Vector2(24, 300)
	_panel.size = Vector2(CELL * 4 + GAP * 3 + 16, CELL * 4 + GAP * 3 + 52)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.draw.connect(_draw_pan)
	_panel.gui_input.connect(_pan_input)
	add_child(_panel)
	for i in FirePan.N * FirePan.N + 1:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.size = Vector2(32, 32)
		tr.visible = false
		_panel.add_child(tr)
		if i < FirePan.N * FirePan.N:
			_icons.append(tr)
		else:
			_ghost = tr
			tr.size = Vector2(36, 36)


func bind(p: FirePan) -> void:
	pan = p
	pan.changed.connect(_panel.queue_redraw)
	_panel.visible = true


func _process(delta: float) -> void:
	_t += delta
	if _panel.visible:
		_panel.queue_redraw()


func _origin() -> Vector2:
	return Vector2(8, 40)


func _cell_rect(i: int) -> Rect2:
	var x := i % FirePan.N
	var y := i / FirePan.N
	return Rect2(_origin() + Vector2(x, y) * (CELL + GAP), Vector2(CELL, CELL))


func _cell_at(p: Vector2) -> int:
	for i in FirePan.N * FirePan.N:
		if _cell_rect(i).grow(GAP * 0.5).has_point(p):
			return i
	return -1


static func icon_of(c: Dictionary) -> Texture2D:
	if c.has("item"):
		return Icons.ui({"lid": "cloche", "salt": "plus", "trivet": "chest"}.get(c.item, "question"))
	if c.has("gold"):
		return Icons.flavor(c.flavor)
	var t := LarderData.drop_icon(c.id)
	return t if t else Icons.flavor(c.flavor)


func _draw_pan() -> void:
	if pan == null:
		return
	var ci := _panel
	var font := UISkin.serif()
	# khung chảo: nền mực, viền theo trạng thái Nếm
	var frame := Rect2(Vector2.ZERO, _panel.size)
	ci.draw_rect(frame, Color(UISkin.INK, 0.82))
	var rim := UISkin.GOLD if tasting > 0.0 else Color(UISkin.MIST, 0.35)
	ci.draw_rect(frame, rim, false, 2.0 if tasting <= 0.0 else 3.0 + sin(_t * 12.0))
	var title := "FIRE PAN"
	if tasting > 0.0:
		title = "TASTING x2  %.1fs" % tasting
	ci.draw_string(font, Vector2(8, 22), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UISkin.GOLD if tasting > 0.0 else UISkin.CREAM)
	var hint := ""
	var rc := pan.ready_cell()
	if rc >= 0:
		hint = "E: Perfect Cook"
	elif taste_ready:
		hint = "E: Taste!"
	elif not _pending.is_empty():
		hint = "Click a cell"
	elif discard_left > 0:
		hint = "Drag out: discard"
	if hint != "":
		var pulse := 0.6 + 0.4 * sin(_t * 8.0)
		ci.draw_string(font, Vector2(_panel.size.x - 8, 22), hint, HORIZONTAL_ALIGNMENT_RIGHT, -1, 13, Color(UISkin.GOLD, pulse))
	for tr in _icons:
		tr.visible = false
	_ghost.visible = false
	for i in FirePan.N * FirePan.N:
		var r := _cell_rect(i)
		var h := pan.heat(i)
		ci.draw_rect(r, HEAT_COL[h])
		# hơi nóng: viền ô giữa đỏ hơn
		ci.draw_rect(r, Color(1.0, 0.5, 0.2, 0.12 * h), false, 1.0 + h * 0.5)
		var c: Dictionary = pan.cells[i]
		if c.is_empty() or i == _drag:
			continue
		if c.has("gold"):
			var gr := r.grow(1.0)
			ci.draw_rect(gr, Color(1.0, 0.85, 0.3, 0.35 + 0.2 * sin(_t * 6.0)))
		var tex := icon_of(c)
		var tint := Color.WHITE
		if c.get("burnt", false):
			tint = Color(0.3, 0.26, 0.28, 0.55)
		elif c.has("gold"):
			tint = Color(1.0, 0.9, 0.4)
		elif FirePan.is_ing(c):
			tint = Color(1, 1, 1).lerp(DishDB.FLAVORS[c.flavor].color, 0.15)
		if tex:
			_icons[i].texture = tex
			_icons[i].position = r.position + Vector2(7, 4)
			_icons[i].modulate = tint
			_icons[i].visible = true
		if c.get("burnt", false):
			ci.draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), Color(0.1, 0.08, 0.1), 3.0)
			ci.draw_line(Vector2(r.end.x - 8, r.position.y + 8), Vector2(r.position.x + 8, r.end.y - 8), Color(0.1, 0.08, 0.1), 3.0)
			continue
		if FirePan.is_ing(c):
			# hạng: chấm vàng góc trên
			for k in int(c.tier):
				ci.draw_circle(r.position + Vector2(6 + k * 7, 6), 2.6, UISkin.GOLD)
			if not c.has("gold") and h > 1:
				# thanh chín: vạch vàng = Nấu Hoàn Hảo, cuối thanh = cháy
				var bar := Rect2(r.position + Vector2(3, CELL - 7), Vector2(CELL - 6, 4))
				ci.draw_rect(bar, Color(0, 0, 0, 0.6))
				var gl := bar.position.x + bar.size.x * FirePan.GOLD_LO / FirePan.BURN
				var gh := bar.position.x + bar.size.x * FirePan.GOLD_HI / FirePan.BURN
				ci.draw_rect(Rect2(Vector2(gl, bar.position.y), Vector2(gh - gl, 4)), Color(1.0, 0.82, 0.25, 0.85))
				var k2 := clampf(float(c.cook) / FirePan.BURN, 0.0, 1.0)
				var cc := Color(0.9, 0.9, 0.9) if k2 < 0.55 else (Color(1.0, 0.85, 0.3) if k2 < 0.72 else Color(1.0, 0.35, 0.2))
				ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k2, 4)), cc)
				if pan.salted(i):
					ci.draw_string(font, r.position + Vector2(CELL - 12, 12), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UISkin.MIST)
		if i == rc:
			ci.draw_rect(r.grow(2.0), Color(1.0, 0.85, 0.3, 0.6 + 0.4 * sin(_t * 14.0)), false, 3.0)
			ci.draw_string(font, r.position + Vector2(CELL - 12, CELL - 10), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UISkin.GOLD)
	# ghép vị: cầu nối sáng giữa hai ô kề (màu pha hai vị; đỏ viền = vị xung khắc)
	for pr in pan.fused_pairs():
		var ra := _cell_rect(pr[0])
		var rb := _cell_rect(pr[1])
		var mid := (ra.get_center() + rb.get_center()) * 0.5
		var horiz := absf(ra.position.y - rb.position.y) < 1.0
		var col: Color = DishDB.FLAVORS[pan.cells[pr[0]].flavor].color.lerp(DishDB.FLAVORS[pan.cells[pr[1]].flavor].color, 0.5)
		var sz := Vector2(GAP + 12, 22) if horiz else Vector2(22, GAP + 12)
		var br := Rect2(mid - sz * 0.5, sz)
		ci.draw_rect(br.grow(2.0), UISkin.INK)
		ci.draw_rect(br, Color(col, 0.75 + 0.25 * sin(_t * 5.0)))
		if DishDB.fusion(pr[2]).get("clash", false):
			ci.draw_rect(br, Color(1, 0.25, 0.25), false, 2.0)
	if _drag >= 0 and not pan.cells[_drag].is_empty():
		var tex2 := icon_of(pan.cells[_drag])
		if tex2:
			_set_ghost(tex2, _drag_pos, 0.85)
	# đang chọn chỗ cho đồ mới
	if not _pending.is_empty():
		var tex3 := icon_of(_pending)
		var mp := _panel.get_local_mouse_position()
		if tex3:
			_set_ghost(tex3, mp, 0.7)


func _set_ghost(tex: Texture2D, at: Vector2, a: float) -> void:
	_ghost.texture = tex
	_ghost.position = at - Vector2(18, 18)
	_ghost.modulate = Color(1, 1, 1, a)
	_ghost.visible = true


func _pan_input(e: InputEvent) -> void:
	if pan == null:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		var i := _cell_at(e.position)
		if i >= 0 and pan.cells[i].get("burnt", false):
			pan.remove(i)   # bỏ ô cháy khét bất cứ lúc nào
			pan.changed.emit()
			Sfx.play(&"pickup", -8.0, 0.7)
		_panel.accept_event()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _cell_at(e.position)
		if e.pressed:
			if not _pending.is_empty() and i >= 0:
				if _pending.has("gold"):
					pan.place_gold(i, _pending)
				else:
					pan.place(i, _pending)
				_pending = {}
				_close_lid()
			elif i >= 0 and not pan.cells[i].is_empty():
				_drag = i
				_drag_pos = e.position
		elif _drag >= 0:
			if i >= 0:
				if pan.swap(_drag, i):
					Sfx.play(&"pickup", -10.0, 1.3)
			elif discard_left > 0 and not Rect2(Vector2.ZERO, _panel.size).has_point(e.position):
				pan.remove(_drag)
				pan.changed.emit()
				discard_left -= 1
			_drag = -1
		_panel.accept_event()
	elif e is InputEventMouseMotion and _drag >= 0:
		_drag_pos = e.position


# ------------------------------------------------------------------ Nắp Vung
func lid_open() -> bool:
	return _lid != null


## Mở Nắp Vung với 3 lựa chọn. Có Hoàng Kim thì màn trúng đậm hiện trước.
func open_lid(opts: Array) -> void:
	if _lid:
		return
	_lid_opts = opts
	var has_gold := opts.any(func(o): return o.has("gold"))
	_lid = Control.new()
	_lid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lid.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_lid)
	var dim := ColorRect.new()
	dim.color = Color(UISkin.INK, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lid.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 14)
	_lid.add_child(box)
	var head := Label.new()
	head.text = "LID UP  ·  pick 1"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_override(&"font", UISkin.serif())
	head.add_theme_font_size_override(&"font_size", 30)
	head.add_theme_color_override(&"font_color", UISkin.GOLD)
	box.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 18)
	box.add_child(row)
	for k in opts.size():
		row.add_child(_card(opts[k], k))
	var skip := Button.new()
	skip.text = "Skip"
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(_close_lid)
	box.add_child(skip)
	box.reset_size()
	box.position = -box.size * 0.5
	_lid.resized.connect(func(): box.position = _lid.size * 0.5 - box.size * 0.5)
	box.position = get_viewport().get_visible_rect().size * 0.5 - box.size * 0.5
	Sfx.play(&"reward", -6.0)
	if has_gold:
		_jackpot_reveal()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto-lid="):
			var pick := clampi(a.trim_prefix("--auto-lid=").to_int(), 0, opts.size() - 1)
			get_tree().create_timer(a.trim_prefix("--auto-lid=").get_slice(",", 1).to_float() if "," in a else 1.2, true, false, true).timeout.connect(func():
				if _lid:
					_choose(pick))


func _card(o: Dictionary, k: int) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 200)
	var gold := o.has("gold")
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.11, 0.2, 0.95) if not gold else Color(0.35, 0.26, 0.06, 0.98)
	st.border_color = UISkin.GOLD if (gold or (FirePan.is_ing(o) and int(o.tier) > 0)) else Color(UISkin.MIST, 0.5)
	if o.has("item"):
		st.border_color = Color(0.55, 0.85, 1.0)
	st.set_border_width_all(3)
	st.set_corner_radius_all(4)
	b.add_theme_stylebox_override(&"normal", st)
	var hv := st.duplicate() as StyleBoxFlat
	hv.bg_color = st.bg_color.lightened(0.12)
	b.add_theme_stylebox_override(&"hover", hv)
	b.add_theme_stylebox_override(&"pressed", hv)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ic := TextureRect.new()
	ic.texture = icon_of(o)
	ic.custom_minimum_size = Vector2(64, 64)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if gold:
		ic.modulate = Color(1.0, 0.9, 0.4)
	v.add_child(ic)
	for t in [[FirePan.item_name(o), 17, UISkin.GOLD if gold else UISkin.CREAM], [FirePan.item_desc(o), 13, UISkin.MIST],
			[("%s · key %d" % [DishDB.FLAVORS[o.flavor].name, k + 1]) if o.has("flavor") else "Pan item · key %d" % (k + 1), 12,
			DishDB.FLAVORS[o.flavor].color if o.has("flavor") else Color(0.55, 0.85, 1.0)]]:
		var l := Label.new()
		l.text = t[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 150
		l.add_theme_font_size_override(&"font_size", t[1])
		l.add_theme_color_override(&"font_color", t[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	b.pressed.connect(_choose.bind(k))
	return b


func _unhandled_input(e: InputEvent) -> void:
	if _lid and e is InputEventKey and e.pressed and not e.echo:
		var k: int = (e as InputEventKey).physical_keycode - KEY_1
		if k >= 0 and k < _lid_opts.size():
			_choose(k)
			get_viewport().set_input_as_handled()
	elif _start_mode and e is InputEventKey and e.pressed and not e.echo:
		var k2: int = (e as InputEventKey).physical_keycode - KEY_1
		if k2 >= 0 and k2 < 6:
			_start_toggle(k2)
			get_viewport().set_input_as_handled()


func _choose(k: int) -> void:
	var o: Dictionary = _lid_opts[k]
	if pan.add(o) < 0:
		_pending = o   # chảo đầy: bấm một ô để đặt đè
		_lid.visible = false
		return
	_close_lid()


func _close_lid() -> void:
	if _lid:
		_lid.queue_free()
		_lid = null
	_pending = {}
	lid_closed.emit()


## Trúng đậm: loé vàng toàn màn hình, tia sáng xoay, chữ JACKPOT!, hạt vàng bung
func _jackpot_reveal() -> void:
	var lay := Control.new()
	lay.set_anchors_preset(Control.PRESET_FULL_RECT)
	lay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lid.add_child(lay)
	var vs := get_viewport().get_visible_rect().size
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.9, 0.5, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lay.add_child(flash)
	var rays := Control.new()
	rays.position = vs * 0.5
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		for k in 12:
			var a := k * TAU / 12.0
			rays.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - 0.09) * 900.0,
					Vector2.from_angle(a + 0.09) * 900.0]), Color(1.0, 0.85, 0.35, 0.16)))
	lay.add_child(rays)
	lay.move_to_front()
	var conf := CPUParticles2D.new()
	conf.position = Vector2(vs.x * 0.5, vs.y * 0.3)
	conf.amount = 140
	conf.one_shot = true
	conf.explosiveness = 0.9
	conf.lifetime = 2.2
	conf.direction = Vector2.UP
	conf.spread = 180.0
	conf.initial_velocity_min = 260.0
	conf.initial_velocity_max = 620.0
	conf.gravity = Vector2(0, 520)
	conf.scale_amount_min = 4.0
	conf.scale_amount_max = 9.0
	conf.color = Color(1.0, 0.85, 0.3)
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.95, 0.6))
	gr.set_color(1, Color(1.0, 0.6, 0.15, 0.0))
	conf.color_ramp = gr
	lay.add_child(conf)
	conf.emitting = true
	var big := Label.new()
	big.text = "JACKPOT!"
	big.add_theme_font_override(&"font", UISkin.serif())
	big.add_theme_font_size_override(&"font_size", 96)
	big.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.35))
	big.add_theme_color_override(&"font_outline_color", Color(0.35, 0.15, 0.02))
	big.add_theme_constant_override(&"outline_size", 18)
	lay.add_child(big)
	big.reset_size()
	big.pivot_offset = big.size * 0.5
	big.position = Vector2(vs.x * 0.5, vs.y * 0.17) - big.size * 0.5
	big.scale = Vector2.ONE * 0.2
	var tw := lay.create_tween().set_parallel(true)
	tw.tween_property(flash, "color:a", 0.75, 0.08)
	tw.tween_property(big, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(rays, "rotation", TAU * 0.25, 3.0)
	tw.chain().tween_property(flash, "color:a", 0.0, 0.6)
	Sfx.play(&"reward", 0.0, 0.8)
	Sfx.play(&"crit", -2.0, 0.7)
	GameState.shake(0.5)


# ------------------------------------------------------------------ chọn 3 nguyên liệu khởi đầu (ở làng)
## Mỗi vị một nguyên liệu cơ bản; chọn 3 rồi lên đường
const START_IDS := ["dragon_chili", "blast_cherry", "lightning_corn", "acid_lime", "abyss_salt", "hail_candy"]
var _start_box: Control


func open_start() -> void:
	_start_mode = true
	_start_sel = []
	_panel.visible = false
	_start_box = Control.new()
	_start_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_start_box)
	_draw_start()


func _draw_start() -> void:
	for c in _start_box.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(UISkin.INK, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_box.add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 14)
	_start_box.add_child(box)
	var head := Label.new()
	head.text = "Pack the Fire Pan  ·  pick 3  (%d/3)" % _start_sel.size()
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_override(&"font", UISkin.serif())
	head.add_theme_font_size_override(&"font_size", 28)
	head.add_theme_color_override(&"font_color", UISkin.GOLD)
	box.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	box.add_child(row)
	for k in START_IDS.size():
		var o := FirePan.make_ing(START_IDS[k])
		var card := _card(o, k)
		if START_IDS[k] in _start_sel:
			card.modulate = Color(1.0, 0.95, 0.6)
			(card.get_theme_stylebox(&"normal") as StyleBoxFlat).border_color = UISkin.GOLD
		for cn in card.get_signal_connection_list(&"pressed"):
			card.disconnect(&"pressed", cn.callable)
		card.pressed.connect(_start_toggle.bind(k))
		row.add_child(card)
	box.reset_size()
	box.position = get_viewport().get_visible_rect().size * 0.5 - box.size * 0.5


func _start_toggle(k: int) -> void:
	var id: String = START_IDS[k]
	if id in _start_sel:
		_start_sel.erase(id)
	elif _start_sel.size() < 3:
		_start_sel.append(id)
	if _start_sel.size() == 3:
		_start_mode = false
		var sel := _start_sel.duplicate()
		get_tree().create_timer(0.25).timeout.connect(func():
			if _start_box:
				_start_box.queue_free()
				_start_box = null
			start_picked.emit(sel))
	_draw_start()
