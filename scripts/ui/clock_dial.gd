class_name ClockDial
extends Control
## Đồng hồ thế giới (Settings): mặt tròn 24 giờ vẽ ô pixel, trưa ở đỉnh, nửa đêm ở đáy, đông (6h) bên trái.
## Kéo mặt trời / trăng quanh vòng để chỉnh giờ (DayNight.set_time). Lòng đồng hồ là bầu trời đổi màu theo giờ,
## sao nhấp nháy ban đêm, tia nắng xoay. Bên phải: nhiệt kế (lạnh xanh / mát xanh lá / nóng đỏ).
## Dưới: 4 nút mùa tròn có hình (hoa, nắng, lá, tuyết); bấm để đổi mùa.

signal season_picked(season: String)

var P := 4
var R := 24                       # bán kính vòng (ô)
const SIDE := 8                   # lề hai bên bằng nhau (nhiệt kế trái, nút mùa phải) để đồng hồ nằm giữa
var compact := false              # HUD: nhỏ, một nút mùa (bấm = mùa kế), nhiệt kế ngắn
const OUT := Color("181425")
const RIM := Color("5a6988")
const RIM_HI := Color("8b9bb4")
const STEEL_DARK := Color("3a4466")
const GOLD := Color("c0cbdc")   # bạc (HUD không màu mè)
const SUN := Color("e8ecf2")
const MOON := Color("e8ecf2")
const TICK := Color("e8ecf2")
const SEASON_COL := {"spring": Color("c0cbdc"), "summer": Color("c0cbdc"), "autumn": Color("c0cbdc"), "winter": Color("c0cbdc")}
const ICON_DIR := "res://assets/ui/svg/clock/"
# hình mùa 7x7: 1 = màu mùa, 2 = trắng/nhấn, 3 = vàng tâm
const GLYPH := {
	"spring": ["..1.1..", ".11211.", "1123211", ".12321.", "1123211", ".11211.", "..1.1.."],
	"summer": ["1..1..1", ".1.1.1.", "..333..", "1133311", "..333..", ".1.1.1.", "1..1..1"],
	"autumn": ["....11.", "...111.", "..1121.", ".11211.", ".1211..", ".21....", "2......"],
	"winter": ["2..2..2", ".2.2.2.", "..222..", "2222222", "..222..", ".2.2.2.", "2..2..2"],
}

var _t := 0.0
var _drag := false
var _hover_season := -1


static var _icons := {}


## icon svg -> ImageTexture (đọc ảnh đã import, nét pixel)
static func _icon(n: String) -> Texture2D:
	if not _icons.has(n):
		var t: Texture2D = load(ICON_DIR + n + ".svg")
		_icons[n] = ImageTexture.create_from_image(t.get_image())
	return _icons[n]


func _init(small := false) -> void:
	compact = small
	if compact:
		P = 3
		R = 17
	custom_minimum_size = Vector2((R * 2 + 3 + 2 * SIDE) * P, (R * 2 + 3) * P + (4 * P if compact else 14 * P))
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _center() -> Vector2:
	return Vector2((R + 1.5 + SIDE) * P, (R + 1.5) * P)


## tâm nhìn thấy của mặt đồng hồ (ô (0,0) trải từ _center() tới _center() + P)
func _vc() -> Vector2:
	return _center() + Vector2(P, P) * 0.5


func _cell(c: Vector2, col: Color) -> void:
	var o := _center() + Vector2(floorf(c.x), floorf(c.y)) * P
	draw_rect(Rect2(o, Vector2(P, P)), col)


static func _dir(hour: float) -> Vector2:
	var th := (hour - 12.0) / 24.0 * TAU
	return Vector2(sin(th), -cos(th))


func _season_rect(i: int) -> Rect2:
	if compact:
		var bw2 := 11 * P
		return Rect2((_vc() + Vector2((R + 6) * P, 0) - Vector2(bw2, bw2) * 0.5).round(), Vector2(bw2, bw2)) if i == 0 else Rect2()   # bên phải, ngang tâm
	var bw := 11 * P
	var x0 := _vc().x - 2 * bw - 1.5 * P
	return Rect2(Vector2(x0 + i * (bw + P), (R * 2 + 4) * P), Vector2(bw, bw))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			for i in 4:
				if _season_rect(i).has_point(e.position):
					var se: String = GameState.SEASONS[i]
					if compact:   # một nút: bấm = sang mùa kế tiếp
						se = GameState.SEASONS[(GameState.SEASONS.find(GameState.season()) + 1) % 4]
					season_picked.emit(se)
					accept_event()
					return
			if (e.position - _vc()).length() <= (R + 2) * P:
				_drag = true
				_set_from(e.position)
				accept_event()
		else:
			_drag = false
	elif e is InputEventMouseMotion:
		_hover_season = -1
		for i in 4:
			if _season_rect(i).has_point(e.position):
				_hover_season = i
		if _drag:
			_set_from(e.position)
			accept_event()


func _set_from(p: Vector2) -> void:
	var v := p - _vc()
	var th := atan2(v.x, -v.y)                       # 0 = đỉnh (trưa), chiều kim đồng hồ
	var h := fposmod(12.0 + th / TAU * 24.0, 24.0)
	h = roundf(h * 4.0) / 4.0                        # bước 15 phút
	DayNight.set_time(h / 24.0)


func _draw() -> void:
	var time := DayNight.clock if DayNight.clock >= 0.0 else 0.38
	var hour := time * 24.0
	var sky := DayDial.sky_color(time)
	sky = Color("262b44").lerp(Color(sky.v, sky.v, sky.v * 1.08), 0.35)   # trời xám bạc, chỉ sáng/tối theo giờ
	var night := DayNight.current_night
	# lòng đồng hồ: bầu trời trên đường chân trời, đất tối dưới; viền vàng kim + vành xám xanh
	for y in range(-R - 1, R + 2):
		for x in range(-R - 1, R + 2):
			var dd := sqrt(float(x * x + y * y))
			if dd > R + 1.4:
				continue
			var col: Color
			if dd > R + 0.5:
				col = OUT
			elif dd > R - 0.5:
				col = GOLD if (x + y) % 4 else STEEL_DARK
			elif dd > R - 1.5:
				col = OUT
			elif dd > R - 4.5:
				col = RIM if y < 0 else RIM.darkened(0.3)
			elif dd > R - 5.5:
				col = OUT
			elif y > 2:
				col = Color("1d1a2e")
			elif y > 0:
				col = RIM
			else:
				col = sky if y < -R * 0.45 else sky.lightened(0.08)
			_cell(Vector2(x, y), col)
	# vạch giờ trên vành: 3 giờ một vạch, 0/6/12/18 to hơn
	for k in 8:
		var d := _dir(k * 3.0)
		var big := k % 2 == 0
		_cell(d * (R - 3.0), TICK if big else RIM_HI)
		if big:
			_cell(d * (R - 2.0), TICK)
	# sao trên bầu trời ban đêm
	if night > 0.25:
		var stars := [Vector2(-9, -12), Vector2(-3, -15), Vector2(5, -11), Vector2(10, -6), Vector2(-13, -5), Vector2(1, -6), Vector2(8, -15)]
		for i in stars.size():
			var tw := 0.5 + 0.5 * sin(_t * 3.0 + i * 1.9)
			if tw > 0.3:
				_cell(stars[i], Color(1, 1, 1, night * tw))
	# mây trôi ban ngày (2 đám, tốc độ khác nhau, quấn vòng trong bầu trời)
	if night < 0.6:
		var ca := 1.0 - night
		for ci in 2:
			var span := float(R * 2 - 10)
			var cx := fposmod(_t * (1.6 + ci * 0.9) + ci * 17.0, span) - span * 0.5
			var cy := -R * (0.55 if ci == 0 else 0.3)
			for cell in [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(1, -1), Vector2(3, 0), Vector2(2, -1), Vector2(-1, 0)]:
				var p: Vector2 = Vector2(cx, cy) + cell
				if p.length() < R - 6:
					_cell(p, Color(1, 1, 1, 0.75 * ca))
	# sao băng thỉnh thoảng ban đêm
	if night > 0.6:
		var ph := fposmod(_t, 7.0)
		if ph < 0.8:
			var head := Vector2(-R * 0.5 + ph * 22.0, -R * 0.7 + ph * 9.0)
			for k in 4:
				var p := head - Vector2(k * 1.0, k * 0.4)
				if p.length() < R - 6:
					_cell(p, Color(1, 1, 0.85, (1.0 - k * 0.25) * (1.0 - ph / 0.8)))
	# kim: vệt mờ từ tâm tới tay nắm
	var dirv := _dir(hour)
	for k in range(2, R - 6):
		_cell(dirv * k, Color(1, 1, 1, 0.12))
	# tay nắm trên vành: mặt trời (ngày) / trăng (đêm), to hơn khi đang kéo
	var day := time > DayNight.SUNRISE and time < DayNight.SUNSET
	var c := dirv * (R - 3.0)
	# biểu tượng svg trắng bạc (mặt trời quay chậm / trăng), có vòng bạc phía sau
	var hc := (_vc() + c * P).round()
	var hs := (34.0 if _drag else 30.0) * P / 3.0
	draw_circle(hc, hs * 0.62, OUT)
	draw_arc(hc, hs * 0.62, 0, TAU, 24, GOLD, 1.5)
	var ic: Texture2D = _icon("sun" if day else "moon")
	draw_set_transform(hc, _t * 0.4 if day else 0.0, Vector2.ONE)
	draw_texture_rect(ic, Rect2(-Vector2(hs, hs) * 0.5, Vector2(hs, hs)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# nhiệt kế bên phải: bầu + ống, mức theo nhiệt độ, màu theo khí hậu
	var temp := GameState.temperature()
	var clim := GameState.climate()
	var tcol: Color = {"cold": Color("8b9bb4"), "mild": Color("c0cbdc"), "hot": Color("e8ecf2")}[clim]
	var tx := -(R + 6)   # bên trái, đối xứng với nút mùa
	var top := -11 if compact else -14
	var oy := -roundi((top + 16) * 0.5)   # nhiệt kế (ống + bầu) căn giữa theo chiều dọc
	var lvl := clampi(roundi(remap(temp, -10.0, 40.0, 0.0, 12.0 - top)), 1, 12 - top)
	# viền trước (ống + bầu), lòng sau: ống và bầu liền một khối, không có nét viền cắt ngang chỗ nối
	for y in range(top, 13):
		for x in range(-1, 2):
			_cell(Vector2(tx + x, y + oy), OUT)
	for y in range(11, 17):
		for x in range(-3, 4):
			if Vector2(x, y - 13.5).length() <= 3.2:
				_cell(Vector2(tx + x, y + oy), OUT)
	for y in range(top + 1, 14):
		_cell(Vector2(tx, y + oy), tcol if (12 - y) <= lvl or y >= 12 else Color("262b44"))
	for y in range(11, 17):
		for x in range(-3, 4):
			if Vector2(x, y - 13.5).length() <= 2.2:
				_cell(Vector2(tx + x, y + oy), tcol)
	for k in range(top + 2, 12, 4):   # vạch chia nhiệt kế
		_cell(Vector2(tx + 2, k + oy), RIM_HI)
	# giờ dưới đồng hồ (một dòng, có viền)
	var mins := int(hour * 60.0)
	var txt := "%02d:%02d" % [mins / 60, mins % 60]
	var f := get_theme_default_font()
	var fs := 14 if compact else 18
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := (_vc() + Vector2(-w * 0.5, (R - 8) * P)).round()
	for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		draw_string(f, pos + o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUT)
	draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, MOON)
	# nút mùa: tròn viền tối, mùa đang chọn viền vàng kim nhấp nháy nhẹ, hình 7x7 ở giữa
	var cur := GameState.season()
	for i in (1 if compact else 4):
		var se: String = cur if compact else GameState.SEASONS[i]
		var r := _season_rect(i)
		var cc := r.get_center()
		var sel := se == cur and not compact
		var rad := r.size.x * 0.5
		var cells := int(rad / P)
		for y in range(-cells, cells + 1):
			for x in range(-cells, cells + 1):
				var dd := Vector2(x, y).length()
				if dd <= cells + 0.3:
					var col := Color("262b44") if dd <= cells - 1.0 else (GOLD if dd <= cells - 0.3 else OUT)
					if dd > cells - 1.0 and sel:
						col = GOLD.lerp(SUN, 0.5 + 0.5 * sin(_t * 4.0))
					elif dd > cells - 1.0 and i == _hover_season:
						col = RIM_HI
					draw_rect(Rect2(cc + Vector2(x - 0.5, y - 0.5) * P, Vector2(P, P)), col)
		var sic: Texture2D = _icon(se)
		var isz := r.size.x * 0.7
		draw_texture_rect(sic, Rect2(cc - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, Color.WHITE if sel or compact else Color(0.6, 0.6, 0.65))
