@tool
extends EditorPlugin
## Chuyển chuột trên viewport 2D sang LayerFill đang chọn để tô mask.
## Trái tô, phải xoá về cỏ, [ ] đổi cỡ brush, Ctrl+Z hoàn tác.

var _node: LayerFill
var _iso: LayerFillIso


func _handles(object: Object) -> bool:
	return object is LayerFill or object is LayerFillIso


func _edit(object: Object) -> void:
	if _iso and is_instance_valid(_iso):
		_iso.set_cursor(Vector2.ZERO, false)
		if _iso.mask() and _iso.mask().stroke_done.is_connected(_on_iso_stroke):
			_iso.mask().stroke_done.disconnect(_on_iso_stroke)
	_iso = object as LayerFillIso
	if _iso and _iso.mask():
		_iso.mask().stroke_done.connect(_on_iso_stroke)
	if _iso or object == null:
		if object == null:
			_edit_2d(null)
		return
	_edit_2d(object)


func _on_iso_stroke(before: Image, after: Image) -> void:
	var ur := get_undo_redo()
	ur.create_action("Tô layer fill iso")
	ur.add_do_method(_iso.mask(), "set_image", after)
	ur.add_undo_method(_iso.mask(), "set_image", before)
	ur.commit_action(false)


## Tô trên viewport 3D: chiếu tia chuột xuống mặt đất của LayerFillIso.
func _forward_3d_gui_input(cam: Camera3D, event: InputEvent) -> int:
	if _iso == null or not is_instance_valid(_iso) or _iso.mask() == null:
		return EditorPlugin.AFTER_GUI_INPUT_PASS
	var m := _iso.mask()
	if event is InputEventMouse:
		var mp := (event as InputEventMouse).position
		var hit: Variant = _iso.ray_to_map(cam.project_ray_origin(mp), cam.project_ray_normal(mp))
		if hit == null:
			return EditorPlugin.AFTER_GUI_INPUT_PASS
		var p: Vector2 = hit
		_iso.set_cursor(p, true)
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
				return EditorPlugin.AFTER_GUI_INPUT_PASS
			if mb.pressed:
				m.begin_stroke(p, mb.button_index == MOUSE_BUTTON_RIGHT)
			else:
				m.end_stroke()
			return EditorPlugin.AFTER_GUI_INPUT_STOP
		if m.is_painting():
			m.continue_stroke(p)
			return EditorPlugin.AFTER_GUI_INPUT_STOP
	elif event is InputEventKey and event.pressed:
		var k := (event as InputEventKey).keycode
		if k == KEY_BRACKETRIGHT or k == KEY_BRACKETLEFT:
			_iso.brush_radius = clampi(_iso.brush_radius + (1 if k == KEY_BRACKETRIGHT else -1), 2, 40)
			return EditorPlugin.AFTER_GUI_INPUT_STOP
	return EditorPlugin.AFTER_GUI_INPUT_PASS


func _edit_2d(object: Object) -> void:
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
