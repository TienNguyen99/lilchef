class_name ClockDial
extends Control
## Đồng hồ thế giới (Settings): mặt tròn 24 giờ vẽ ô pixel, trưa ở đỉnh, nửa đêm ở đáy, đông (6h) bên trái.
## Kéo mặt trời / trăng quanh vòng để chỉnh giờ (DayNight.set_time). Lòng đồng hồ là bầu trời đổi màu theo giờ,
## sao nhấp nháy ban đêm, tia nắng xoay. Bên phải: nhiệt kế (lạnh xanh / mát xanh lá / nóng đỏ).
## Dưới: 4 nút mùa tròn có hình (hoa, nắng, lá, tuyết); bấm để đổi mùa.

signal season_picked(season: String)

var P := 4
var R := 24                       # bán kính vòng (ô)
var compact := false              # HUD: nhỏ, một nút mùa (bấm = mùa kế), nhiệt kế ngắn
const OUT := Color("181425")
const RIM := Color("5a6988")
const RIM_HI := Color("8b9bb4")
const GOLD := Color("feae34")
const SUN := Color("fee761")
const MOON := Color("ead4aa")
const TICK := Color("ead4aa")
const SEASON_COL := {"spring": Color("b55088"), "summer": Color("feae34"), "autumn": Color("f77622"), "winter": Color("8b9bb4")}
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


func _init(small := false) -> void:
	compact = small
	if compact:
		P = 3
		R = 17
	custom_minimum_size = Vector2((R * 2 + 3) * P + 12 * P, (R * 2 + 3) * P + (4 * P if compact else 14 * P))
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _center() -> Vector2:
	return Vector2((R + 1.5) * P, (R + 1.5) * P)


func _cell(c: Vector2, col: Color) -> void:
	var o := _center() + Vector2(floorf(c.x), floorf(c.y)) * P
	draw_rect(Rect2(o, Vector2(P, P)), col)


static func _dir(hour: float) -> Vector2:
	var th := (hour - 12.0) / 24.0 * TAU
	return Vector2(sin(th), -cos(th))


func _season_rect(i: int) -> Rect2:
	if compact:
		var bw2 := 11 * P
		return Rect2(_center() + Vector2((R + 5) * P, -(R - 5) * P) - Vector2(bw2, bw2) * 0.5, Vector2(bw2, bw2)) if i == 0 else Rect2()   # góc trên phải, không đè kim
	var bw := 11 * P
	var x0 := _center().x - 2 * bw - 1.5 * P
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
			if (e.position - _center()).length() <= (R + 2) * P:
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
	var v := p - _center()
	var th := atan2(v.x, -v.y)                       # 0 = đỉnh (trưa), chiều kim đồng hồ
	var h := fposmod(12.0 + th / TAU * 24.0, 24.0)
	h = roundf(h * 4.0) / 4.0                        # bước 15 phút
	DayNight.set_time(h / 24.0)


func _draw() -> void:
	var time := DayNight.clock if DayNight.clock >= 0.0 else 0.38
	var hour := time * 24.0
	var sky := DayDial.sky_color(time)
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
				col = GOLD if (x + y) % 3 else GOLD.darkened(0.35)
			elif dd > R - 1.5:
				col = OUT
			elif dd > R - 4.5:
				col = RIM if y < 0 else RIM.darkened(0.3)
			elif dd > R - 5.5:
				col = OUT
			elif y > 2:
				col = Color("193c3e").lerp(Color("181425"), clampf(float(y) / R, 0.0, 1.0))
			elif y > 0:
				col = Color("265c42")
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
	var rr := 4.4 if _drag else 3.6
	for y in range(-5, 6):
		for x in range(-5, 6):
			var dd := Vector2(x, y).length()
			if dd <= rr:
				var col := OUT if dd > rr - 1.0 else (SUN if day else MOON)
				if day and dd > rr - 2.0 and dd <= rr - 1.0:
					col = GOLD
				if not day and dd <= rr - 1.0 and Vector2(x - 1.4, y + 1.0).length() < 2.3:
					col = RIM.darkened(0.3)
				_cell(c + Vector2(x, y), col)
	if day:
		for i in 6:
			var a := _t * 1.4 + i * TAU / 6.0
			_cell(c + Vector2(cos(a), sin(a)) * (rr + 1.6), SUN)
	# nhiệt kế bên phải: bầu + ống, mức theo nhiệt độ, màu theo khí hậu
	var temp := GameState.temperature()
	var clim := GameState.climate()
	var tcol: Color = {"cold": Color("2ce8f5"), "mild": Color("63c74d"), "hot": Color("e43b44")}[clim]
	var tx := R + 5
	var top := -3 if compact else -14
	var lvl := clampi(roundi(remap(temp, -10.0, 40.0, 0.0, 12.0 - top)), 1, 12 - top)
	for y in range(top, 13):
		for x in range(-1, 2):
			var inside := x == 0 and y > top and y < 12
			var col := OUT
			if inside:
				col = tcol if (12 - y) <= lvl else Color("262b44")
			_cell(Vector2(tx + x, y), col)
	for y in range(11, 17):
		for x in range(-3, 4):
			var dd := Vector2(x, y - 13.5).length()
			if dd <= 3.2:
				_cell(Vector2(tx + x, y), OUT if dd > 2.2 else tcol)
	for k in range(top + 2, 12, 4):   # vạch chia nhiệt kế
		_cell(Vector2(tx + 2, k), RIM_HI)
	# giờ dưới đồng hồ (một dòng, có viền)
	var mins := int(hour * 60.0)
	var txt := "%02d:%02d" % [mins / 60, mins % 60]
	var f := get_theme_default_font()
	var fs := 14 if compact else 18
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := _center() + Vector2(-w * 0.5, (R - 8) * P)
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
					var col := Color("262b44") if dd <= cells - 1.0 else OUT
					if dd > cells - 1.0 and sel:
						col = GOLD.lerp(SUN, 0.5 + 0.5 * sin(_t * 4.0))
					elif dd > cells - 1.0 and i == _hover_season:
						col = RIM_HI
					draw_rect(Rect2(cc + Vector2(x - 0.5, y - 0.5) * P, Vector2(P, P)), col)
		var g: Array = GLYPH[se]
		var sc: Color = SEASON_COL[se]
		for gy in 7:
			var row: String = g[gy]
			for gx in 7:
				var ch := row[gx]
				if ch == ".":
					continue
				var col := sc if ch == "1" else (Color.WHITE if ch == "2" else SUN)
				if not sel and not compact:
					col = col.darkened(0.35)
				draw_rect(Rect2(cc + Vector2(gx - 3.5, gy - 3.5) * P, Vector2(P, P)), col)
