class_name MenuUI
extends CanvasLayer
## Thực Đơn: dải 5 món giữa đáy màn hình trong trận (món đang lên sáng vàng, thanh Phục Vụ),
## và màn sắp thực đơn (ở làng: chọn từ 6 món cơ bản; ở lửa trại: nhận 1 trong 3 món mời, sắp lại thứ tự).
## Bấm món mời rồi bấm một chỗ = đặt vào. Bấm hai chỗ = đổi chỗ.

signal closed
## Lửa trại: món được chọn mang về làng (kho món)
signal picked(id: String)

const SLOT := 72.0   # đĩa sứ 36 ô x2 px, lòng đĩa ~55px; icon món 32px nằm gọn trong lòng
const ENDS := 22.0   # chỗ cho nĩa / thìa hai đầu
const TOP := 30.0    # chỗ cho lửa + khói trên đĩa đang lên
const GAP := 20.0
const AURA := 136.0  # vùng lửa shader quanh đĩa (ui_dish_aura), ô 2px
const AURA_SH := preload("res://shaders/ui_dish_aura.gdshader")
const METER_SH := preload("res://shaders/ui_serve_meter.gdshader")
const WAVE_SH := preload("res://shaders/ui_plate_wave.gdshader")
## hiệu ứng quanh đĩa theo vị (ui_dish_aura mode): cay lửa, nổ tia lửa, sốc sét, chua bong bóng độc,
## ngọt sao lấp lánh, umami hạt sáng bay vòng
const AURA_MODE := {"spicy": 0, "boom": 1, "shock": 2, "sour": 3, "sweet": 4, "umami": 5}
## Icon món (pixel trắng viền đen, tools/gen_menu_svg.py) - không vẽ khung chữ nhật
const COURSE_ICON := ["course_starter", "course_soup", "course_main", "course_side", "course_dessert"]
const MENU_SVG := "res://assets/ui/svg/menu/"


static func glyph(name: String) -> Texture2D:
	return load(MENU_SVG + name + ".svg")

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
var _dias: Array[TextureRect] = []
var _bands: Array[TextureRect] = []
var _ends: Array = []
var _steam: TextureRect
var _glyphs: Array[TextureRect] = []
var _joins: Array[TextureRect] = []
var _auras: Array[ColorRect] = []
var _knots: Array[TextureRect] = []
var _meter: ColorRect
var _taken := false          # lửa trại: đã nhận 1 món
var _pick := false           # lửa trại: chỉ chọn 1 món mang về, không sắp thực đơn giữa trận


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bar.size = Vector2(SLOT * 5 + GAP * 4 + 24 + ENDS * 2, TOP + SLOT + 50)
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	# lửa pixel quanh đĩa (shader, sau đĩa) + thanh Phục Vụ dòng lửa chảy
	for i in ChefMenu.SLOTS:
		var a := aura_node(i * 7.3)
		_bar.add_child(a)
		_auras.append(a)
	_meter = ColorRect.new()
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.material = ShaderMaterial.new()
	_meter.material.shader = METER_SH
	_meter.size = Vector2(_bar.size.x - 24, 8)
	_meter.position = Vector2(12, _bar.size.y - 12)
	_meter.material.set_shader_parameter("cells", _meter.size / 2.0)
	# vàng kim (HUD đen-vàng): vệt chảy vàng đậm / vàng sáng, đầu thanh gần trắng
	_meter.material.set_shader_parameter("c_a", Color("fee761"))
	_meter.material.set_shader_parameter("c_b", Color("feae34"))
	_meter.material.set_shader_parameter("c_hot", Color("fff6d0"))
	_bar.add_child(_meter)
	# đĩa thoi + icon món (trắng viền đen) + nối lốc: node TextureRect (giữ trong suốt của SVG)
	_ends = [_tex_node(glyph("fork"), false), _tex_node(glyph("spoon"), false)]
	for i in ChefMenu.SLOTS:
		_dias.append(_tex_node(glyph("plate"), false))
		_bands.append(_tex_node(glyph("plate_band"), false))
		_bands[i].material = wave_mat(72.0, i * 0.17)
		_glyphs.append(_tex_node(glyph(COURSE_ICON[i] + "_s"), false))
		_joins.append(_tex_node(glyph("whirl_s"), false))
		_knots.append(_tex_node(glyph("knot"), false))
	_steam = _tex_node(glyph("steam"), false)
	for i in ChefMenu.SLOTS:
		var tr := _icon_rect(Vector2(32, 32))
		_bar.add_child(tr)
		_icons.append(tr)
		var mm := ShaderMaterial.new()   # icon món đơn sắc đen-trắng / đen-vàng kim
		mm.shader = preload("res://shaders/mono_ramp.gdshader")
		_icons[-1].material = mm


## Vùng lửa shader AURA x AURA, tâm đặt trùng tâm đĩa 72px (lệch -18)
static func aura_node(seed: float) -> ColorRect:
	var a := ColorRect.new()
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.size = Vector2(AURA, AURA)
	var m := ShaderMaterial.new()
	m.shader = AURA_SH
	m.set_shader_parameter("px", AURA / 2.0)
	m.set_shader_parameter("r_in", SLOT / AURA)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("power", 0.0)
	a.material = m
	return a


## Màu + kiểu hiệu ứng theo vị: lõi sáng, giữa = màu vị, mép tối
static func aura_colors(a: ColorRect, c: Color, f := "spicy") -> void:
	var m: ShaderMaterial = a.material
	m.set_shader_parameter("mode", AURA_MODE.get(f, 0))
	m.set_shader_parameter("c_core", c.lerp(Color(1, 0.97, 0.8), 0.6))
	m.set_shader_parameter("c_mid", c)
	# mép: tối dần về tím than (tránh nâu khi màu vị là kem / cam)
	m.set_shader_parameter("c_edge", c.lerp(Color("#3e2731") if f == "spicy" else Color("#5a4a8a"), 0.55))


## Hoa văn tỏa sóng (lớp cánh): vòng sáng chạy từ chỉ vàng ra ngọn cánh
static func wave_mat(size: float, seed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WAVE_SH
	m.set_shader_parameter("px", size)
	m.set_shader_parameter("seed", seed)
	return m


func _tex_node(t: Texture2D, stretch: bool) -> TextureRect:
	var n := TextureRect.new()
	n.texture = t
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if stretch:
		n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		n.stretch_mode = TextureRect.STRETCH_SCALE
	else:
		n.size = t.get_size()
	_bar.add_child(n)
	return n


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
	# phóng nguyên lần theo độ phân giải (720p/1080p x1, 1440p x2, 4K x3) - không phóng lẻ
	var sc := maxf(1.0, floorf(vs.y / 700.0))
	_bar.scale = Vector2(sc, sc)
	_bar.position = Vector2(vs.x * 0.5 - _bar.size.x * sc * 0.5, vs.y - (_bar.size.y + 14) * sc).round()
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
	return Rect2(Vector2(12 + ENDS + i * (SLOT + GAP), TOP), Vector2(SLOT, SLOT))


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
	var r0 := _slot_rect(0)
	var r4 := _slot_rect(ChefMenu.SLOTS - 1)
	UISkin.draw_rule(ci, Vector2(r0.position.x - 4, r0.get_center().y - 1), r4.end.x - r0.position.x + 8, 0, 2.0)
	_ends[0].position = Vector2(r0.position.x - ENDS - 2, r0.get_center().y - _ends[0].size.y * 0.5).round()
	_ends[1].position = Vector2(r4.end.x + 6, r4.get_center().y - _ends[1].size.y * 0.5).round()
	_steam.visible = menu.cur >= 0
	var k := clampf(menu.meter / menu.need(), 0.0, 1.0)
	var hot := smoothstep(0.8, 1.0, k)
	# món sắp lên: món có mặt kế sau món đang trên bàn - lửa nhen theo thanh Phục Vụ
	var nxt := -1
	for s in ChefMenu.SLOTS:
		var j := posmod(menu.cur + 1 + s, ChefMenu.SLOTS)
		if menu.dishes[j] != "":
			nxt = j
			break
	for i in ChefMenu.SLOTS:
		var r := _slot_rect(i)
		var f := menu.flavor(i)
		var on := i == menu.cur
		var fc: Color = DishDB.FLAVORS[f].color if f != "" else Color(UISkin.MIST, 0.3)
		# đĩa sứ: viền trong theo màu vị, món đang lên viền vàng + khói, vừa lên thì loé trắng
		var fl: float = _flash.get(i, 0.0)
		_dias[i].position = r.position
		# lửa: món sắp lên nhen dần theo thanh, gần đầy thì phập phồng, vừa lên món thì bùng
		var pw := 0.0
		if i == nxt:
			pw = 0.6 + 0.6 * k + hot * (0.3 + 0.3 * sin(_t * 9.0))
		pw += fl * 3.0
		_auras[i].visible = pw > 0.01
		_auras[i].position = r.position - Vector2.ONE * (AURA - SLOT) * 0.5
		_auras[i].material.set_shader_parameter("power", pw)
		aura_colors(_auras[i], UISkin.GOLD, "sweet")   # lửa vàng kim (HUD đen-vàng, không màu vị)
		_bands[i].material.set_shader_parameter("strength", 1.6 if i == nxt else 0.7)
		_bands[i].position = r.position
		_bands[i].modulate = (UISkin.GOLD if on or i == nxt else Color(0.62, 0.62, 0.66)).lerp(Color.WHITE, fl)
		if on:
			_steam.position = Vector2(r.position.x + round((SLOT - _steam.size.x) * 0.5), r.position.y - _steam.size.y + 2)
		_icons[i].visible = f != ""
		if f != "":
			_icons[i].texture = icon_of(menu.dishes[i])
			_icons[i].position = r.position + Vector2(20, 20)
			_icons[i].material.set_shader_parameter("light", Color("fee761") if on or i == nxt else Color(0.92, 0.92, 0.95))
		var g := _glyphs[i]
		g.position = Vector2(r.position.x + round((SLOT - g.size.x) * 0.5), r.end.y + 6)
		g.modulate = UISkin.GOLD if on else Color(1, 1, 1, 0.75)
		var jn := _joins[i]
		jn.visible = i < ChefMenu.SLOTS - 1 and _link(i) != ""
		if jn.visible:
			var mid := Vector2(r.end.x + GAP * 0.5, r.position.y + SLOT * 0.5)
			jn.position = (mid - jn.size * 0.5).round()
			jn.modulate = UISkin.GOLD
		var kn := _knots[i]
		kn.visible = i < ChefMenu.SLOTS - 1 and not jn.visible
		kn.position = (Vector2(r.end.x + GAP * 0.5, r.position.y + SLOT * 0.5) - kn.size * 0.5).round()
		kn.modulate = UISkin.GOLD
	# thanh Phục Vụ: viền mực, ruột là shader lửa chảy
	ci.draw_rect(Rect2(_meter.position, _meter.size).grow(2.0), UISkin.INK)
	_meter.material.set_shader_parameter("fill", k)


# ------------------------------------------------------------------ màn sắp thực đơn
func is_editing() -> bool:
	return _edit != null


## offers: id món mời. keep: làng (món mời dùng lại được nhiều lần).
func open_edit(offers: Array, title: String, keep := false) -> void:
	_pick = false
	_open(offers, title, keep)


## Lửa trại: chọn 1 trong các món mời để mang về kho món ở làng (sắp thực đơn chỉ ở làng)
func open_pick(offers: Array, title: String) -> void:
	_pick = true
	_open(offers, title, false)


func _open(offers: Array, title: String, keep: bool) -> void:
	layer = 50   # màn sắp thực đơn nằm trên hộp thoại (40), không bị che nút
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
	if _pick:
		box.add_child(_label("Take one dish home. Set your menu in the village.", 14, UISkin.MIST))
	else:
		box.add_child(_label("Click a dish, then a course. Click two courses to swap.  " + ChefMenu.WHIRL_TEXT + ".", 14, UISkin.MIST))
	var row := HBoxContainer.new()
	row.visible = not _pick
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
			var jn := TextureRect.new()
			jn.texture = glyph("whirl") if lk != "" else glyph("knot")
			jn.modulate = UISkin.GOLD
			jn.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			jn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			jn.custom_minimum_size = Vector2(34, 34)
			jn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			jn.tooltip_text = ChefMenu.WHIRL_TEXT if lk != "" else ""
			row.add_child(jn)
	if not _offers.is_empty() and not _taken:
		if not _pick:
			box.add_child(_label("Take one" if not _keep_offers else "Dishes", 18, UISkin.CREAM))
		# kho món ở làng có thể nhiều: xuống dòng thay vì tràn màn
		var orow := HFlowContainer.new()
		orow.alignment = FlowContainer.ALIGNMENT_CENTER
		orow.custom_minimum_size.x = minf(get_viewport().get_visible_rect().size.x - 80.0, 1100.0)
		orow.add_theme_constant_override(&"h_separation", 10)
		orow.add_theme_constant_override(&"v_separation", 6)
		box.add_child(orow)
		for k in _offers.size():
			var b2 := _card(String(_offers[k]), "", k == _sel_offer)
			b2.pressed.connect(_click_offer.bind(k))
			orow.add_child(b2)
	var go := Button.new()
	go.text = "  Done  " if menu.filled() > 0 else "  Pick a dish  "
	go.disabled = menu.filled() == 0
	if _pick:
		go.text = "  Skip  "
		go.disabled = false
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
	b.custom_minimum_size = Vector2(140, 200)
	for st in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var f := LarderData.flavor(id) if id != "" else ""
	var fc: Color = DishDB.FLAVORS[f].color if f != "" else Color(UISkin.MIST, 0.4)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override(&"separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var slot := ChefMenu.COURSES.find(course)
	if slot >= 0:
		var ci := TextureRect.new()
		ci.texture = glyph(COURSE_ICON[slot])
		ci.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ci.custom_minimum_size = Vector2(0, 36)
		ci.modulate = UISkin.GOLD if sel else Color.WHITE
		ci.tooltip_text = course
		ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ci)
	# đĩa sứ lớn 108px (lòng ~83px) + món 16px x3 đặt giữa, không chạm vành
	var plate := Control.new()
	plate.custom_minimum_size = Vector2(108, 108)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(plate)
	if sel and id != "":
		var au := aura_node(float(id.hash() % 97))
		au.position = -Vector2.ONE * (AURA - 108.0) * 0.5
		au.material.set_shader_parameter("r_in", 108.0 / AURA)
		au.material.set_shader_parameter("power", 0.8)
		aura_colors(au, fc, f)
		plate.add_child(au)
	for nm in ["plate_l", "plate_band_l"]:
		var t := TextureRect.new()
		t.texture = glyph(nm)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(t)
	var band: TextureRect = plate.get_child(plate.get_child_count() - 1)
	band.modulate = UISkin.GOLD if sel else fc
	band.material = wave_mat(108.0, float(id.hash() % 13) * 0.07)
	band.material.set_shader_parameter("strength", 1.6 if sel else 0.8)
	b.mouse_entered.connect(func(): band.modulate = (UISkin.GOLD if sel else fc).lightened(0.4))
	b.mouse_exited.connect(func(): band.modulate = UISkin.GOLD if sel else fc)
	if id == "":
		return b
	var ic := TextureRect.new()
	ic.texture = icon_of(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# phóng nguyên lần vừa lòng đĩa ~60px trong vòng vàng (icon 16px x3, 32px x1) - không đè hoa văn
	var isz := float(ic.texture.get_width()) * maxf(1.0, floorf(56.0 / ic.texture.get_width()))
	ic.size = Vector2(isz, isz)
	ic.position = Vector2(54 - isz * 0.5, 54 - isz * 0.5)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(ic)
	v.add_child(_label(LarderData.ing_name(id), 15, UISkin.CREAM))
	# chỉ vàng có hạt ngăn tên và tác dụng
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(0, 8)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func(): UISkin.draw_rule(rule, Vector2(rule.size.x * 0.5 - 30, 2), 60, 3, 1.0))
	v.add_child(rule)
	# trong thực đơn: tác dụng theo món đang đặt; món mời: kỹ năng khi làm Món chính
	var what := ChefMenu.effect_text(slot, f) if slot >= 0 else "Main: " + String(ChefMenu.BURST_TEXT.get(f, ""))
	var eff := _label(what, 12, fc)   # màu chữ đã cho biết vị
	eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff.custom_minimum_size.x = 112
	v.add_child(eff)
	return b


func _click_offer(k: int) -> void:
	if _pick:
		Sfx.play(&"reward", -6.0, 1.3)
		picked.emit(String(_offers[k]))
		_close_edit()
		return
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
	layer = 9
	closed.emit()
