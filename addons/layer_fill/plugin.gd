@tool
extends EditorPlugin
## Chuyển chuột trên viewport 2D sang LayerFill đang chọn để tô mask.

var _node: LayerFill


func _handles(object: Object) -> bool:
	return object is LayerFill


func _edit(object: Object) -> void:
	_node = object as LayerFill


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if _node == null or not is_instance_valid(_node):
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return false
		var local := _local(mb.position)
		if mb.pressed:
			_node.begin_stroke(local, mb.button_index == MOUSE_BUTTON_RIGHT)
		else:
			var snap: Array = _node.end_stroke()
			var ur := get_undo_redo()
			ur.create_action("Tô layer fill")
			ur.add_do_method(_node, "set_mask_bytes", snap[1])
			ur.add_undo_method(_node, "set_mask_bytes", snap[0])
			ur.commit_action(false)
		return true
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_node.continue_stroke(_local((event as InputEventMouseMotion).position))
		return true
	return false


func _local(screen: Vector2) -> Vector2:
	return _node.get_global_transform_with_canvas().affine_inverse() * screen
