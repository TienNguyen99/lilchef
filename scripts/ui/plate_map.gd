class_name PlateMap
extends CanvasLayer
## Màn chọn khu: bản đồ "Nhật Ký Du Hành" (đảo 110 điểm, dữ liệu PlateData / journal_map.json) vẽ bằng code.
## Đảo giấy, hồ Vô Vị, ranh giới vùng nét đứt, đường mòn mực, Đường Ghép vàng, chỉ vàng = đường đã đi.
## Chỉ chọn được điểm kề (PlateData.next). Chuột: bấm điểm. Phím: trái/phải đổi, xác nhận để đi.
## Đứng ở lửa trại: bấm Làng để về.

signal picked(zone: int)
signal home

const WELL := Color(0.149, 0.169, 0.267)
const SUN := Color(0.996, 0.906, 0.38)
const SAUCE := Color(0.894, 0.231, 0.267)
const PAPER := Color(0.953, 0.961, 0.973)
const SEA := Color(0.36, 0.44, 0.55)
## r = nửa chiều cao trang nhật ký (330 đơn vị) trên màn hình; pos() đổi toạ độ trang -> màn hình
const HALF := 330.0

var _canvas: Control
var _cur := -1
var _opts: Array[int] = []   # -2 = Làng
var _sel := 0
var _t := 0.0
## Chỉ xem (phím B trong chuyến): không chọn, không đi; B / Esc đóng, game dừng trong lúc xem
var view_only := false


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
func open(cur: int, can_home := false, view := false) -> void:
	_cur = cur
	view_only = view
	_opts = PlateData.next(cur)
	if can_home:
		_opts.append(-2)
	_sel = 0
	visible = true
	if view:
		get_tree().paused = true
		return
	_canvas.queue_redraw()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto-pick="):
			_sel = clampi(a.trim_prefix("--auto-pick=").to_int(), 0, _opts.size() - 1)
	if "--auto-zone" in OS.get_cmdline_user_args() and not _opts.is_empty():
		get_tree().create_timer(2.5).timeout.connect(_go)


func close() -> void:
	visible = false
	if view_only:
		view_only = false
		get_tree().paused = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_canvas.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if visible and view_only and (e.is_action_pressed(&"ui_cancel") or (e is InputEventKey and e.pressed
			and not e.echo and (e as InputEventKey).physical_keycode == KEY_B)):
		close()
		get_viewport().set_input_as_handled()
		return
	if not visible or _opts.is_empty() or view_only:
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
	if view_only:
		return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var g := _geo()
	for i in _opts.size():
		var p: Vector2 = pos(PlateData.VILLAGE if _opts[i] == -2 else _opts[i], g.c, g.r)
		var hit: float = g.r * 0.05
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
	var sz := PlateData.center() * 2.0
	var k := minf(s.x * 0.7 / sz.x, s.y * 0.88 / sz.y)
	return {"c": Vector2(s.x * 0.38, s.y * 0.5), "r": HALF * k}


static func pos(z: int, c: Vector2, r: float) -> Vector2:
	return page(PlateData.xy(z), c, r)


## Toạ độ trang nhật ký -> màn hình
static func page(p: Vector2, c: Vector2, r: float) -> Vector2:
	return c + (p - PlateData.center()) * (r / HALF)


# =================================================================== VẼ
func _draw() -> void:
	var ci := _canvas
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color(UISkin.INK, 0.88))
	var g := _geo()
	var c: Vector2 = g.c
	var r: float = g.r
	var font := UISkin.serif()
	draw_plate(ci, c, r, _cur, PlateData.route)
	# điểm trên đảo
	var selz: int = _cur if view_only else (_opts[_sel] if not _opts.is_empty() else -1)
	for z in range(1, PlateData.COUNT):
		var p := pos(z, c, r)
		var k := PlateData.kind(z)
		var pr := r * (0.05 if k in ["chef", "banquet"] else (0.042 if k == "gate" else (0.026 if k in ["side", "camp", "event"] else 0.032)))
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
			var isz := Vector2.ONE * roundf(pr * 1.5)
			ci.draw_texture_rect(ic, Rect2((p - isz * 0.5).round(), isz), false,
					Color(1, 1, 1, 1.0 if (opt or z == _cur or PlateData.cleared(z)) else 0.4))
		if z == selz:   # chỉ ghi tên khu đang chọn (đĩa dày, ghi hết sẽ chồng chữ)
			var nm := PlateData.zone_name(z)
			_text(ci, font, p + Vector2(0, pr + 18), nm, 15, SUN)
	# làng ở bờ nam
	var home_opt := -2 in _opts
	var vp := pos(PlateData.VILLAGE, c, r)
	var vr := r * 0.055
	ci.draw_circle(vp, vr + 3, UISkin.INK)
	ci.draw_circle(vp, vr, UISkin.CREAM if not home_opt else SUN.lerp(UISkin.CREAM, 0.5 + 0.5 * sin(_t * 4.0)))
	ci.draw_arc(vp, vr - 4, 0, TAU, 40, UISkin.INK, 2.0, true)
	_text(ci, font, vp + Vector2(0, vr + 18), "Village", 18, UISkin.CREAM)
	# tên vùng ở giữa các điểm của vùng
	for k in 6:
		var f: String = DishDB.WHEEL[k]
		var lp := Vector2.ZERO
		for i in PlateData.PER_REGION:
			lp += pos(1 + k * PlateData.PER_REGION + i, c, r)
		lp /= PlateData.PER_REGION
		_text(ci, font, lp, DishDB.FLAVORS[f].name, 22, Color(DishDB.FLAVORS[f].color, 0.85))
	_info(ci, font, selz)


func _info(ci: Control, font: Font, z: int) -> void:
	var x := ci.size.x * 0.78
	var y := ci.size.y * 0.22
	_text(ci, font, Vector2(x, y), "Travel Journal", 32, UISkin.GOLD)
	_text(ci, font, Vector2(x, y + 34), "Pairs %d/3" % mini(PlateData.pairs(), 3), 16, UISkin.MIST)
	y += 110
	if z == -2:
		_text(ci, font, Vector2(x, y), "Village", 26, UISkin.CREAM)
		_text(ci, font, Vector2(x, y + 30), "Rest and bring loot home", 15, UISkin.MIST)
	elif z >= 0:
		var f := PlateData.flavor(z)
		_text(ci, font, Vector2(x, y), PlateData.zone_name(z), 26, UISkin.CREAM)
		var rs: String = {"chef": "Head Chef", "gate": "Gate boss", "side": "Hidden cave", "camp": "Campfire", "event": "Event", "banquet": "Final Banquet"}.get(PlateData.kind(z), "Depth %d" % PlateData.ring(z))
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
	_text(ci, font, Vector2(x, ci.size.y * 0.86), "B: close" if view_only else "Click a glowing spot", 14, Color(UISkin.MIST, 0.7))


func _icon(z: int) -> Texture2D:
	return zone_icon(z)


## Icon của một điểm (dùng chung cho biển ở khe vách)
static func zone_icon(z: int) -> Texture2D:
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


## Nền bản đồ (dùng chung cho màn chọn khu và bản đồ nhỏ HUD): biển, đảo giấy, hồ, ranh vùng, đường mòn, chỉ vàng.
static func draw_plate(ci: CanvasItem, c: Vector2, r: float, _cur_z: int, route: Array) -> void:
	var m := PlateData.map()
	var lw := maxf(1.0, r / HALF)
	var coast := _poly(m.coast, c, r)
	var sea := PackedVector2Array()
	for v in coast:
		sea.append(c + (v - c) * 1.06)
	ci.draw_colored_polygon(sea, Color(SEA, 0.35))
	ci.draw_colored_polygon(coast, PAPER)
	ci.draw_polyline(coast + PackedVector2Array([coast[0]]), UISkin.INK, 2.0 * lw, true)
	# màu vùng nhạt quanh các điểm của vùng (màu nước)
	for k in 6:
		var col: Color = DishDB.FLAVORS[DishDB.WHEEL[k]].color
		for i in PlateData.PER_REGION:
			ci.draw_circle(pos(1 + k * PlateData.PER_REGION + i, c, r), 22.0 * lw, Color(col, 0.10))
	var lake := _poly(m.lake, c, r)
	ci.draw_colored_polygon(lake, Color(SEA, 0.55))
	ci.draw_polyline(lake + PackedVector2Array([lake[0]]), UISkin.INK, 1.5 * lw, true)
	for b in m.borders:
		var pts := _poly(b, c, r)
		for i in pts.size() - 1:
			ci.draw_dashed_line(pts[i], pts[i + 1], Color(UISkin.INK, 0.55), 1.5 * lw, 6.0 * lw)
	# đường mòn / lối phụ / Đường Ghép
	for e in m.edges:
		var a := pos(int(e[0]), c, r)
		var b2 := pos(int(e[1]), c, r)
		match e[2]:
			"trail":
				ci.draw_line(a, b2, Color(UISkin.INK, 0.7), 2.0 * lw, true)
			"side":
				ci.draw_dashed_line(a, b2, Color(UISkin.INK, 0.5), 1.2 * lw, 4.0 * lw)
			"pair":
				ci.draw_dashed_line(a, b2, Color(UISkin.GOLD, 0.9), 2.0 * lw, 5.0 * lw)
	# chỉ vàng: đường đã đi (từ làng), hạt vàng ở bước ghép vị
	if route.is_empty():
		return
	var prev := pos(PlateData.VILLAGE, c, r)
	for i in route.size():
		var p := pos(route[i], c, r)
		ci.draw_line(prev, p, UISkin.INK, 5.0 * lw, true)
		ci.draw_line(prev, p, UISkin.GOLD, 2.5 * lw, true)
		if i > 0 and PlateData.is_pair(route[i - 1], route[i]):
			var mid := prev.lerp(p, 0.5)
			ci.draw_circle(mid, 4.0 * lw + 2, UISkin.INK)
			ci.draw_circle(mid, 4.0 * lw, UISkin.GOLD)
		prev = p


static func _poly(pts: Array, c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(page(Vector2(p[0], p[1]), c, r))
	return out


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
