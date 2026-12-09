class_name DayDial
extends Control
## Đồng hồ ngày đêm trên HUD: vòm trời nửa tròn, mặt trời / trăng chạy theo cung theo giờ (DayNight.clock),
## màu trời đổi theo giờ (bình minh cam, trưa xanh, hoàng hôn đỏ, đêm chàm + sao lấp lánh), tia nắng xoay.
## Vẽ bằng ô pixel (P px) cho khớp phong cách pixel; viền #181425.

const P := 3                 # cỡ một "pixel" giao diện
const R := 17                # bán kính vòm (ô)
const OUT := Color("181425")
const RIM := Color("5a6988")
const GROUND := Color("265c42")
const GROUND_HI := Color("3e8948")
const SUN := Color("fee761")
const SUN_EDGE := Color("feae34")
const MOON := Color("ead4aa")
const STARS := [Vector2i(-11, -6), Vector2i(-5, -12), Vector2i(3, -9), Vector2i(9, -13), Vector2i(12, -5), Vector2i(-1, -4), Vector2i(-13, -11)]

var _t := 0.0   # thời gian thực cho nhấp nháy / xoay tia


func _init() -> void:
	custom_minimum_size = Vector2((R * 2 + 3) * P, (R + 9) * P)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = ""


## bấm vào vòm trời: mở đồng hồ thế giới (Settings) để chỉnh giờ / mùa
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		Settings.open()
		accept_event()


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _cell(c: Vector2i, col: Color) -> void:
	var o := Vector2((R + 1) * P, (R + 1) * P)   # tâm vòm (đáy giữa)
	draw_rect(Rect2(o + Vector2(c) * P, Vector2(P, P)), col)


static func sky_color(time: float) -> Color:
	var keys := [[0.0, Color("181425")], [0.2, Color("262b44")], [0.235, Color("e43b44")], [0.26, Color("f77622")],
			[0.3, Color("feae34")], [0.36, Color("0099db")],
			[0.67, Color("0099db")], [0.74, Color("e43b44")], [0.8, Color("262b44")], [1.0, Color("181425")]]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if time <= b[0]:
			var k: float = (time - float(a[0])) / (float(b[0]) - float(a[0]))
			return (a[1] as Color).lerp(b[1], k)
	return keys[0][1]


func _draw() -> void:
	var time := DayNight.clock if DayNight.clock >= 0.0 else 0.38
	var sky := sky_color(time)
	var night := DayNight.current_night
	# vòm trời: 2 dải màu (trên đậm hơn), viền ngoài tối + viền trong xám xanh
	for y in range(-R, 1):
		for x in range(-R, R + 1):
			var dd := sqrt(float(x * x + y * y))
			if dd <= R + 0.5:
				var col := sky
				if dd > R - 0.6:
					col = OUT
				elif dd > R - 1.6:
					col = RIM
				elif y < -R * 0.55:
					col = sky.darkened(0.18)
				_cell(Vector2i(x, y), col)
	# sao ban đêm, nhấp nháy lệch pha
	if night > 0.3:
		for i in STARS.size():
			var tw := 0.5 + 0.5 * sin(_t * 3.0 + i * 1.7)
			if tw > 0.35:
				_cell(STARS[i], Color(1, 1, 1, night * tw))
	# mặt trời (ngày) / trăng (đêm) chạy theo cung từ đông (trái) sang tây (phải)
	var day := time > DayNight.SUNRISE and time < DayNight.SUNSET
	var k: float
	if day:
		k = (time - DayNight.SUNRISE) / (DayNight.SUNSET - DayNight.SUNRISE)
	else:
		k = fposmod(time - DayNight.SUNSET, 1.0) / (1.0 - (DayNight.SUNSET - DayNight.SUNRISE))
	var ang := PI * (1.0 - k)
	var c := Vector2i(roundi(cos(ang) * (R - 5)), -roundi(sin(ang) * (R - 5)))
	for y in range(-3, 4):
		for x in range(-3, 4):
			var dd := sqrt(float(x * x + y * y))
			if dd <= 3.4:
				var col := OUT if dd > 2.5 else (SUN_EDGE if dd > 1.6 and day else (SUN if day else MOON))
				if not day and dd <= 2.5 and Vector2(x - 1.2, y + 0.8).length() < 1.9:
					col = sky   # khuyết trăng
				_cell(c + Vector2i(x, y), col)
	if day:   # 4 tia nắng xoay chậm
		var r0 := _t * 1.2
		for i in 4:
			var a := r0 + i * PI * 0.5
			_cell(c + Vector2i(roundi(cos(a) * 5.0), roundi(sin(a) * 5.0)), SUN)
	# mặt đất: dải cỏ có viền
	for x in range(-R - 1, R + 2):
		_cell(Vector2i(x, 1), OUT)
		_cell(Vector2i(x, 2), GROUND_HI if (x + 2) % 5 else GROUND)
		_cell(Vector2i(x, 3), GROUND)
		_cell(Vector2i(x, 4), OUT)
	# giờ HH:MM dưới vòm
	var mins := int(time * 24.0 * 60.0)
	var txt := "%02d:%02d" % [mins / 60, mins % 60]
	var f := get_theme_default_font()
	var fs := 20
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2((size.x - w) * 0.5, (R + 9) * P - 2)
	for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		draw_string(f, pos + o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUT)
	draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, MOON)
