class_name PxUI
## Điều khiển giao diện pixel vẽ tay (không dùng ô Godot mặc định): khung góc khuyết, viền vàng / thép,
## mép dưới đậm như phím nổi. Dùng cho Settings và các bảng sau này.

const P := 3
const INK := Color("181425")
const DEEP := Color("262b44")
const STEEL := Color("5a6988")
const STEEL_HI := Color("8b9bb4")
const GOLD := Color("feae34")
const SUN := Color("fee761")
const CREAM := Color("ead4aa")
const GREEN := Color("63c74d")


## Khung pixel góc khuyết 1 ô: nền + viền + mép dưới (lip) đậm
static func frame(ci: CanvasItem, r: Rect2, fill: Color, border: Color, lip := Color(0, 0, 0, 0)) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(P, P), r.size - Vector2(2 * P, 2 * P)), fill)
	ci.draw_rect(Rect2(r.position + Vector2(P, 0), Vector2(r.size.x - 2 * P, P)), border)
	ci.draw_rect(Rect2(r.position + Vector2(P, r.size.y - P), Vector2(r.size.x - 2 * P, P)), border)
	ci.draw_rect(Rect2(r.position + Vector2(0, P), Vector2(P, r.size.y - 2 * P)), border)
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x - P, P), Vector2(P, r.size.y - 2 * P)), border)
	if lip.a > 0.0:
		ci.draw_rect(Rect2(r.position + Vector2(P, r.size.y - 2 * P), Vector2(r.size.x - 2 * P, P)), lip)


static func text_center(ci: CanvasItem, r: Rect2, t: String, fs: int, col: Color) -> void:
	var f: Font = ci.get_theme_default_font()
	var sz: Vector2 = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := r.get_center() + Vector2(-sz.x * 0.5, f.get_ascent(fs) * 0.5 - 2)
	ci.draw_string(f, pos + Vector2(0, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
	ci.draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Tiêu đề mục: chữ vàng + chỉ vàng kéo dài tới mép phải, hạt ở cuối
class Rule extends Control:
	var label := ""

	func _init(t: String) -> void:
		label = t
		custom_minimum_size = Vector2(0, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var f := get_theme_default_font()
		var fs := 16
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(0, 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PxUI.GOLD)
		UISkin.draw_rule(self, Vector2(w + 10, 11), size.x - w - 18, 2)


## Chọn giá trị bằng hai mũi tên ◀ giá trị ▶
class Stepper extends Control:
	signal changed(i: int)
	var values: Array = []
	var idx := 0
	var _hover := 0   # -1 trái, 1 phải

	func _init(vals: Array, i: int) -> void:
		values = vals
		idx = i
		custom_minimum_size = Vector2(210, 36)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			_hover = -1 if e.position.x < 36 else (1 if e.position.x > size.x - 36 else 0)
			queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var d := -1 if e.position.x < size.x * 0.5 else 1
			idx = wrapi(idx + d, 0, values.size())
			changed.emit(idx)
			queue_redraw()
			accept_event()

	func _notification(w: int) -> void:
		if w == NOTIFICATION_MOUSE_EXIT:
			_hover = 0
			queue_redraw()

	func _arrow(cx: float, dir: int, hot: bool) -> void:
		var col := PxUI.SUN if hot else PxUI.GOLD
		for k in 4:
			var h := 3 - k
			draw_rect(Rect2(Vector2(cx + dir * (k - 1.5) * PxUI.P - PxUI.P * 0.5, size.y * 0.5 - (h + 0.5) * PxUI.P), Vector2(PxUI.P, (2 * h + 1) * PxUI.P)), col)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		PxUI.frame(self, r, PxUI.INK, PxUI.STEEL, PxUI.DEEP)
		_arrow(18, -1, _hover == -1)
		_arrow(size.x - 18, 1, _hover == 1)
		PxUI.text_center(self, r, str(values[idx]), 16, PxUI.CREAM)


## Công tắc bật / tắt: rãnh pixel, núm kem trượt, bật = xanh lá
class Toggle extends Control:
	signal toggled(on: bool)
	var on := false
	var _k := 0.0

	func _init(v: bool) -> void:
		on = v
		_k = 1.0 if v else 0.0
		custom_minimum_size = Vector2(66, 33)

	func set_on(v: bool) -> void:
		on = v

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			on = not on
			toggled.emit(on)
			accept_event()

	func _process(d: float) -> void:
		var t := 1.0 if on else 0.0
		if absf(_k - t) > 0.001:
			_k = move_toward(_k, t, d * 8.0)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(0, 3), Vector2(size.x, size.y - 6))
		PxUI.frame(self, r, PxUI.GREEN.darkened(0.2) if on else PxUI.DEEP, PxUI.STEEL_HI if on else PxUI.STEEL)
		var kw := size.y - 6
		var kx := lerpf(0.0, size.x - kw, _k)
		PxUI.frame(self, Rect2(Vector2(kx, 3), Vector2(kw, kw)), PxUI.CREAM, PxUI.INK, PxUI.CREAM.darkened(0.25))


## Dãy hạt vàng: bấm hạt để chọn mức (UI scale...)
class Beads extends Control:
	signal picked(i: int)
	var count := 11
	var value := 4
	var _hover := -1

	func _init(n: int, v: int) -> void:
		count = n
		value = v
		custom_minimum_size = Vector2(n * 18 + 8, 30)

	func _at(x: float) -> int:
		return clampi(roundi((x - 10.0) / 18.0), 0, count - 1)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			_hover = _at(e.position.x)
			if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				value = _hover
				picked.emit(value)
			queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			value = _at(e.position.x)
			picked.emit(value)
			queue_redraw()
			accept_event()

	func _notification(w: int) -> void:
		if w == NOTIFICATION_MOUSE_EXIT:
			_hover = -1
			queue_redraw()

	func _draw() -> void:
		var y := size.y * 0.5
		draw_rect(Rect2(10, y - 1, (count - 1) * 18, 3), PxUI.INK)
		draw_rect(Rect2(10, y - 1, value * 18, 2), PxUI.GOLD)
		for i in count:
			var c := Vector2(10 + i * 18, y)
			UISkin.draw_bead(self, c, i > value)
			if i == _hover:
				draw_arc(c, 8.5, 0, TAU, 12, PxUI.SUN, 1.5)


## Nút chữ: khung góc khuyết viền vàng, mép dưới đậm, sáng lên khi rê chuột
class Button2 extends Control:
	signal pressed
	var label := ""
	var _hot := false
	var _down := false

	func _init(t: String, w := 150) -> void:
		label = t
		custom_minimum_size = Vector2(w, 38)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_down = e.pressed
			if not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
				pressed.emit()
			queue_redraw()
			accept_event()

	func _notification(w: int) -> void:
		if w == NOTIFICATION_MOUSE_ENTER:
			_hot = true
			queue_redraw()
		elif w == NOTIFICATION_MOUSE_EXIT:
			_hot = false
			_down = false
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(0, 3 if _down else 0), Vector2(size.x, size.y - 3))
		PxUI.frame(self, r, PxUI.DEEP if _hot else PxUI.INK, PxUI.SUN if _hot else PxUI.GOLD, PxUI.INK if _down else PxUI.GOLD.darkened(0.45))
		UISkin.draw_bead(self, Vector2(-2, r.get_center().y))
		UISkin.draw_bead(self, Vector2(size.x + 2, r.get_center().y))
		PxUI.text_center(self, r, label, 16, PxUI.CREAM)


## Phím nổi (đổi phím): viền thép, mép dưới dày; đang chờ phím thì viền vàng nhấp nháy
class KeyCap extends Control:
	signal pressed
	var label := ""
	var waiting := false
	var _hot := false
	var _t := 0.0

	func _init(t: String) -> void:
		label = t
		custom_minimum_size = Vector2(maxf(48.0, t.length() * 11.0 + 24.0), 36)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _process(d: float) -> void:
		if waiting:
			_t += d
			queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()

	func _notification(w: int) -> void:
		if w == NOTIFICATION_MOUSE_ENTER:
			_hot = true
			queue_redraw()
		elif w == NOTIFICATION_MOUSE_EXIT:
			_hot = false
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var border := PxUI.GOLD.lerp(PxUI.SUN, 0.5 + 0.5 * sin(_t * 8.0)) if waiting else (PxUI.STEEL_HI if _hot else PxUI.STEEL)
		PxUI.frame(self, r, PxUI.INK, border, PxUI.DEEP)
		draw_rect(Rect2(Vector2(PxUI.P, size.y - 3 * PxUI.P), Vector2(size.x - 2 * PxUI.P, PxUI.P)), PxUI.DEEP)
		PxUI.text_center(self, Rect2(Vector2.ZERO, size - Vector2(0, PxUI.P)), "?" if waiting else label, 16, PxUI.SUN if waiting else PxUI.CREAM)
