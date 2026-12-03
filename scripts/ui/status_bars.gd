class_name StatusBars
extends Control
## Góc trên trái (HUD v3, docs/ui_mockup): máu, giáp, cấp + Cảm Hứng, lượt dash. Vẽ bằng _draw, không khung.

const W := 380.0
const HP_W := 300.0
const HP_H := 16.0
const SLANT := 4.0
const DASH_COL := Color(0.173, 0.91, 0.961)   # #2ce8f5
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
	return PAD_Y + 30 + HP_H + 12 + 12 + 8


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
	# máu kiểu khối (đơn giản): số to ở trên, dưới là hàng khối nghiêng, mỗi khối = 1 HP;
	# khiên = khối vàng nối ở cuối. Khối vừa mất nhạt dần.
	var big := UISkin.fs(30)
	var hs := str(_hp)
	_value(font, big, Vector2(x, y - 2), hs, Color.WHITE)
	var hw := font.get_string_size(hs, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	_value(font, fsz, Vector2(x + hw + 4, y + 2), "/%d" % _hp_max, UISkin.MIST)
	y += 30
	var n := _hp_max + _armor_max
	var gap := 4.0
	var sw := (bw - gap * (n - 1)) / float(maxi(n, 1))
	for i in n:
		var sx := x + i * (sw + gap)
		var col: Color
		if i < _hp_max:
			if i < _hp:
				col = Color(0.96, 0.96, 0.96)
			elif i < ceili(_shown_hp):
				col = Color(0.894, 0.231, 0.267, 0.85)   # vừa mất: đỏ rồi tắt
			else:
				col = Color(0.42, 0.44, 0.5, 0.75)
		else:
			col = UISkin.GOLD if i - _hp_max < _armor else Color(0.42, 0.44, 0.5, 0.75)
		var poly := PackedVector2Array([Vector2(sx + SLANT, y), Vector2(sx + sw + SLANT, y),
				Vector2(sx + sw, y + HP_H), Vector2(sx, y + HP_H)])
		draw_colored_polygon(poly, col)
	y += HP_H + 12
	# hàng 3: lượt dash (khối xanh nghiêng, cùng kiểu khối máu; khối đang hồi đầy dần) rồi Lv + thanh Cảm Hứng
	var dw := 30.0
	var dh := 12.0
	for i in _dash_max:
		var fill := clampf(_dash - i, 0.0, 1.0)
		var dx := x + i * (dw + 4.0)
		var bg := PackedVector2Array([Vector2(dx + SLANT, y), Vector2(dx + dw + SLANT, y),
				Vector2(dx + dw, y + dh), Vector2(dx, y + dh)])
		draw_colored_polygon(bg, Color(0.42, 0.44, 0.5, 0.75))
		if fill > 0.0:
			var fw := dw * fill
			draw_colored_polygon(PackedVector2Array([Vector2(dx + SLANT, y), Vector2(dx + fw + SLANT, y),
					Vector2(dx + fw, y + dh), Vector2(dx, y + dh)]), DASH_COL if fill >= 1.0 else DASH_COL.darkened(0.45))
	var lx := x + _dash_max * (dw + 4.0) + 14.0
	var lv := "Lv %d" % _level
	_value(font, fsz, Vector2(lx, y - 4), lv, UISkin.CREAM)
	lx += font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 10
	var xr := Rect2(lx, y + 3, maxf(bw + SLANT - (lx - x), 20.0), 6)
	draw_rect(xr.grow(1.0), UISkin.INK)
	draw_rect(Rect2(xr.position, Vector2(xr.size.x * clampf(_insp / _insp_need, 0.0, 1.0), 6)), UISkin.CREAM)


func _value(font: Font, fsz: int, at: Vector2, text: String, col := Color(0.97, 0.9, 0.76)) -> void:
	var p := at + Vector2(0, HP_H * 0.5 + fsz * 0.36)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 4, EDGE_COL)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
