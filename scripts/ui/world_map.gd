class_name WorldMap
extends CanvasLayer
## Bản đồ thế giới (mở ở Cổng Thám Hiểm): chọn vùng để đi săn.
## - Vùng đã mở: đường nối chảy sáng; vùng khoá: sương mù trôi + dấu "?".
## - Cột mốc đã sáng (hạ boss vùng đó): cột sáng nhấp nháy, dịch chuyển thẳng tới.
## - Vùng mới mở cạnh một cột mốc: đi bộ tới (Trek).
## - Bảng dưới: gợi ý các anomaly còn ẩn trong vùng đang chọn (truy tìm sự kiện ẩn).

signal travel(region: int)

const MAP := Vector2(1300, 728)   # tỉ lệ đúng tấm bản đồ 400x224
const ART := preload("res://assets/ui/world/world_map.png")
const BG := Color(0.05, 0.07, 0.11)
const LINE := Color(0.62, 0.7, 0.8)
const ACC := Color(1, 0.82, 0.4)
## huy hiệu vùng (PixelLab)
const EMBLEMS := [preload("res://assets/icons/px/world/region_0.png"), preload("res://assets/icons/px/world/region_1.png"),
	preload("res://assets/icons/px/world/region_2.png"), preload("res://assets/icons/px/world/region_3.png"),
	preload("res://assets/icons/px/world/region_4.png"), preload("res://assets/icons/px/world/region_5.png"),
	preload("res://assets/icons/px/world/region_6.png")]

var _t := 0.0
var _sel := 0
var _hover := -1
var _canvas: Control
var _info: RichTextLabel
var _go: Button
var _warp := -1.0        # >= 0: đang dịch chuyển (giây)
var _open_t := 0.0
var _fog: ColorRect
var _over: Control   # đường đi + vùng vẽ đè lên sương


func _ready() -> void:
	layer = 55
	visible = false
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_bg)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	# sương mù: shader phủ kín bản đồ, vén quanh vùng đã mở
	_fog = ColorRect.new()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://assets/shaders/map_fog.gdshader")
	_fog.material = fm
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fog)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_map)
	_over.gui_input.connect(_on_input)
	add_child(_over)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_theme_font_size_override(&"normal_font_size", UISkin.fs(19))
	_info.add_theme_font_size_override(&"bold_font_size", UISkin.fs(26))
	add_child(_info)
	_go = Button.new()
	_go.custom_minimum_size = Vector2(220, 52)
	_go.add_theme_font_size_override(&"font_size", UISkin.fs(22))
	_go.pressed.connect(func(): _start_warp())
	add_child(_go)
	var close := Button.new()
	close.text = "Close [Esc]"
	close.custom_minimum_size = Vector2(160, 44)
	close.pressed.connect(close_map)
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-200, 40)
	add_child(close)
	close.set_meta(&"keep", true)


func open() -> void:
	if "--world-unlock" in OS.get_cmdline_user_args():
		WorldData.w().unlocked = [0, 1, 2]
		WorldData.w().waypoints = [0, 2]
	_sel = WorldData.cur()
	_warp = -1.0
	_open_t = 0.0
	visible = true
	_refresh()


func close_map() -> void:
	visible = false


func _origin() -> Vector2:
	return (_canvas.size - MAP) * 0.5 + Vector2(0, -50)


func _npos(i: int) -> Vector2:
	return _origin() + WorldData.REGIONS[i].pos * MAP


## Vùng đi được: có cột mốc, hoặc đã mở và nối với một cột mốc
func _frontier(i: int) -> bool:
	for j in WorldData.REGIONS[i].links:
		if WorldData.is_unlocked(j):
			return true
	return false


func _reachable(i: int) -> bool:
	if not WorldData.is_unlocked(i):
		return false
	if WorldData.has_waypoint(i):
		return true
	for j in WorldData.REGIONS[i].links:
		if WorldData.has_waypoint(j):
			return true
	return false


func _refresh() -> void:
	var r: Dictionary = WorldData.REGIONS[_sel]
	var txt := ""
	if WorldData.is_unlocked(_sel):
		var all := 0
		var got := 0
		for a in WorldData.ANOMALIES:
			if int(a.region) == _sel:
				all += 1
				got += 1 if WorldData.found(a.id) else 0
		txt = "[b][color=#%s]%s[/color][/b]   Danger x%.1f   ·   Secrets %d/%d   ·   %s\n" % [
			Color(r.horizon).to_html(false), r.name, float(r.hp), got, all,
			"[color=#ffd166]Waypoint lit[/color]" if WorldData.has_waypoint(_sel) else "[color=#8fa0b8]Waypoint dark: beat the boss here[/color]"]
		for a in WorldData.hidden_in(_sel):
			txt += "[color=#b9a6ff]?[/color]  [i]%s[/i]\n" % a.clue
	else:
		txt = "[b][color=#8fa0b8]Unknown land[/color][/b]\n[color=#8fa0b8]Find hidden anomalies in nearby regions to open the way.[/color]"
	_info.text = txt
	_info.size = Vector2(MAP.x - 280, 0)
	_info.position = _origin() + Vector2(0, MAP.y + 14)
	_go.position = _origin() + Vector2(MAP.x - 220, MAP.y + 20)
	var ok := _reachable(_sel)
	_go.disabled = not ok
	_go.text = ("Teleport" if WorldData.has_waypoint(_sel) else "Trek here") if ok else "Locked"


func _on_input(e: InputEvent) -> void:
	if _warp >= 0.0:
		return
	if e is InputEventMouseMotion:
		_hover = _pick(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _pick(e.position)
		if i < 0:
			return
		if i == _sel and _reachable(i):
			_start_warp()
		else:
			_sel = i
			Sfx.play(&"page_flip")
			_refresh()


func _unhandled_input(e: InputEvent) -> void:
	if not visible or _warp >= 0.0:
		return
	if e.is_action_pressed(&"ui_cancel"):
		close_map()
	elif e.is_action_pressed(&"interact") or e.is_action_pressed(&"ui_accept"):
		if _reachable(_sel):
			_start_warp()
	elif e.is_action_pressed(&"move_right") or e.is_action_pressed(&"move_left"):
		var step := 1 if e.is_action_pressed(&"move_right") else -1
		_sel = posmod(_sel + step, WorldData.REGIONS.size())
		_refresh()
	else:
		return
	get_viewport().set_input_as_handled()


func _pick(p: Vector2) -> int:
	for i in WorldData.REGIONS.size():
		if p.distance_to(_npos(i)) < 44.0:
			return i
	return -1


func _start_warp() -> void:
	if not _reachable(_sel) or _warp >= 0.0:
		return
	_warp = 0.0
	Sfx.play(&"dash")


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_open_t += delta
	if _warp >= 0.0:
		_warp += delta
		if _warp > 0.9:
			_warp = -1.0
			travel.emit(_sel)
	_canvas.queue_redraw()
	_over.queue_redraw()
	_update_fog()


# ---------------------------------------------------------------- vẽ
func _update_fog() -> void:
	_fog.position = _origin()
	_fog.size = MAP
	var holes: Array[Vector3] = []
	for i in WorldData.REGIONS.size():
		if WorldData.is_unlocked(i) and holes.size() < 8:
			var p: Vector2 = WorldData.REGIONS[i].pos
			holes.append(Vector3(p.x, p.y, 0.15))
	var m := _fog.material as ShaderMaterial
	m.set_shader_parameter(&"holes", holes)
	m.set_shader_parameter(&"hole_count", holes.size())
	m.set_shader_parameter(&"aspect", MAP.x / MAP.y)
	# mở bản đồ: sương tách ra từ từ
	m.set_shader_parameter(&"open_k", ease(minf(_open_t / 1.2, 1.0), 0.4))


func _draw_bg() -> void:
	var sz := _canvas.size
	var o := _origin()
	var appear := minf(_open_t * 3.0, 1.0)
	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.03, 0.06, 0.85 * appear))
	# khung bản đồ: viền tối + viền bạc, tấm bản đồ PixelLab
	_canvas.draw_rect(Rect2(o - Vector2(14, 14), MAP + Vector2(28, 28)), Color(0.04, 0.05, 0.08, appear))
	_canvas.draw_texture_rect(ART, Rect2(o, MAP), false, Color(1, 1, 1, appear))
	_canvas.draw_rect(Rect2(o - Vector2(14, 14), MAP + Vector2(28, 28)), Color(LINE, 0.85 * appear), false, 3.0)
	for c in [o - Vector2(14, 14), o + Vector2(MAP.x + 14, -14), o + Vector2(-14, MAP.y + 14), o + MAP + Vector2(14, 14)]:
		_canvas.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color(ACC, appear))


func _draw_map() -> void:
	var sz := _over.size
	var o := _origin()
	var appear := minf(_open_t * 3.0, 1.0)
	var font := _over.get_theme_font(&"font", &"Label")
	_over.draw_string(font, o + Vector2(0, -34), "World Map", HORIZONTAL_ALIGNMENT_LEFT, -1, UISkin.fs(40), Color(ACC, appear))
	# đường nối
	var n := WorldData.REGIONS.size()
	for i in n:
		for j in WorldData.REGIONS[i].links:
			if j <= i:
				continue
			var ua := WorldData.is_unlocked(i)
			var ub := WorldData.is_unlocked(j)
			if not ua and not ub:
				continue
			var a := _npos(i)
			var b := _npos(j)
			if ua and ub:
				_over.draw_line(a, b, Color(0.1, 0.12, 0.18, appear), 8.0)
				_over.draw_line(a, b, Color(ACC, 0.55 * appear), 3.0)
				# chấm sáng chạy dọc đường
				var L := a.distance_to(b)
				var d := fmod(_t * 60.0, 28.0)
				while d < L:
					var q := a.lerp(b, d / L)
					_over.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color(1, 0.95, 0.75, appear))
					d += 28.0
			else:
				var L2 := a.distance_to(b)
				var k := 0.0
				while k < L2:
					_over.draw_line(a.lerp(b, k / L2), a.lerp(b, minf(k + 8.0, L2) / L2), Color(LINE, 0.3 * appear), 2.0)
					k += 18.0
	# vùng
	for i in n:
		_draw_region(i, appear, font)
	# dịch chuyển: vòng sáng nở + loé trắng
	if _warp >= 0.0:
		var c := _npos(_sel)
		var k2 := _warp / 0.9
		for r in 3:
			_over.draw_arc(c, 30.0 + k2 * 900.0 * (1.0 - r * 0.2), 0, TAU, 64, Color(1, 0.95, 0.8, (1.0 - k2) * 0.8), 6.0)
		_over.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, maxf(0.0, k2 - 0.5) * 2.0))


func _draw_region(i: int, appear: float, font: Font) -> void:
	var r: Dictionary = WorldData.REGIONS[i]
	var c := _npos(i)
	var col: Color = r.horizon
	var unlocked := WorldData.is_unlocked(i)
	# vùng nảy ra lần lượt khi mở bản đồ
	var pop := clampf(_open_t * 4.0 - i * 0.25, 0.0, 1.0)
	if pop <= 0.0:
		return
	var R := 30.0 * (0.6 + 0.4 * pop)
	if not unlocked:
		# vùng khoá nằm dưới sương: chỉ vùng sát biên giới hiện dấu "?" nhấp nháy
		if not _frontier(i):
			return
		var qa := (0.45 + 0.35 * sin(_t * 2.5 + i)) * appear
		_over.draw_string(font, c + Vector2(-10, 12), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, UISkin.fs(40), Color(0.85, 0.9, 1.0, qa))
	else:
		var lit := WorldData.has_waypoint(i)
		if lit:
			# cột mốc sáng: tháp đá PixelLab cạnh huy hiệu, quầng sáng nhấp nháy ở đỉnh
			var wp: Texture2D = preload("res://assets/icons/px/world/waypoint.png")
			var wpos := c + Vector2(R + 4.0, -R - 40.0)
			_over.draw_circle(wpos + Vector2(16, 8), 10.0 + 3.0 * sin(_t * 4.0 + i), Color(ACC, 0.25 * appear))
			_over.draw_texture_rect(wp, Rect2(wpos, Vector2(32, 64)), false, Color(1, 1, 1, appear))
		# huy hiệu vùng (PixelLab), trôi nhẹ
		var em: Texture2D = EMBLEMS[i]
		var es := Vector2(R, R) * 2.3 * pop
		_over.draw_texture_rect(em, Rect2(c - es * 0.5 + Vector2(0, sin(_t * 2.0 + i) * 2.0), es), false, Color(1, 1, 1, appear))
		_over.draw_arc(c, R + 4.0, 0, TAU, 40, Color(col, appear), 2.0)
		# kim cương cột mốc
		var dp := c + Vector2(R * 0.75, -R * 0.75)
		var rot := _t * 2.0 if lit else 0.0
		var dia := PackedVector2Array()
		for q in 4:
			dia.append(dp + Vector2.from_angle(rot + q * PI / 2) * 8.0)
		_over.draw_colored_polygon(dia, Color(ACC, appear) if lit else Color(0.3, 0.35, 0.45, appear))
		# anomaly còn ẩn: chấm tím lập loè quanh vùng
		var hid := WorldData.hidden_in(i).size()
		for q in hid:
			var a := _t * 0.8 + q * TAU / maxf(hid, 1)
			_over.draw_circle(c + Vector2.from_angle(a) * (R + 14.0), 3.0, Color(0.72, 0.6, 1.0, (0.4 + 0.4 * sin(_t * 5.0 + q)) * appear))
	# tên vùng
	var name_col := Color(0.92, 0.95, 1.0, appear) if unlocked else Color(0.55, 0.6, 0.7, appear)
	var nm := String(r.name) if unlocked else "???"
	var fs := UISkin.fs(19)
	var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_over.draw_string_outline(font, c + Vector2(-w * 0.5, R + 34), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.02, 0.03, 0.06, appear))
	_over.draw_string(font, c + Vector2(-w * 0.5, R + 34), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, name_col)
	# đang chọn / rê chuột
	if i == _sel:
		var nseg := 14
		for q in nseg:
			var a0 := _t * 1.4 + q * TAU / nseg
			_over.draw_arc(c, R + 12.0 + 2.0 * sin(_t * 4.0), a0, a0 + TAU / nseg * 0.55, 4, Color(ACC, appear), 3.0)
	elif i == _hover:
		_over.draw_arc(c, R + 10.0, 0, TAU, 40, Color(1, 1, 1, 0.5 * appear), 2.0)
