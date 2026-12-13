@tool
extends EditorPlugin
## Chuyển chuột trên viewport 2D sang LayerFill đang chọn để tô mask.
## Trái tô, phải xoá về cỏ, [ ] đổi cỡ brush, Ctrl+Z hoàn tác.

var _node: LayerFill


func _handles(object: Object) -> bool:
	return object is LayerFill


func _edit(object: Object) -> void:
	if _node and is_instance_valid(_node):
		_node.set_cursor(Vector2.ZERO, false)
		if _node.stroke_done.is_connected(_on_stroke):
			_node.stroke_done.disconnect(_on_stroke)
	_node = object as LayerFill
	if _node:
		_node.stroke_done.connect(_on_stroke)


func _on_stroke(before: Image, after: Image) -> void:
	var ur := get_undo_redo()
	ur.create_action("Tô layer fill")
	ur.add_do_method(_node, "set_mask_image", after)
	ur.add_undo_method(_node, "set_mask_image", before)
	ur.commit_action(false)


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if _node == null or not is_instance_valid(_node):
		return false
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var local := _local(mm.position)
		_node.set_cursor(local, true)
		if mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
			_node.continue_stroke(local)
			return true
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return false
		if mb.pressed:
			_node.begin_stroke(_local(mb.position), mb.button_index == MOUSE_BUTTON_RIGHT)
		else:
			_node.end_stroke()
		return true
	if event is InputEventKey and event.pressed:
		var k := (event as InputEventKey).keycode
		if k == KEY_BRACKETRIGHT or k == KEY_BRACKETLEFT:
			_node.brush_radius = clampi(_node.brush_radius + (1 if k == KEY_BRACKETRIGHT else -1), 2, 40)
			_node.set_cursor(_node._last_mouse, true)
			return true
	return false


func _local(screen: Vector2) -> Vector2:
	return _node.get_global_transform_with_canvas().affine_inverse() * screen
