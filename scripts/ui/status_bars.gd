class_name StatusBars
extends Control
## Góc trên trái (HUD v4, docs/ui_mockup/v4.html): đĩa sứ giữ số Level (vòng vàng quanh vành = kinh nghiệm,
## nhãn LV ở mép dưới); hai vành kem kéo ra từ đĩa: HP + khiên (số máu bên phải) và dash (số lượt bên phải).
## Hai thanh cùng dài, cùng cao, cách đều tâm đĩa. Nhiều ô thì ô hẹp lại, chiều dài không đổi.
## Toạ độ = mockup x1.2 (viewport 1920 hiện trong cửa sổ 1600).

const ORG := Vector2(12, 12)      # HUD root đã lề 16 → đĩa nằm ở lề 28
const D := 116.0                  # đường kính đĩa
const RIM_X := 96.0               # vành bắt đầu (nằm dưới đĩa)
const RIM_W := 432.0
const RIM_H := 32.0
const RIM_GAP := 4.0              # khe giữa hai vành, chia đều quanh tâm đĩa
const BAR_X := 58.0               # ô bắt đầu trong vành (tính từ RIM_X + bán kính đĩa phần che)
const BAR_W := 262.0
const BLK_H := 14.0
const BLK_GAP := 4.0
const SLANT := 3.5
const NUM_PAD := 18.0

const DASH_COL := Color("c0cbdc")   # bạc (HUD không màu mè)
const SILVER := Color("c0cbdc")
const STEEL := Color("5a6988")
const ARMOR_COL := Color("8b9bb4")
const OFF_COL := Color("3a4466")
const DARK := Color(0.149, 0.169, 0.267)      # #262b44 lòng đĩa
const WHITE_BLK := Color(0.96, 0.96, 0.96)

var _hp := 0
var _hp_max := 1
var _armor := 0
var _armor_max := 0
var _insp := 0.0
var _insp_need := 1.0
var _level := 1
var _dash := 3.0   # ngoài ván (làng) không có người chơi horde: hiện đầy
var _dash_max := 3
var _shown_hp := -1.0   # khối vừa mất đỏ rồi tắt dần


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(&"status_bars")
	custom_minimum_size = Vector2(ORG.x + RIM_X + RIM_W + 4.0, ORG.y + D + 12.0)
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
	if _shown_hp < 0.0 or _shown_hp < _hp:
		_shown_hp = _hp
	else:
		_shown_hp = move_toward(_shown_hp, _hp, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var c := ORG + Vector2(D, D) * 0.5          # tâm đĩa
	# hai vành: trên = HP, dưới = dash; khe giữa nằm đúng ngang tâm đĩa
	var hp_r := Rect2(ORG.x + RIM_X, c.y - RIM_GAP * 0.5 - RIM_H, RIM_W, RIM_H)
	var ds_r := Rect2(ORG.x + RIM_X, c.y + RIM_GAP * 0.5, RIM_W, RIM_H)
	_rim(hp_r)
	_rim(ds_r)
	# HP + khiên
	var cols: Array[Color] = []
	for i in _hp_max:
		if i < _hp:
			cols.append(WHITE_BLK)
		elif i < ceili(_shown_hp):
			cols.append(Color(0.894, 0.231, 0.267))
		else:
			cols.append(OFF_COL)
	for i in _armor_max:
		cols.append(ARMOR_COL if i < _armor else OFF_COL)
	_blocks(hp_r, cols, [])
	_icon(hp_r, "heart")
	_num(font, hp_r, "%d/%d" % [_hp, _hp_max])
	# dash: ô đang hồi đầy dần
	var dc: Array[Color] = []
	var fills: Array = []
	for i in _dash_max:
		dc.append(OFF_COL)
		fills.append(clampf(_dash - i, 0.0, 1.0))
	_blocks(ds_r, dc, fills)
	_icon(ds_r, "dash")
	_num(font, ds_r, "%d/%d" % [floori(_dash), _dash_max])
	# đĩa sứ (vẽ sau để che đầu vành)
	draw_circle(c, 57.0, UISkin.INK)
	draw_circle(c, 53.0, STEEL)
	draw_arc(c, 53.0, 0.0, TAU, 64, SILVER, 2.0, true)
	for k in 8:   # hoa văn: 8 hạt bạc quanh vành đĩa
		draw_circle(c + Vector2.from_angle(k * TAU / 8.0 + PI / 8.0) * 50.0, 1.6, SILVER)
	draw_arc(c, 45.0, 0.0, TAU, 64, OFF_COL, 5.0, true)
	var xp := clampf(_insp / _insp_need, 0.0, 1.0)
	if xp > 0.0:
		draw_arc(c, 45.0, -PI * 0.5, -PI * 0.5 + TAU * xp, 64, Color.WHITE, 5.0, true)
	draw_circle(c, 40.0, SILVER)
	draw_circle(c, 38.0, DARK)
	# số level đúng tâm (căn theo hộp chữ thật: ascent - descent)
	var big := UISkin.fs(30)
	var ls := str(_level)
	var lw := font.get_string_size(ls, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var base := c.y + (font.get_ascent(big) - font.get_descent(big)) * 0.5
	# bù theo đo pixel: chữ số Chunky có 1 px font (=3 px ở cỡ 30) khoảng trống bên phải, và hộp ascent
	# cao hơn nét chữ → đẩy phải 1.5, xuống 2 để nét chữ nằm đúng tâm đĩa
	var lp := Vector2(roundf(c.x - lw * 0.5 + 1.5), roundf(base + 2.0))
	draw_string_outline(font, lp, ls, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 6, UISkin.INK)
	draw_string(font, lp, ls, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color.WHITE)
	# nhãn LV vàng gắn mép dưới đĩa
	var tag := Rect2(roundf(c.x - 22.0), ORG.y + D - 18.0, 44.0, 24.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = STEEL
	sb.border_color = SILVER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.draw(get_canvas_item(), tag)
	var small := UISkin.fs(15)
	var tw := font.get_string_size("LV", HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var tb := tag.get_center().y + (font.get_ascent(small) - font.get_descent(small)) * 0.5
	draw_string(font, Vector2(roundf(tag.get_center().x - tw * 0.5), roundf(tb)), "LV",
			HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color.WHITE)


## Vành kem: viền mực 2px, chỉ xám xanh bên trong, bo tròn đầu phải
func _rim(r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UISkin.INK, 0.85)
	sb.border_color = STEEL
	sb.set_border_width_all(2)
	sb.corner_radius_top_right = int(r.size.y * 0.5)
	sb.corner_radius_bottom_right = int(r.size.y * 0.5)
	sb.draw(get_canvas_item(), r)
	var ln := StyleBoxFlat.new()
	ln.draw_center = false
	ln.border_color = Color(SILVER, 0.35)
	ln.set_border_width_all(1)
	ln.corner_radius_top_right = int(r.size.y * 0.5) - 4
	ln.corner_radius_bottom_right = int(r.size.y * 0.5) - 4
	ln.draw(get_canvas_item(), r.grow(-4.0))
	# hoa văn: thoi bạc nhỏ ở đầu phải vành
	var e := Vector2(r.end.x, r.get_center().y)
	draw_colored_polygon(PackedVector2Array([e + Vector2(-6, 0), e + Vector2(0, -6), e + Vector2(6, 0), e + Vector2(0, 6)]), UISkin.INK)
	draw_colored_polygon(PackedVector2Array([e + Vector2(-4, 0), e + Vector2(0, -4), e + Vector2(4, 0), e + Vector2(0, 4)]), SILVER)


## Hàng ô nghiêng viền mực, tổng dài BAR_W cố định; fills (dash) = phần đã hồi của từng ô
func _blocks(r: Rect2, cols: Array[Color], fills: Array) -> void:
	var n := cols.size()
	if n == 0:
		return
	var x0 := r.position.x + BAR_X
	var y := roundf(r.get_center().y - BLK_H * 0.5)
	var w := (BAR_W - BLK_GAP * (n - 1)) / float(n)
	for i in n:
		var x := x0 + i * (w + BLK_GAP)
		draw_colored_polygon(_para(x - 2.0, y - 2.0, w + 4.0, BLK_H + 4.0), UISkin.INK)
		draw_colored_polygon(_para(x, y, w, BLK_H), cols[i])
		if not fills.is_empty() and fills[i] > 0.0:
			var f: float = fills[i]
			draw_colored_polygon(_para(x, y, w * f, BLK_H), DASH_COL if f >= 1.0 else DASH_COL.darkened(0.45))


func _para(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	var s := SLANT * h / BLK_H
	return PackedVector2Array([Vector2(x + s, y), Vector2(x + w + s, y), Vector2(x + w, y + h), Vector2(x, y + h)])


## Số căn phải trong vành, căn giữa dọc theo hộp chữ thật
func _num(font: Font, r: Rect2, text: String) -> void:
	var fsz := UISkin.fs(20)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	var base := r.get_center().y + (font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5
	draw_string(font, Vector2(roundf(r.end.x - NUM_PAD - w), roundf(base)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, SILVER)


static var _icons := {}


## Icon svg trắng đặc trước hàng ô, căn giữa dọc theo vành
func _icon(r: Rect2, n: String) -> void:
	if not _icons.has(n):
		var t: Texture2D = load("res://assets/ui/svg/clock/" + n + ".svg")
		_icons[n] = ImageTexture.create_from_image(t.get_image())
	var sz := 20.0
	var cx := r.position.x + BAR_X - 16.0
	draw_texture_rect(_icons[n], Rect2(Vector2(roundf(cx - sz * 0.5), roundf(r.get_center().y - sz * 0.5)), Vector2(sz, sz)), false)
