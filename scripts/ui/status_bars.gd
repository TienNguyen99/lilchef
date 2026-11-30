class_name StatusBars
extends Control
## Bảng trạng thái góc trên trái (thay hàng tim):
##   thanh xanh lá = máu, thanh trắng = giáp, thanh xanh dương = Cảm Hứng (cấp đầu bếp),
##   hàng ô nghiêng xanh = lượt dash (ô đang hồi dâng dần).
## Vẽ tay bằng _draw: thanh vát chéo đầu phải, viền tối, vệt sáng trên, số liệu bên phải.

const W := 360.0
const BAR_H := 14.0
const BAR_GAP := 5.0
const PIP_W := 26.0
const PIP_H := 11.0
const PAD := 40.0      # lề trái/phải: tránh hoa văn góc
const PAD_Y := 26.0    # lề trên/dưới: viền đồng + chỉ khâu
const SLANT := 8.0

const HP_COL := Color(0.45, 0.8, 0.36)
const ARMOR_COL := Color(0.6, 0.66, 0.74)   # bạc xanh: nổi trên giấy
const INSP_COL := Color(0.45, 0.68, 0.95)
const DASH_COL := Color(0.38, 0.85, 0.95)
const EMPTY_COL := Color(0.12, 0.08, 0.06)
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
var _frame: StyleBoxTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(&"status_bars")
	_frame = UISkin.frame("hud_panel")
	_resize()


## Ẩn hàng giáp khi chưa có giáp: bảng co lại
func _rows() -> int:
	return 3 if _armor_max > 0 else 2


func _resize() -> void:
	custom_minimum_size = Vector2(W, PAD_Y * 2 + (BAR_H + BAR_GAP) * _rows() + PIP_H + 1)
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
	var want := PAD_Y * 2 + (BAR_H + BAR_GAP) * _rows() + PIP_H + 1
	if not is_equal_approx(custom_minimum_size.y, want):
		_resize()
	if _shown_hp < 0.0 or _shown_hp < _hp:
		_shown_hp = _hp
	else:
		_shown_hp = move_toward(_shown_hp, _hp, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var fsz := UISkin.fs(13)
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	var bw := W - PAD * 2 - 66.0
	var y := PAD_Y
	_bar(Vector2(PAD, y), bw, float(_hp) / _hp_max, HP_COL, float(_shown_hp) / _hp_max)
	_value(font, fsz, Vector2(PAD + bw + 8, y), "%d / %d" % [_hp, _hp_max])
	y += BAR_H + BAR_GAP
	if _armor_max > 0:
		_bar(Vector2(PAD, y), bw * 0.8, float(_armor) / _armor_max, ARMOR_COL)
		_value(font, fsz, Vector2(PAD + bw + 8, y), "%d / %d" % [_armor, _armor_max])
		y += BAR_H + BAR_GAP
	_bar(Vector2(PAD, y), bw, clampf(_insp / _insp_need, 0.0, 1.0), INSP_COL)
	_value(font, fsz, Vector2(PAD + bw + 8, y), "Lv %d" % _level)
	y += BAR_H + BAR_GAP + 1
	# lượt dash: ô nghiêng
	var x := PAD
	for i in _dash_max:
		var fill := clampf(_dash - i, 0.0, 1.0)
		var pip := _slant_rect(Vector2(x, y), PIP_W, PIP_H, 5.0)
		draw_colored_polygon(pip, EMPTY_COL)
		if fill > 0.0:
			var c := DASH_COL if fill >= 1.0 else DASH_COL.darkened(0.5)
			draw_colored_polygon(_slant_rect(Vector2(x, y), PIP_W * fill, PIP_H, 5.0), c)
			if fill >= 1.0:
				draw_line(Vector2(x + 6, y + 2), Vector2(x + PIP_W - 3, y + 2), c.lightened(0.45), 2.0)
		draw_polyline(pip + PackedVector2Array([pip[0]]), EDGE_COL, 2.0)
		x += PIP_W + 6.0


## Thanh vát chéo đầu phải: nền rỗng, phần "vừa mất" trắng mờ, phần đầy màu + vệt sáng trên.
func _bar(at: Vector2, w: float, frac: float, col: Color, ghost := -1.0) -> void:
	var full := _slant_rect(at, w, BAR_H, SLANT)
	draw_colored_polygon(full, EMPTY_COL)
	if ghost > frac:
		draw_colored_polygon(_slant_rect(at, w * clampf(ghost, 0.0, 1.0), BAR_H, SLANT), Color(0.92, 0.38, 0.26, 0.9))
	if frac > 0.0:
		var fw := w * clampf(frac, 0.0, 1.0)
		draw_colored_polygon(_slant_rect(at, fw, BAR_H, SLANT), col)
		draw_rect(Rect2(at.x + 2, at.y + 2, maxf(fw - SLANT - 2, 0.0), 3), col.lightened(0.4))
		draw_rect(Rect2(at.x + 2, at.y + BAR_H - 4, maxf(fw - 4, 0.0), 2), col.darkened(0.3))
	draw_polyline(full + PackedVector2Array([full[0]]), EDGE_COL, 2.0)


func _slant_rect(at: Vector2, w: float, hh: float, slant: float) -> PackedVector2Array:
	var s := minf(slant, w)
	return PackedVector2Array([at, at + Vector2(w, 0), at + Vector2(w - s, hh), at + Vector2(0, hh)])


func _value(font: Font, fsz: int, at: Vector2, text: String) -> void:
	var p := at + Vector2(0, BAR_H * 0.5 + fsz * 0.36)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 4, EDGE_COL)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.97, 0.9, 0.76))
