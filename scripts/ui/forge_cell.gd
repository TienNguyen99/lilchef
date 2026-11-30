@tool
class_name ForgeCell
extends Button
## Một ô vuông trên Cây Lò Rèn. Kéo thả ô trong scenes/ui/forge_tree.tscn để đổi vị trí,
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
	custom_minimum_size = Vector2(76, 76)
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
	var r := Rect2(Vector2.ZERO, size)
	var lift := sin(_bob) * 2.0 if state == State.AVAILABLE else 0.0
	r.position.y += lift
	# khung ô kiểu Thẻ công thức (hud_slot: đĩa bo góc có vành), ăn màu theo trạng thái
	var line := c.lerp(Color.WHITE, 0.3 * _hover) if state != State.LOCKED else Color(c, 0.7)
	var plate := _plate_poly(r, 9.0)
	draw_colored_polygon(plate, Color(0.07, 0.09, 0.14, 0.96).lerp(Color(0.12, 0.15, 0.22, 0.98), _hover))
	draw_polyline(plate + PackedVector2Array([plate[0]]), line, 3.0 if state == State.OWNED else 2.0)
	var rim := _plate_poly(r.grow(-7.0), 6.0)
	draw_polyline(rim + PackedVector2Array([rim[0]]), Color(line, 0.35), 1.0)
	if selected:
		var sel := _plate_poly(r.grow(6.0), 12.0)
		draw_polyline(sel + PackedVector2Array([sel[0]]), Color(1, 0.82, 0.4, 0.9), 2.0)
	# viền + phát sáng
	var glow := maxf(_hover, _glow)
	if glow > 0.0:
		for i in 3:
			var g := r.grow(2.0 + i * 3.0)
			draw_rect(g, Color(c, 0.18 * glow * (1.0 - i * 0.3)), false, 3.0)
	var k := 10.0
	# icon: giữa ô, 56% cạnh, không chạm viền
	# mở được: quầng lửa than "thở" sau icon, mời bấm
	if state == State.AVAILABLE:
		var pulse := 0.5 + 0.5 * sin(_bob * 1.5)
		draw_circle(r.get_center(), r.size.x * 0.36, Color(1.0, 0.55, 0.2, 0.10 + 0.12 * pulse))
		draw_circle(r.get_center(), r.size.x * 0.24, Color(1.0, 0.7, 0.3, 0.10 + 0.10 * pulse))
	if _icon:
		var isz := r.size * 0.56
		var ir := Rect2(r.position + (r.size - isz) * 0.5, isz)
		# đã có: icon trôi nhẹ lên xuống; khoá: chỉ còn bóng đen (chưa biết mặt mũi)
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
		var ms := _plate_poly(r.grow(4.0), 11.0)
		draw_polyline(ms + PackedVector2Array([ms[0]]), Color(1, 0.85, 0.45), 2.0)
		var sc := r.position + Vector2(r.size.x - 14, 14)
		var pts := PackedVector2Array()
		for q in 10:
			pts.append(sc + Vector2.from_angle(-PI / 2 + q * PI / 5) * (8.0 if q % 2 == 0 else 3.5))
		draw_colored_polygon(pts, Color(1, 0.85, 0.45))
	if badge.a > 0.0:
		var br := Rect2(r.position + Vector2(10, 10), Vector2(12, 12))
		draw_rect(br, badge)
		draw_rect(br, Color(0.05, 0.03, 0.06), false, 2.0)
	if state == State.LOCKED or state == State.BLOCKED:
		_draw_lock(r.position + Vector2(r.size.x - k - 10, r.size.y - k - 10), c)


## Khung "đĩa" kiểu Thẻ công thức: hình chữ nhật vát 4 góc (bát giác)
func _plate_poly(r: Rect2, cut: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])


func _draw_lock(p: Vector2, c: Color) -> void:
	draw_rect(Rect2(p, Vector2(12, 9)), c)
	draw_arc(p + Vector2(6, 0), 4.0, PI, TAU, 8, c, 2.0)
