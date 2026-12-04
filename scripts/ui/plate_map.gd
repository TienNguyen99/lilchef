class_name PlateMap
extends CanvasLayer
## Màn chọn khu: Đĩa Thế Giới vẽ bằng code (cùng kiểu đĩa sứ HUD v4).
## Vành sứ, vết nứt = ranh giới vùng, đĩa khu, chỉ vàng = đường đã đi, hạt vàng = Đường Ghép.
## Chỉ chọn được khu kề (PlateData.next). Chuột: bấm khu. Phím: trái/phải đổi, xác nhận để đi.
## Đứng ở lửa trại: bấm Làng ở giữa đĩa để về.

signal picked(zone: int)
signal home

const WELL := Color(0.149, 0.169, 0.267)
const SUN := Color(0.996, 0.906, 0.38)
const SAUCE := Color(0.894, 0.231, 0.267)
## bán kính (tỉ lệ R): làng, ranh 5 vòng, mép lòng đĩa. Tâm điểm theo PlateData.polar.
const R_VILLAGE := 0.15
const R_RINGS := [0.17, 0.3, 0.43, 0.56, 0.69, 0.82]

var _canvas: Control
var _cur := -1
var _opts: Array[int] = []   # -2 = Làng
var _sel := 0
var _t := 0.0


func _ready() -> void:
	layer = 60
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw)
	_canvas.gui_input.connect(_on_gui)
	add_child(_canvas)


## cur = khu đang đứng (-1: ở làng). can_home: đứng ở lửa trại, cho về làng.
func open(cur: int, can_home := false) -> void:
	_cur = cur
	_opts = PlateData.next(cur)
	if can_home:
		_opts.append(-2)
	_sel = 0
	visible = true
	_canvas.queue_redraw()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto-pick="):
			_sel = clampi(a.trim_prefix("--auto-pick=").to_int(), 0, _opts.size() - 1)
	if "--auto-zone" in OS.get_cmdline_user_args() and not _opts.is_empty():
		get_tree().create_timer(2.5).timeout.connect(_go)


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_canvas.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if not visible or _opts.is_empty():
		return
	if e.is_action_pressed(&"ui_right") or e.is_action_pressed(&"ui_down"):
		_sel = (_sel + 1) % _opts.size()
	elif e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_up"):
		_sel = (_sel - 1 + _opts.size()) % _opts.size()
	elif e.is_action_pressed(&"ui_accept"):
		_go()
	elif e.is_action_pressed(&"ui_cancel") and _cur < 0:
		close()   # ở làng: đóng bản đồ
	else:
		return
	get_viewport().set_input_as_handled()


func _on_gui(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var g := _geo()
	for i in _opts.size():
		var p: Vector2 = g.c if _opts[i] == -2 else pos(_opts[i], g.c, g.r)
		var hit: float = g.r * (R_VILLAGE if _opts[i] == -2 else 0.07)
		if e.position.distance_to(p) < hit:
			if _sel == i:
				_go()
			_sel = i
			return


func _go() -> void:
	if not visible or _opts.is_empty():
		return
	var z: int = _opts[_sel]
	visible = false
	if z == -2:
		home.emit()
	else:
		picked.emit(z)


func _geo() -> Dictionary:
	var s := _canvas.size
	var r := minf(s.y * 0.4, s.x * 0.3)
	return {"c": Vector2(s.x * 0.42, s.y * 0.52), "r": r}


static func angle(reg: int) -> float:
	return -PI * 0.5 + reg * TAU / 6.0


static func pos(z: int, c: Vector2, r: float) -> Vector2:
	var pp := PlateData.polar(z)
	return c + Vector2.from_angle(angle(PlateData.region(z)) + pp.y) * r * pp.x


# =================================================================== VẼ
func _draw() -> void:
	var ci := _canvas
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color(UISkin.INK, 0.88))
	var g := _geo()
	var c: Vector2 = g.c
	var r: float = g.r
	var font := UISkin.serif()
	draw_plate(ci, c, r, _cur, PlateData.route)
	# đĩa khu
	var selz: int = _opts[_sel] if not _opts.is_empty() else -1
	for z in PlateData.COUNT:
		var p := pos(z, c, r)
		var k := PlateData.kind(z)
		var pr := r * (0.06 if k == "chef" else (0.055 if k == "gate" else (0.04 if k in ["side", "camp"] else 0.048)))
		var col: Color = DishDB.FLAVORS[PlateData.flavor(z)].color
		var opt := z in _opts
		var fill := WELL.lightened(0.12)
		if z == _cur:
			fill = SUN
		elif PlateData.cleared(z):
			fill = UISkin.CREAM
		ci.draw_circle(p, pr + 3.0, UISkin.INK)
		ci.draw_circle(p, pr, fill)
		ci.draw_arc(p, pr - 1.5, 0, TAU, 32, col if (opt or PlateData.is_boss(z)) else Color(UISkin.MIST, 0.35), 3.0, true)
		if opt:
			var pulse := 0.5 + 0.5 * sin(_t * 5.0)
			ci.draw_arc(p, pr + 6.0 + pulse * 3.0, 0, TAU, 40, Color(col, 0.5 + 0.5 * pulse) if z == selz else Color(col, 0.45), 2.0, true)
		var ic := _icon(z)
		if PlateData.has_camp(z) and PlateData.camp_lit(z):
			flame(ci, p, pr * 0.6)
		elif ic:
			var isz := Vector2(20, 20)
			ci.draw_texture_rect(ic, Rect2((p - isz * 0.5).round(), isz), false,
					Color(1, 1, 1, 1.0 if (opt or z == _cur or PlateData.cleared(z)) else 0.4))
		if z == selz:   # chỉ ghi tên khu đang chọn (đĩa dày, ghi hết sẽ chồng chữ)
			var nm := PlateData.zone_name(z)
			_text(ci, font, p + Vector2(0, pr + 18), nm, 15, UISkin.CREAM if z != selz else SUN)
	# làng ở giữa
	var home_opt := -2 in _opts
	ci.draw_circle(c, r * R_VILLAGE + 4, UISkin.INK)
	ci.draw_circle(c, r * R_VILLAGE, UISkin.CREAM if not home_opt else SUN.lerp(UISkin.CREAM, 0.5 + 0.5 * sin(_t * 4.0)))
	ci.draw_arc(c, r * R_VILLAGE - 6, 0, TAU, 48, UISkin.INK, 2.0, true)
	_text(ci, font, c + Vector2(0, 8), "Village", 22, UISkin.INK)
	# chữ vùng ngoài vành
	for k in 6:
		var f: String = DishDB.WHEEL[k]
		var lp := c + Vector2.from_angle(angle(k)) * (r * 1.0 + 44.0)
		_text(ci, font, lp, DishDB.FLAVORS[f].name, 24, DishDB.FLAVORS[f].color)
		_text(ci, font, lp + Vector2(0, 20), PlateData.CHEFS[k], 14, UISkin.MIST)
	_info(ci, font, selz)


func _info(ci: Control, font: Font, z: int) -> void:
	var x := ci.size.x * 0.78
	var y := ci.size.y * 0.22
	_text(ci, font, Vector2(x, y), "World Plate", 34, UISkin.GOLD)
	_text(ci, font, Vector2(x, y + 34), "Pairs %d/3" % mini(PlateData.pairs(), 3), 16, UISkin.MIST)
	y += 110
	if z == -2:
		_text(ci, font, Vector2(x, y), "Village", 26, UISkin.CREAM)
		_text(ci, font, Vector2(x, y + 30), "Rest and bring loot home", 15, UISkin.MIST)
	elif z >= 0:
		var f := PlateData.flavor(z)
		_text(ci, font, Vector2(x, y), PlateData.zone_name(z), 26, UISkin.CREAM)
		var rs: String = {"chef": "Rim  ·  Head Chef", "gate": "Ring 3  ·  Gate boss", "side": "Hidden cave", "camp": "Campfire"}.get(PlateData.kind(z), "Ring %d" % PlateData.ring(z))
		_text(ci, font, Vector2(x, y + 30), "%s  ·  %s" % [DishDB.FLAVORS[f].name, rs], 16, DishDB.FLAVORS[f].color)
		_text(ci, font, Vector2(x, y + 54), FloorRun.OBJ_TEXT.get(PlateData.objective(z), ""), 15, UISkin.MIST)
		var tags: Array[String] = []
		if PlateData.is_pair(_cur, z):
			tags.append("Flavor Pair +1")
		if PlateData.has_camp(z):
			tags.append("Campfire" + (" (lit)" if PlateData.camp_lit(z) else ""))
		if PlateData.cleared(z):
			tags.append("Cleared")
		for i in tags.size():
			_text(ci, font, Vector2(x, y + 84 + i * 22), tags[i], 15, UISkin.GOLD)
	_text(ci, font, Vector2(x, ci.size.y * 0.86), "Click a glowing plate", 14, Color(UISkin.MIST, 0.7))


func _icon(z: int) -> Texture2D:
	if PlateData.is_boss(z):
		return Icons.ui("crown")
	match PlateData.objective(z):
		"camp":
			return Icons.room("camp")
		"elite":
			return Icons.ui("star")
		"harvest":
			return Icons.flavor(PlateData.flavor(z))
	return Icons.room("hunt")


static func _text(ci: CanvasItem, font: Font, at: Vector2, s: String, size: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string_outline(font, at - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, UISkin.INK)
	ci.draw_string(font, at - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## Nền đĩa (dùng chung cho màn chọn khu và bản đồ nhỏ HUD): vành sứ, lòng đĩa nhuộm vị, vết nứt, chỉ vàng.
static func draw_plate(ci: CanvasItem, c: Vector2, r: float, _cur_z: int, route: Array) -> void:
	ci.draw_circle(c, r + 4, UISkin.INK)
	ci.draw_circle(c, r, UISkin.CREAM)
	for i in 96:
		ci.draw_circle(c + Vector2.from_angle(TAU * i / 96) * r * 0.965, maxf(1.0, r * 0.005), Color(UISkin.MIST, 0.8))
	ci.draw_circle(c, r * R_RINGS[5] + 4, UISkin.MIST)
	ci.draw_circle(c, r * R_RINGS[5], WELL)
	# lòng đĩa nhuộm màu vị, vòng ngoài tối dần (Sương Vô Vị)
	for k in 6:
		var col: Color = DishDB.FLAVORS[DishDB.WHEEL[k]].color
		for ring in 5:
			var pts := PackedVector2Array()
			var a0 := angle(k) - PI / 6.0
			var r0: float = r * R_RINGS[ring]
			var r1: float = r * R_RINGS[ring + 1]
			for i in 13:
				pts.append(c + Vector2.from_angle(a0 + PI / 3.0 * i / 12.0) * r1)
			for i in 13:
				pts.append(c + Vector2.from_angle(a0 + PI / 3.0 * (12 - i) / 12.0) * r0)
			ci.draw_colored_polygon(pts, Color(col, 0.26 - ring * 0.045))
	for ring in [1, 2, 3, 4]:
		var rr: float = r * R_RINGS[ring]
		for i in 64:
			ci.draw_circle(c + Vector2.from_angle(TAU * i / 64) * rr, maxf(1.0, r * 0.004), Color(UISkin.MIST, 0.3))
	# vết nứt: đường gãy khúc từ làng ra tới mép vành (cố định theo vùng)
	for k in 6:
		var b := angle(k) + PI / 6.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (k + 1)
		var pts := PackedVector2Array()
		var n := 9
		for i in n + 1:
			var t := float(i) / n
			var rr := lerpf(R_RINGS[0], 1.0, t) * r
			var j := 0.0 if (i == 0 or i == n) else rng.randf_range(-0.07, 0.07)
			pts.append(c + Vector2.from_angle(b + j) * rr)
		ci.draw_polyline(pts, UISkin.INK, maxf(2.0, r * 0.012), true)
	# chỉ vàng: đường đã đi (từ làng), hạt vàng ở bước ghép vị
	if route.is_empty():
		return
	var prev := c
	for i in route.size():
		var p := pos(route[i], c, r)
		ci.draw_line(prev, p, UISkin.INK, maxf(4.0, r * 0.02), true)
		ci.draw_line(prev, p, UISkin.GOLD, maxf(2.0, r * 0.01), true)
		if i > 0 and PlateData.is_pair(route[i - 1], route[i]):
			var m := prev.lerp(p, 0.5)
			ci.draw_circle(m, maxf(3.0, r * 0.022) + 2, UISkin.INK)
			ci.draw_circle(m, maxf(3.0, r * 0.022), UISkin.GOLD)
		prev = p


## Lửa trại đã thắp: ngọn lửa nhỏ vẽ bằng code
static func flame(ci: CanvasItem, p: Vector2, s: float) -> void:
	var outer := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.7, s * 0.2), p + Vector2(s * 0.45, s * 0.75),
			p + Vector2(-s * 0.45, s * 0.75), p + Vector2(-s * 0.7, s * 0.2)])
	var inner := PackedVector2Array()
	for v in outer:
		inner.append(p + (v - p) * 0.5 + Vector2(0, s * 0.3))
	ci.draw_colored_polygon(outer, SAUCE)
	ci.draw_polyline(outer + PackedVector2Array([outer[0]]), UISkin.INK, 2.0, true)
	ci.draw_colored_polygon(inner, UISkin.GOLD)
