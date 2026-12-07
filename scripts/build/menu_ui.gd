class_name MenuUI
extends CanvasLayer
## Thực Đơn: dải 5 món giữa đáy màn hình trong trận (món đang lên sáng vàng, thanh Phục Vụ),
## và màn sắp thực đơn (ở làng: chọn từ 6 món cơ bản; ở lửa trại: nhận 1 trong 3 món mời, sắp lại thứ tự).
## Bấm món mời rồi bấm một chỗ = đặt vào. Bấm hai chỗ = đổi chỗ.

signal closed

const SLOT := 52.0
const GAP := 18.0

var menu: ChefMenu
var _bar: Control
var _icons: Array[TextureRect] = []
var _t := 0.0
var _flash := {}            # chỗ -> thời gian loé khi vừa lên món
var _edit: Control
var _offers: Array = []
var _keep_offers := false    # làng: món mời không mất khi chọn
var _sel_offer := -1
var _sel_slot := -1
var _taken := false          # lửa trại: đã nhận 1 món


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bar.size = Vector2(SLOT * 5 + GAP * 4 + 24, SLOT + 46)
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	for i in ChefMenu.SLOTS:
		var tr := _icon_rect(Vector2(40, 40))
		_bar.add_child(tr)
		_icons.append(tr)


func bind(m: ChefMenu) -> void:
	menu = m
	menu.changed.connect(_bar.queue_redraw)
	menu.served.connect(func(ev: Dictionary): _flash[int(ev.i)] = 0.6)


func _process(delta: float) -> void:
	_t += delta
	for k in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
	var vs := get_viewport().get_visible_rect().size
	_bar.position = Vector2(vs.x * 0.5 - _bar.size.x * 0.5, vs.y - _bar.size.y - 14)
	_bar.visible = menu != null and _edit == null
	if _bar.visible:
		_bar.queue_redraw()


func _icon_rect(sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size = sz
	return tr


static func icon_of(id: String) -> Texture2D:
	var t := LarderData.drop_icon(id)
	return t if t else Icons.flavor(LarderData.flavor(id))


func _slot_rect(i: int) -> Rect2:
	return Rect2(Vector2(12 + i * (SLOT + GAP), 8), Vector2(SLOT, SLOT))


## Nối giữa chỗ i và chỗ i+1: cùng vị liền nhau = Lốc (cấp theo độ dài chuỗi), "" nếu không
func _link(i: int) -> String:
	var a := menu.flavor(i)
	if a == "" or a != menu.flavor(i + 1):
		return ""
	var lv := menu.streak(i + 1) - 1
	return "Whirl" if lv < 3 else "MEGA"


func _draw_bar() -> void:
	if menu == null:
		return
	var font := UISkin.serif()
	var ci := _bar
	ci.draw_rect(Rect2(Vector2.ZERO, _bar.size), Color(UISkin.INK, 0.72))
	ci.draw_rect(Rect2(Vector2.ZERO, _bar.size), Color(UISkin.MIST, 0.3), false, 1.5)
	for i in ChefMenu.SLOTS:
		var r := _slot_rect(i)
		var f := menu.flavor(i)
		var on := i == menu.cur
		var fc: Color = DishDB.FLAVORS[f].color if f != "" else Color(UISkin.MIST, 0.3)
		ci.draw_rect(r, Color(0.1, 0.1, 0.17, 0.95))
		ci.draw_rect(r, Color(fc, 0.18 if not on else 0.4))
		var fl: float = _flash.get(i, 0.0)
		if fl > 0.0:
			ci.draw_rect(r.grow(6.0 * fl), Color(fc, fl), false, 3.0)
		ci.draw_rect(r, UISkin.GOLD if on else Color(fc, 0.6), false, 3.0 if on else 1.5)
		_icons[i].visible = f != ""
		if f != "":
			_icons[i].texture = icon_of(menu.dishes[i])
			_icons[i].position = r.position + Vector2(6, 6)
			_icons[i].modulate = Color.WHITE if on else Color(0.8, 0.8, 0.85)
		ci.draw_string(font, r.position + Vector2(0, SLOT + 15), ChefMenu.COURSES[i], HORIZONTAL_ALIGNMENT_CENTER, SLOT, 11,
				UISkin.GOLD if on else Color(UISkin.MIST, 0.7))
		if i < ChefMenu.SLOTS - 1:
			var lk := _link(i)
			if lk != "":
				var mid := Vector2(r.end.x + GAP * 0.5, r.position.y + SLOT * 0.5)
				ci.draw_string(font, mid + Vector2(-GAP, 4), lk, HORIZONTAL_ALIGNMENT_CENTER, GAP * 2, 10, UISkin.GOLD)
	# thanh Phục Vụ
	var bar := Rect2(Vector2(12, _bar.size.y - 12), Vector2(_bar.size.x - 24, 6))
	ci.draw_rect(bar, Color(0, 0, 0, 0.6))
	var k := clampf(menu.meter / menu.need(), 0.0, 1.0)
	var col := UISkin.GOLD if k < 0.9 else Color(1.0, 0.95, 0.6).lerp(UISkin.GOLD, 0.5 + 0.5 * sin(_t * 14.0))
	ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), col)


# ------------------------------------------------------------------ màn sắp thực đơn
func is_editing() -> bool:
	return _edit != null


## offers: id món mời. keep: làng (món mời dùng lại được nhiều lần).
func open_edit(offers: Array, title: String, keep := false) -> void:
	_offers = offers.duplicate()
	_keep_offers = keep
	_sel_offer = -1
	_sel_slot = -1
	_taken = false
	if _edit:
		_edit.queue_free()
	_edit = Control.new()
	_edit.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edit.mouse_filter = Control.MOUSE_FILTER_STOP
	_edit.set_meta(&"title", title)
	add_child(_edit)
	_redraw_edit()


func _redraw_edit() -> void:
	for c in _edit.get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(UISkin.INK, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit.add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 16)
	_edit.add_child(box)
	box.add_child(_label(String(_edit.get_meta(&"title")), 28, UISkin.GOLD))
	box.add_child(_label("Click a dish, then a course. Click two courses to swap.", 14, UISkin.MIST))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	box.add_child(row)
	for i in ChefMenu.SLOTS:
		var id: String = menu.dishes[i]
		var b := _card(id, ChefMenu.COURSES[i], i == _sel_slot)
		b.pressed.connect(_click_slot.bind(i))
		row.add_child(b)
		if i < ChefMenu.SLOTS - 1:
			var lk := _link(i)
			row.add_child(_label(lk if lk != "" else "·", 13, UISkin.GOLD if lk != "" else Color(UISkin.MIST, 0.4)))
	if not _offers.is_empty() and not _taken:
		box.add_child(_label("Take one" if not _keep_offers else "Dishes", 18, UISkin.CREAM))
		var orow := HBoxContainer.new()
		orow.alignment = BoxContainer.ALIGNMENT_CENTER
		orow.add_theme_constant_override(&"separation", 10)
		box.add_child(orow)
		for k in _offers.size():
			var b2 := _card(String(_offers[k]), "", k == _sel_offer)
			b2.pressed.connect(_click_offer.bind(k))
			orow.add_child(b2)
	var go := Button.new()
	go.text = "  Serve it!  " if menu.filled() > 0 else "  Pick a dish  "
	go.disabled = menu.filled() == 0
	go.focus_mode = Control.FOCUS_NONE
	go.add_theme_font_override(&"font", UISkin.serif())
	go.add_theme_font_size_override(&"font_size", 22)
	go.pressed.connect(_close_edit)
	var gc := CenterContainer.new()
	gc.add_child(go)
	box.add_child(gc)
	box.reset_size()
	box.position = get_viewport().get_visible_rect().size * 0.5 - box.size * 0.5


func _label(t: String, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", UISkin.serif())
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _card(id: String, course: String, sel: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 190)
	var f := LarderData.flavor(id) if id != "" else ""
	var fc: Color = DishDB.FLAVORS[f].color if f != "" else Color(UISkin.MIST, 0.4)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.11, 0.2, 0.95)
	st.border_color = UISkin.GOLD if sel else Color(fc, 0.7)
	st.set_border_width_all(4 if sel else 2)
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
	if course != "":
		v.add_child(_label(course, 13, Color(UISkin.MIST, 0.8)))
	if id == "":
		v.add_child(_label("empty", 15, Color(UISkin.MIST, 0.5)))
		return b
	var ic := TextureRect.new()
	ic.texture = icon_of(id)
	ic.custom_minimum_size = Vector2(56, 56)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	v.add_child(_label(LarderData.ing_name(id), 15, UISkin.CREAM))
	var slot := ChefMenu.COURSES.find(course)
	# trong thực đơn: tác dụng theo món đang đặt; món mời: kỹ năng khi làm Món chính
	var what := ChefMenu.effect_text(slot, f) if slot >= 0 else "Main: " + String(ChefMenu.BURST_TEXT.get(f, ""))
	v.add_child(_label(DishDB.FLAVORS[f].name + ": " + what, 12, fc))
	var rule := _label(ChefMenu.WHIRL_TEXT, 11, UISkin.MIST)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.custom_minimum_size.x = 136
	v.add_child(rule)
	return b


func _click_offer(k: int) -> void:
	_sel_offer = -1 if _sel_offer == k else k
	_sel_slot = -1
	_redraw_edit()


func _click_slot(i: int) -> void:
	if _sel_offer >= 0:
		menu.put(i, String(_offers[_sel_offer]))
		if not _keep_offers:
			_taken = true
		_sel_offer = -1
		Sfx.play(&"reward", -6.0, 1.3)
	elif _sel_slot >= 0:
		if _sel_slot != i:
			menu.swap(_sel_slot, i)
			Sfx.play(&"reward", -8.0, 1.6)
		_sel_slot = -1
	else:
		_sel_slot = i
	_redraw_edit()


func _close_edit() -> void:
	if _edit:
		_edit.queue_free()
		_edit = null
	closed.emit()
