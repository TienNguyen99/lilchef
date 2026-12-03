class_name StatusBars
extends Control
## Góc trên trái (HUD v3, docs/ui_mockup): máu, giáp, cấp + Cảm Hứng, lượt dash. Vẽ bằng _draw, không khung.

const W := 380.0
const HP_W := 300.0
const HP_H := 18.0
const PAD := 14.0
const PAD_Y := 12.0

const HP_COL := Color(0.894, 0.231, 0.267)   # #e43b44
const HP_HI := Color(0.965, 0.459, 0.478)
const HP_LO := Color(0.635, 0.149, 0.2)
const ARMOR_COL := Color(0.753, 0.796, 0.863)   # bạc xanh: nổi trên giấy
const EDGE_COL := Color(0.08, 0.04, 0.03)

var _hp := 0
var _hp_max := 1
var _armor := 0
var _armor_max := 0
var _insp := 0.0
var _insp_need := 1.0
var _level := 1
var _dash := 0.0
var _dash_max := 3
var _shown_hp := -1.0   # thanh máu tụt mượt (phần vừa mất nháy trắng)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(&"status_bars")
	_resize()


## Ẩn hàng giáp khi chưa có giáp: bảng co lại
func _rows() -> int:
	return 3 if _armor_max > 0 else 2


func _height() -> float:
	return PAD_Y + HP_H + 8 + (28.0 if _armor_max > 0 else 0.0) + 30 + 12


func _resize() -> void:
	custom_minimum_size = Vector2(W, _height())
	size = custom_minimum_size


func set_inspiration(value: float, need: float, level: int) -> void:
	_insp = value
	_insp_need = maxf(need, 1.0)
	_level = level
	queue_redraw()


func _process(delta: float) -> void:
	_hp = GameState.hp
	_hp_max = maxi(GameState.max_hp, 1)
	var hg := get_tree().get_first_node_in_group(&"horde_game")
	var lp: Node = hg.call(&"local_player") if hg else null
	if lp and lp.get(&"dash_charges") != null:
		_dash = lp.get(&"dash_charges")
		_dash_max = lp.get(&"dash_max")
		_armor = lp.get(&"armor")
		_armor_max = lp.get(&"armor_max")
	var want := _height()
	if not is_equal_approx(custom_minimum_size.y, want):
		_resize()
	if _shown_hp < 0.0 or _shown_hp < _hp:
		_shown_hp = _hp
	else:
		_shown_hp = move_toward(_shown_hp, _hp, delta * 3.0)
	queue_redraw()


## HUD v3: không khung. Thanh máu mảnh đỏ, viền vàng 1px + mực, hạt tiêu vàng hai đầu, số bên phải;
## giáp = thanh bạc mỏng ngay dưới; Lv + thanh Cảm Hứng kem mảnh; dash = hàng hạt (hạt tối = đang hồi).
func _draw() -> void:
	var font := get_theme_default_font()
	var fsz := UISkin.fs(20)
	var x := PAD
	var y := PAD_Y
	var bw := HP_W
	# máu
	var r := Rect2(x, y, bw, HP_H)
	draw_rect(r.grow(3.0), UISkin.INK)
	draw_rect(r.grow(1.0), UISkin.GOLD)
	draw_rect(r, Color(0.094, 0.078, 0.145, 0.92))
	var frac := float(_hp) / _hp_max
	var ghost := float(_shown_hp) / _hp_max
	if ghost > frac:
		draw_rect(Rect2(x, y, bw * clampf(ghost, 0.0, 1.0), HP_H), Color(1, 0.85, 0.8, 0.85))
	if frac > 0.0:
		var fw := bw * clampf(frac, 0.0, 1.0)
		draw_rect(Rect2(x, y, fw, HP_H), HP_COL)
		draw_rect(Rect2(x, y, fw, 2), HP_HI)
		draw_rect(Rect2(x, y + HP_H - 3, fw, 3), HP_LO)
	UISkin.draw_bead(self, Vector2(x - 4, y + HP_H * 0.5))
	UISkin.draw_bead(self, Vector2(x + bw + 4, y + HP_H * 0.5))
	_value(font, fsz, Vector2(x + bw + 18, y - 1), "%d/%d" % [_hp, _hp_max], UISkin.CREAM)
	y += HP_H + 8
	if _armor_max > 0:
		# khiên: hàng hình thoi bạc, tấm đã vỡ thì tối
		for i in _armor_max:
			var c := Vector2(x + 6 + i * 26, y + 10)
			var pts := PackedVector2Array([c + Vector2(0, -12), c + Vector2(10, 0), c + Vector2(0, 12), c + Vector2(-10, 0)])
			draw_colored_polygon(pts, UISkin.INK)
			var inner := PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 0), c + Vector2(0, 9), c + Vector2(-7, 0)])
			draw_colored_polygon(inner, ARMOR_COL if i < _armor else Color(0.25, 0.26, 0.32))
		y += 28
	# cấp + Cảm Hứng
	var lv := "Lv %d" % _level
	_value(font, fsz, Vector2(x - 6, y - 4), lv, UISkin.CREAM)
	var lx := x - 6 + font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 10
	var xr := Rect2(lx, y + 6, bw - (lx - x), 6)
	draw_rect(xr.grow(1.0), UISkin.INK)
	draw_rect(Rect2(xr.position, Vector2(xr.size.x * clampf(_insp / _insp_need, 0.0, 1.0), 6)), UISkin.CREAM)
	y += 30
	# lượt dash = hạt
	for i in _dash_max:
		var fill := clampf(_dash - i, 0.0, 1.0)
		var c := Vector2(x - 1 + i * 18, y)
		UISkin.draw_bead(self, c, fill < 1.0)
		if fill > 0.0 and fill < 1.0:
			draw_arc(c, 6.0, -PI * 0.5, -PI * 0.5 + TAU * fill, 12, UISkin.GOLD, 1.5)


func _value(font: Font, fsz: int, at: Vector2, text: String, col := Color(0.97, 0.9, 0.76)) -> void:
	var p := at + Vector2(0, HP_H * 0.5 + fsz * 0.36)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 4, EDGE_COL)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
