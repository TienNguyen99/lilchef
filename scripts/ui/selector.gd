class_name Selector
extends Control
## Con trỏ chọn: 4 góc chữ L màu vàng bơ trượt tới ô đang rê chuột / đang focus, góc "thở" nhẹ.
## Dùng: Selector.follow(ô)  (một con trỏ cho mỗi CanvasLayer, tự tạo khi cần).

const COL := Color(1.0, 0.82, 0.4)
const ARM := 10.0     # chiều dài cạnh góc
const THICK := 3.0

var _t := 0.0
var _target: WeakRef


static func follow(c: Control) -> void:
	c.mouse_entered.connect(func(): _get_for(c).move_to(c))
	c.focus_entered.connect(func(): _get_for(c).move_to(c))
	c.mouse_exited.connect(func(): _get_for(c).leave(c))


static func _get_for(c: Control) -> Selector:
	var host: Node = c
	while host and not (host is CanvasLayer) and host.get_parent() != c.get_tree().root:
		host = host.get_parent()
	if host == null:
		host = c.get_tree().root
	var s: Selector = host.get_node_or_null("Selector")
	if s == null:
		s = Selector.new()
		s.name = "Selector"
		s.top_level = true
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.z_index = 50
		s.visible = false
		host.add_child(s)
	return s


func move_to(c: Control) -> void:
	if c is BaseButton and (c as BaseButton).disabled:
		return
	_target = weakref(c)
	var r := c.get_global_rect().grow(5.0)
	if not visible:
		visible = true
		global_position = r.position - Vector2(10, 10)
		size = r.size + Vector2(20, 20)
		modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "global_position", r.position, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "size", r.size, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.08)


func leave(c: Control) -> void:
	if _target and _target.get_ref() == c:
		_target = null
		create_tween().tween_property(self, "modulate:a", 0.0, 0.12).finished.connect(func():
			if _target == null:
				visible = false)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	# ô đích bị xoá / ẩn thì tắt
	var c: Control = _target.get_ref() if _target else null
	if _target and (c == null or not c.is_visible_in_tree()):
		_target = null
		visible = false
		return
	queue_redraw()


func _draw() -> void:
	var g := 2.0 + sin(_t * 6.0) * 2.0   # góc thở ra vào
	var r := Rect2(Vector2(-g, -g), size + Vector2(g, g) * 2.0)
	var a := r.position
	var b := r.end
	for corner in [[a, Vector2(1, 1)], [Vector2(b.x, a.y), Vector2(-1, 1)], [b, Vector2(-1, -1)], [Vector2(a.x, b.y), Vector2(1, -1)]]:
		var p: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		# bóng đen 1px dưới để nổi trên mọi nền
		draw_rect(Rect2(p + Vector2(minf(d.x, 0) * ARM, minf(d.y, 0) * THICK) + Vector2(1, 1), Vector2(ARM, THICK)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(p + Vector2(minf(d.x, 0) * ARM, minf(d.y, 0) * THICK), Vector2(ARM, THICK)), COL)
		draw_rect(Rect2(p + Vector2(minf(d.x, 0) * THICK, minf(d.y, 0) * ARM), Vector2(THICK, ARM)), COL)
