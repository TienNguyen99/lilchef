@tool
class_name ForgeCell
extends Button
## Một huy hiệu bánh răng tròn trên Cây Lò Rèn. Kéo thả ô trong scenes/ui/forge_tree.tscn để đổi vị trí,
## đặt weapon_id ở Inspector. Ô tự vẽ khung + icon theo trạng thái (đã có / mở được / khoá).

enum State { OWNED, AVAILABLE, LOCKED, BLOCKED }

@export var weapon_id := "cleaver":
	set(v):
		weapon_id = v
		_icon = Icons.weapon(v)
		queue_redraw()

const COL := {
	State.OWNED: Color(1, 1, 1),
	State.AVAILABLE: Color(1, 0.82, 0.3),
	State.LOCKED: Color(0.45, 0.45, 0.5),
	State.BLOCKED: Color(0.75, 0.45, 0.35),
}

## >= 0: ô trường phái (thứ tự trong GameState.STYLES[weapon_id]); accent = màu vị
@export var style_idx := -1
var accent := Color(0, 0, 0, 0):
	set(v):
		accent = v
		queue_redraw()
## chấm màu vị ở góc ô dụng cụ (trường phái đã chọn); a = 0 là không có
var badge := Color(0, 0, 0, 0):
	set(v):
		badge = v
		queue_redraw()
## trường phái đã tinh thông (T3): viền vàng đôi + sao
var mastered := false:
	set(v):
		mastered = v
		queue_redraw()
var selected := false:
	set(v):
		selected = v
		queue_redraw()

var state := State.LOCKED:
	set(v):
		state = v
		queue_redraw()
var _icon: Texture2D


## Đổi icon ô (đồ rèn của trường phái); null = icon dụng cụ gốc
func set_icon(t: Texture2D) -> void:
	_icon = t if t else Icons.weapon(weapon_id)
	queue_redraw()
var _hover := 0.0     # 0..1, tween khi rê chuột
var _glow := 0.0      # nháy khi là ô cha cần có (Rolling Pin)
var _bob := 0.0
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(104, 104)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	flat = true
	for st in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	focus_mode = Control.FOCUS_ALL
	_icon = Icons.weapon(weapon_id)
	if Engine.is_editor_hint():
		return
	Selector.follow(self)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_set_hover.bind(true))
	focus_exited.connect(_set_hover.bind(false))


func _set_hover(on: bool) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_method(func(x): _hover = x; queue_redraw(), _hover, 1.0 if on else 0.0, 0.12)
	tw.tween_property(self, "scale", Vector2.ONE * (1.08 if on else 1.0), 0.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func flash() -> void:
	var tw := create_tween()
	tw.tween_method(func(x): _glow = x; queue_redraw(), 1.0, 0.0, 0.9)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	# ô mở được thì nảy nhẹ để mời bấm; ô đã có thì icon trôi nhẹ
	_t += delta
	if state == State.AVAILABLE:
		_bob += delta * 4.0
		queue_redraw()
	elif state == State.OWNED and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var c: Color = COL[state]
	if accent.a > 0.0 and state in [State.OWNED, State.AVAILABLE]:
		c = accent if state == State.OWNED else accent.lerp(Color(0.6, 0.6, 0.6), 0.35)
	var lift := sin(_bob) * 2.0 if state == State.AVAILABLE else 0.0
	var ctr := size * 0.5 + Vector2(0, lift)
	var R := minf(size.x, size.y) * 0.5 - 2.0
	var line := c.lerp(Color.WHITE, 0.3 * _hover) if state != State.LOCKED else Color(c, 0.7)
	# phát sáng (rê chuột / nháy ô cha)
	var glow := maxf(_hover, _glow)
	if glow > 0.0:
		for i in 3:
			draw_arc(ctr, R + 3.0 + i * 3.0, 0, TAU, 40, Color(c, 0.2 * glow * (1.0 - i * 0.3)), 3.0)
	# mở được: quầng lửa than "thở"
	if state == State.AVAILABLE:
		var pulse := 0.5 + 0.5 * sin(_bob * 1.5)
		draw_circle(ctr, R + 4.0, Color(1.0, 0.55, 0.2, 0.08 + 0.12 * pulse))
	# huy hiệu bánh răng: răng quay chậm khi rê chuột / đã có
	var spin := _t * (0.6 if state == State.OWNED else 0.0) + _hover * 0.4
	var gear := _gear_poly(ctr, R, R - 6.0, 12, spin)
	draw_colored_polygon(gear, Color(0.07, 0.09, 0.14, 0.97).lerp(Color(0.12, 0.15, 0.22, 0.98), _hover))
	draw_polyline(gear + PackedVector2Array([gear[0]]), line, 2.5 if state == State.OWNED else 1.5)
	# đĩa trong + vành mảnh
	var inner := R - 11.0
	draw_circle(ctr, inner, Color(0.1, 0.13, 0.2, 1.0) if state == State.OWNED else Color(0.06, 0.08, 0.12, 1.0))
	draw_arc(ctr, inner, 0, TAU, 36, Color(line, 0.55), 1.5)
	draw_arc(ctr + Vector2(-1, -1), inner - 4.0, PI * 1.05, PI * 1.55, 10, Color(1, 1, 1, 0.18), 2.0)
	if selected:
		# vòng nét đứt quay quanh ô đang chọn
		var n := 16
		for q in n:
			var a0 := _t * 1.2 + q * TAU / n
			draw_arc(ctr, R + 6.0, a0, a0 + TAU / n * 0.55, 4, Color(1, 0.82, 0.4, 0.9), 2.0)
	if _icon:
		var isz := Vector2.ONE * inner * 1.55
		var ir := Rect2(ctr - isz * 0.5, isz)
		# đã có: icon trôi nhẹ; khoá: chỉ còn bóng đen
		if state == State.OWNED:
			ir.position.y += sin(_t * 2.2 + get_index()) * 1.5
		var mod := Color.WHITE
		if state == State.AVAILABLE:
			mod = Color(1, 0.92, 0.8)
		elif state != State.OWNED:
			mod = Color(0.12, 0.14, 0.2)
			draw_texture_rect(_icon, Rect2(ir.position + Vector2(1, 1), ir.size), false, Color(c, 0.35))
		draw_texture_rect(_icon, ir, false, mod)
	if mastered and state == State.OWNED:
		draw_arc(ctr, R + 3.0, 0, TAU, 40, Color(1, 0.85, 0.45), 2.0)
		_star(ctr + Vector2.from_angle(-PI / 4) * R, 9.0, Color(1, 0.85, 0.45))
	if badge.a > 0.0:
		var bp := ctr + Vector2.from_angle(-PI * 0.75) * (R - 2.0)
		draw_circle(bp, 7.0, Color(0.05, 0.06, 0.1))
		draw_circle(bp, 5.0, badge)
	if state == State.LOCKED or state == State.BLOCKED:
		var lp := ctr + Vector2.from_angle(PI * 0.25) * (R - 4.0)
		draw_circle(lp, 10.0, Color(0.05, 0.06, 0.1))
		_draw_lock(lp - Vector2(6, 2), c)


## Vành bánh răng: n răng hình thang quanh tâm
func _gear_poly(ctr: Vector2, r_out: float, r_in: float, n: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var step := TAU / n
	for i in n:
		var a := rot + i * step
		pts.append(ctr + Vector2.from_angle(a - step * 0.30) * r_in)
		pts.append(ctr + Vector2.from_angle(a - step * 0.18) * r_out)
		pts.append(ctr + Vector2.from_angle(a + step * 0.18) * r_out)
		pts.append(ctr + Vector2.from_angle(a + step * 0.30) * r_in)
	return pts


func _star(sc: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in 10:
		pts.append(sc + Vector2.from_angle(-PI / 2 + q * PI / 5) * (r if q % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, Color(0.05, 0.06, 0.1))
	var p2 := PackedVector2Array()
	for v in pts:
		p2.append(sc + (v - sc) * 0.75)
	draw_colored_polygon(p2, col)


func _draw_lock(p: Vector2, c: Color) -> void:
	draw_rect(Rect2(p, Vector2(12, 9)), c)
	draw_arc(p + Vector2(6, 0), 4.0, PI, TAU, 8, c, 2.0)
