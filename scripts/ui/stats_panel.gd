extends CanvasLayer
## Bảng Chỉ Số nhân vật (phím I), cùng kiểu HUD: thẻ thép-bạc, icon trắng đặc, số vàng kim, ít chữ.
## Trái: danh sách chỉ số (chỉ hiện chỉ số đang có + 5 chỉ số gốc). Rê chuột / chọn một dòng:
## dòng sáng lên (vạch vàng trượt vào + con trỏ góc Selector), khung phải hiện chỉ số đó đến từ đâu.
## Dưới: món đang có trên khay (icon + sao).

## [khoá, tên, kiểu, icon]  kiểu: pct, num, cd (mỗi x giây), kills (mỗi x kill), dps
const ROWS := [
	["max_hp", "Hearts", "num", "heart"], ["armor", "Armor", "num", "shield"],
	["speed", "Speed", "pct", "dash"], ["power", "Damage", "pct", "sword"], ["crit", "Crit", "pct", "crit"],
	["dash", "Dash", "num", "dash"], ["heal_every", "Heal 1 heart", "kills", "heart"], ["luck", "Luck", "pct", "clover"],
	["radius", "Area", "pct", "area"], ["burn_dps", "Burn", "dps", "summer"], ["slow_on_hit", "Chill", "pct", "winter"],
	["shock_chain", "Zap chains", "num", "bolt"], ["shock_power", "Zap damage", "pct", "bolt"],
	["boom_chance", "Blast chance", "pct", "bomb"], ["boom_power", "Blast damage", "pct", "bomb"],
	["fire_ring_cd", "Fire ring", "cd", "hourglass"], ["storm_cd", "Storm", "cd", "hourglass"],
	["sleep_cd", "Lullaby", "cd", "hourglass"], ["espresso_cd", "Espresso", "cd", "hourglass"],
	["self_burn", "Self burn", "cd", "summer"], ["dash_slow", "Dash slow", "pct", "dash"],
	["noncrit_pen", "Non-crit penalty", "pct", "crit"],
]
const CORE := ["max_hp", "armor", "speed", "power", "crit"]
const NEG := ["self_burn", "dash_slow", "noncrit_pen"]
const BASE := {"crit": ["Base", 5.0], "speed": ["Base 5.2 m/s", 0.0]}

var _b: RunBuild
var _panel: PanelContainer
var _list: VBoxContainer
var _src: VBoxContainer
var _head: HBoxContainer
var _dishes: HBoxContainer


func _ready() -> void:
	layer = 60
	visible = false
	if not InputMap.has_action(&"stats"):
		InputMap.add_action(&"stats")
		var k := InputEventKey.new()
		k.physical_keycode = KEY_I
		InputMap.action_add_event(&"stats", k)
	_build_ui()
	if "--stats" in OS.get_cmdline_user_args():
		get_tree().create_timer(3.0).timeout.connect(open)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UISkin.INK, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", UISkin.card(26))
	center.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 14)
	_panel.add_child(v)
	v.add_child(UISkin.title("CHEF"))
	_head = HBoxContainer.new()
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	_head.add_theme_constant_override(&"separation", 22)
	v.add_child(_head)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 22)
	v.add_child(body)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(330, 0)
	_list.add_theme_constant_override(&"separation", 2)
	body.add_child(_list)
	# khung nguồn: nền mực đậm hơn, viền thép mảnh
	var sp := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0, 0, 0, 0.25)
	ssb.border_color = Color("3a4466")
	ssb.set_border_width_all(2)
	ssb.set_content_margin_all(14)
	sp.add_theme_stylebox_override(&"panel", ssb)
	sp.custom_minimum_size = Vector2(300, 0)
	body.add_child(sp)
	_src = VBoxContainer.new()
	_src.add_theme_constant_override(&"separation", 6)
	sp.add_child(_src)
	v.add_child(PxUI.Rule.new("Dishes"))
	_dishes = HBoxContainer.new()
	_dishes.alignment = BoxContainer.ALIGNMENT_CENTER
	_dishes.add_theme_constant_override(&"separation", 12)
	v.add_child(_dishes)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"stats"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and e.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_fill()
	visible = true
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * 0.94
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.12)


func close() -> void:
	visible = false


func _build() -> RunBuild:
	var sc := get_tree().current_scene
	if sc and sc.get("build") is RunBuild:
		return sc.get("build")
	# ở làng: build trống + hệ và trường phái của dụng cụ đang cầm
	var b := RunBuild.new()
	var lo: Array = GameState.meta.get("loadout", [])
	if lo.size() > 0:
		var w: String = lo[0]
		if Player.WEAPON_INFO.has(w):
			b.element = Player.WEAPON_INFO[w].get("element", "")
		b.style = GameState.active_style(w)
	b.recompute()
	return b


func _fill() -> void:
	_b = _build()
	for box in [_head, _list, _src, _dishes]:
		for c in box.get_children():
			c.queue_free()
	# đầu bảng: tim · dụng cụ · lối đánh (icon + số, không câu chữ)
	_head.add_child(_chip(UISkin.svg_icon("heart", 22), "%d/%d" % [GameState.hp, GameState.max_hp]))
	var lo: Array = GameState.meta.get("loadout", [])
	var w: String = lo[0] if lo.size() > 0 else ""
	if w != "" and Player.WEAPON_INFO.has(w):
		var wi := TextureRect.new()
		wi.texture = Icons.weapon(w)
		wi.custom_minimum_size = Vector2(28, 28)
		wi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_head.add_child(_chip(wi, Player.WEAPON_INFO[w].name))
	if _b.style.has("name"):
		var l := _lbl(String(_b.style.name), UISkin.GOLD)
		_head.add_child(l)
	var first: StatRow = null
	for r in ROWS:
		var key: String = r[0]
		var v := _b.stat(key) + (5.0 if key == "crit" else 0.0)   # chí mạng gốc 5%
		var on := not (is_zero_approx(v) or v >= 999.0)
		if not on and not key in CORE:
			continue
		var row := StatRow.new(r[3], r[1], _value_text(key, r[2], v), _tone(key, v, on))
		row.hovered.connect(_show_sources.bind(r))
		_list.add_child(row)
		Selector.follow(row)
		if first == null:
			first = row
	_show_sources(ROWS[3])   # mặc định: Damage
	if _b.tray.is_empty():
		_dishes.add_child(_lbl("—", Color("5a6988")))
	for id in _b.order:
		var d := DishDB.get_dish(id)
		if d.is_empty():
			continue
		var dv := VBoxContainer.new()
		dv.add_theme_constant_override(&"separation", 0)
		var di := TextureRect.new()
		di.texture = Icons.dish(id)
		di.custom_minimum_size = Vector2(36, 36)
		di.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		di.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		di.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		dv.add_child(di)
		var st := _lbl("★".repeat(int(_b.tray[id].level) + 1), UISkin.GOLD, 10)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dv.add_child(st)
		var did: String = id
		RichTip.attach(dv, func(): return Tips.dish_tip(_b, did))
		_dishes.add_child(dv)


## Khung phải: chỉ số đang chọn đến từ đâu (gốc + từng nguồn), tổng vàng kim to ở trên
func _show_sources(r: Array) -> void:
	for c in _src.get_children():
		c.queue_free()
	var key: String = r[0]
	var v := _b.stat(key)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 10)
	top.add_child(UISkin.svg_icon(r[3], 30))
	top.add_child(_lbl(r[1], Color("e8ecf2"), 20))
	_src.add_child(top)
	var total := v
	if key == "crit":
		total += 5.0
	var big := _lbl(_value_text(key, r[2], total) if not (is_zero_approx(total)) else "0", UISkin.GOLD, 30)
	_src.add_child(big)
	_src.add_child(PxUI.Rule.new(""))
	if BASE.has(key):
		_src.add_child(_src_row(BASE[key][0], "%d%%" % roundi(BASE[key][1]) if BASE[key][1] != 0.0 else ""))
	var any := false
	for s in _b.stat_sources(key):
		_src.add_child(_src_row(String(s[0]), _value_text(key, r[2], float(s[1]))))
		any = true
	if not any and not BASE.has(key):
		_src.add_child(_lbl("No source yet", Color("5a6988"), 14))


func _src_row(name: String, val: String) -> Control:
	var h := HBoxContainer.new()
	var a := _lbl(name, Color("c0cbdc"), 15)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(_lbl(val, UISkin.GOLD, 15))
	return h


func _chip(icon: Control, text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	h.add_child(_lbl(text, Color("e8ecf2")))
	return h


func _lbl(t: String, c: Color, sz := 17) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override(&"font_size", UISkin.fs(sz))
	l.add_theme_color_override(&"font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _value_text(key: String, kind: String, v: float) -> String:
	if kind == "cd" or kind == "kills":
		if v <= 0.0 or v >= 999.0:
			return "—"
		return ("%ds" if kind == "cd" else "/%d kills") % int(v)
	if is_zero_approx(v):
		return "—"
	match kind:
		"pct":
			return "%+d%%" % roundi(v) if key != "crit" or v < 5.0 or true else ""
		"dps":
			return "%d/s" % int(v)
	return "%+d" % int(v) if v == floorf(v) else "%+.1f" % v


func _tone(key: String, v: float, on: bool) -> Color:
	if not on:
		return Color("5a6988")
	if key in NEG:
		return Color("e43b44")
	return UISkin.GOLD


## Một dòng chỉ số: icon · tên · số. Rê chuột: nền sáng + vạch vàng trượt vào từ trái.
class StatRow extends Control:
	signal hovered
	var icon := ""
	var label := ""
	var value := ""
	var col := Color.WHITE
	var _h := 0.0
	var _hot := false
	static var _tex := {}

	func _init(ic: String, l: String, v: String, c: Color) -> void:
		icon = ic
		label = l
		value = v
		col = c
		custom_minimum_size = Vector2(330, 34)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL

	func _notification(w: int) -> void:
		if w == NOTIFICATION_MOUSE_ENTER or w == NOTIFICATION_FOCUS_ENTER:
			_hot = true
			hovered.emit()
		elif w == NOTIFICATION_MOUSE_EXIT or w == NOTIFICATION_FOCUS_EXIT:
			_hot = false

	func _process(d: float) -> void:
		var t := 1.0 if _hot else 0.0
		if absf(_h - t) > 0.001:
			_h = move_toward(_h, t, d * 7.0)
			queue_redraw()

	func _draw() -> void:
		var e := ease(_h, 0.4)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.06 * e))
		draw_rect(Rect2(0, 4, 3, size.y - 8), Color(UISkin.GOLD, e))
		if not _tex.has(icon):
			var t: Texture2D = load("res://assets/ui/svg/clock/" + icon + ".svg")
			_tex[icon] = ImageTexture.create_from_image(t.get_image())
		var dim := col == Color("5a6988")
		var ic_mod := Color(1, 1, 1, 0.4) if dim else Color.WHITE
		draw_texture_rect(_tex[icon], Rect2(Vector2(10 + 4 * e, (size.y - 20) * 0.5), Vector2(20, 20)), false, ic_mod)
		var f := get_theme_default_font()
		var fs := UISkin.fs(17)
		var base := size.y * 0.5 + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
		draw_string(f, Vector2(42 + 4 * e, base), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color("5a6988") if dim else Color("e8ecf2").lerp(Color.WHITE, e))
		var vw := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(size.x - 10 - vw, base), value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
