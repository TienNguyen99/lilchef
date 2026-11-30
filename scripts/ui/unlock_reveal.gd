class_name UnlockReveal
extends CanvasLayer
## Màn mở khoá: nền tối dần, tia sáng xoay sau thẻ, thẻ bật ra (nảy), icon trôi, lấp lánh bay lên,
## chữ hiện lần lượt. Bấm / [E] / tự đóng sau 6 giây.
## Dùng: UnlockReveal.show_reward(node, {kind, title, body, icon, color})

signal closed

var info: Dictionary
var _t := 0.0
var _canvas: Control
var _card: PanelContainer
var _icon: TextureRect
var _sparks: Array = []   # [pos, vel, life]
var _can_close := false


static func show_reward(host: Node, d: Dictionary) -> UnlockReveal:
	var r := UnlockReveal.new()
	r.info = d
	host.get_tree().root.add_child(r)
	return r


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	var col: Color = info.get("color", Color(1, 0.82, 0.4))
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_bg)
	_canvas.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close())
	add_child(_canvas)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.97)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(28)
	_card.add_theme_stylebox_override(&"panel", sb)
	_card.custom_minimum_size = Vector2(520, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_card)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override(&"separation", 10)
	_card.add_child(v)
	var kind := _lbl(String(info.get("kind", "Unlocked")).to_upper(), 20, col)
	v.add_child(kind)
	_icon = TextureRect.new()
	_icon.texture = info.get("icon")
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(112, 112)
	v.add_child(_icon)
	var title := _lbl(String(info.get("title", "")), 38, Color(1, 0.92, 0.7))
	v.add_child(title)
	var body := _lbl(String(info.get("body", "")), 20, Color(0.88, 0.92, 0.97))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(body)
	var hint := _lbl("click / [E]", 15, Color(0.5, 0.58, 0.7))
	v.add_child(hint)
	# vào: thẻ bật ra, chữ hiện lần lượt
	_card.pivot_offset = Vector2(260, 160)
	_card.scale = Vector2(0.2, 0.2)
	_card.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.2)
	var k := 0
	for n in [kind, title, body, hint]:
		n.modulate.a = 0.0
		tw.tween_property(n, "modulate:a", 1.0, 0.3).set_delay(0.25 + k * 0.15)
		k += 1
	Sfx.play(&"reward", -2.0, 1.0, 0.0)
	Sfx.play(&"sparkle", -8.0, 1.0, 0.0)
	get_tree().create_timer(0.8, true, false, true).timeout.connect(func(): _can_close = true)
	get_tree().create_timer(6.0, true, false, true).timeout.connect(_close)


func _lbl(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.03, 0.04, 0.07))
	l.add_theme_constant_override(&"outline_size", 6)
	return l


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"interact") or e.is_action_pressed(&"ui_accept"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	if not _can_close or is_queued_for_deletion():
		return
	_can_close = false
	var tw := create_tween().set_parallel()
	tw.tween_property(_card, "scale", Vector2(1.1, 0.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_canvas, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(func():
		closed.emit()
		queue_free())


func _process(delta: float) -> void:
	_t += delta
	if _icon:
		_icon.position.y = sin(_t * 3.0) * 4.0
	# lấp lánh bay lên quanh thẻ
	var c := _canvas.size * 0.5
	if randf() < delta * 30.0:
		_sparks.append([c + Vector2(randf_range(-300, 300), randf_range(40, 200)), Vector2(randf_range(-20, 20), randf_range(-120, -60)), 1.4])
	for s in _sparks:
		s[0] += s[1] * delta
		s[2] -= delta
	_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	_canvas.queue_redraw()


func _draw_bg() -> void:
	var col: Color = info.get("color", Color(1, 0.82, 0.4))
	var sz := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.03, 0.06, minf(_t * 2.0, 1.0) * 0.72))
	var c := sz * 0.5
	var grow := minf(_t * 1.6, 1.0)
	# tia sáng xoay
	for i in 12:
		var a := _t * 0.4 + i * TAU / 12.0
		var p := PackedVector2Array([c, c + Vector2.from_angle(a - 0.09) * 620.0 * grow, c + Vector2.from_angle(a + 0.09) * 620.0 * grow])
		_canvas.draw_colored_polygon(p, Color(col, 0.10))
	_canvas.draw_circle(c, 240.0 * grow, Color(col, 0.08))
	for s in _sparks:
		var a2: float = clampf(s[2], 0.0, 1.0)
		var q: Vector2 = s[0]
		_canvas.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color(1, 0.95, 0.7, a2))
		_canvas.draw_rect(Rect2(q - Vector2(5, 0.5), Vector2(10, 1)), Color(1, 0.95, 0.7, a2 * 0.6))
