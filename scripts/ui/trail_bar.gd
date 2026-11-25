class_name TrailBar
extends Control
## Thanh máu pixel có vệt trễ: trúng đòn thì phần đỏ tụt ngay, lớp nhạt phía sau đứng yên
## `hold` giây rồi rút dần về mức mới; lúc vừa trúng thì cả thanh nháy trắng.
## `marks`: các mốc (0..1) vẽ vạch dọc, vd. mốc đổi phase của boss.

@export var color := Color(0.95, 0.25, 0.15)
@export var trail_color := Color(1.0, 0.82, 0.78)
@export var hold := 0.4
@export var drain_speed := 0.9   # phần thanh / giây khi vệt rút
@export var show_trail := true
## "bar" = thanh thường, "boss" = rãnh lõm + phần đầy có khối + đinh vàng ở mốc phase
@export var skin := "bar"
var marks := PackedFloat32Array()
var value := 1.0
var trail := 1.0
var pulse := 0.0                 # >0: thanh nhấp nháy sáng (vd. boss đang gục)
var _hold_t := 0.0
var _flash := 0.0
var _bg: StyleBoxTexture
var _fill: StyleBoxTexture
var _trail_sb: StyleBoxTexture
var _mark_tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if skin == "boss":
		_bg = UISkin.box("boss_trough", 3, Color.WHITE, 0)
		_fill = UISkin.box("boss_fill", 3, color, 0)
		_trail_sb = UISkin.box("boss_fill", 3, trail_color, 0)
		_mark_tex = load("res://assets/ui/px/phase_mark.png")
	else:
		_bg = UISkin.bar_bg()
		_fill = UISkin.bar_fill(color)
		_trail_sb = UISkin.bar_fill(trail_color)


func set_color(c: Color) -> void:
	color = c
	if _fill:
		_fill.modulate_color = c


func set_value(v: float, instant := false) -> void:
	v = clampf(v, 0.0, 1.0)
	if instant or not show_trail:
		value = v
		trail = v
	elif v < value - 0.0005:
		if trail < value:
			trail = value
		value = v
		_hold_t = hold
		_flash = 1.0
	else:
		value = v
		trail = maxf(trail, v)
	queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		dirty = true
	if trail > value:
		if _hold_t > 0.0:
			_hold_t -= delta
		else:
			trail = move_toward(trail, value, maxf((trail - value) * 3.0, 0.08) * drain_speed * delta)
		dirty = true
	if pulse > 0.0:
		dirty = true
	if dirty:
		queue_redraw()


func _draw_part(sb: StyleBoxTexture, frac: float, mod: Color) -> void:
	var w := size.x * frac
	if w <= 0.5:
		return
	var r := Rect2(Vector2.ZERO, Vector2(w, size.y))
	if w < 18.0:
		draw_rect(r.grow(-3.0), sb.modulate_color * mod)
	else:
		var old := sb.modulate_color
		sb.modulate_color = old * mod
		draw_style_box(sb, r)
		sb.modulate_color = old


func _draw() -> void:
	if not _bg:
		return
	draw_style_box(_bg, Rect2(Vector2.ZERO, size))
	if show_trail and trail > value:
		_draw_part(_trail_sb, trail, Color.WHITE)
	var glow := 1.0 + _flash * 0.5
	if pulse > 0.0:
		glow += 0.45 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)) * pulse
	_draw_part(_fill, value, Color(glow, glow, glow, 1.0))
	if _flash > 0.0:
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(1, 1, 1, _flash * 0.5))
	# vạch mốc phase: khấc tối 2 pixel-art + chấm sáng phía trên
	for m in marks:
		var x := roundf(size.x * m / 3.0) * 3.0
		var lit := value > m
		if _mark_tex:
			draw_texture(_mark_tex, Vector2(x - 7.0, -12.0), Color.WHITE if lit else Color(0.55, 0.5, 0.5))
			continue
		draw_rect(Rect2(x - 3.0, 0.0, 6.0, size.y), Color(0.08, 0.04, 0.06, 0.95) if lit else Color(0.85, 0.6, 0.4, 0.75))
		draw_rect(Rect2(x - 3.0, -6.0, 6.0, 6.0), Color(1.0, 0.85, 0.55) if lit else Color(0.6, 0.45, 0.38))
