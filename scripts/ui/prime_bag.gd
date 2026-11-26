extends CanvasLayer
## Túi nguyên liệu quý (Sổ Menu) trong ván. Kéo một viên ra ngoài túi rồi thả: nó rơi xuống đất
## chỗ con trỏ (trong tầm 3m quanh nhân vật), đồng đội đi qua sẽ nhặt. horde_test lo phần mạng.

signal dropped(role_key: String, at: Vector3)
## Đang kéo (khoá điều khiển nhân vật để chuột trái không chém).
signal dragging(on: bool)

var _slots := {}   # role -> Label số lượng
var _icons := {}   # role -> TextureRect trong ô


func _ready() -> void:
	layer = 12
	var box := HBoxContainer.new()
	box.anchor_left = 0.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 16
	box.offset_top = -132
	box.offset_bottom = -84
	box.add_theme_constant_override(&"separation", 6)
	add_child(box)
	for r in MenuBookData.ROLE_ORDER:
		var s := _Slot.new()
		s.role_key = r
		s.bag = self
		s.custom_minimum_size = Vector2(44, 44)
		s.tooltip_text = "%s (%s)\nDrag out to drop it for a teammate" % [MenuBookData.PRIMES[r].name, MenuBookData.ROLES[r].name]
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.06, 0.05, 0.6)
		bg.border_color = Color(MenuBookData.ROLES[r].color, 0.8)
		bg.set_border_width_all(2)
		s.add_theme_stylebox_override(&"panel", bg)
		var ic := Icons.rect(MenuBookData.prime_tex(r), 32)
		ic.set_anchors_preset(Control.PRESET_CENTER)
		ic.position = Vector2(6, 6)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(ic)
		_icons[r] = ic
		var l := Label.new()
		l.add_theme_font_size_override(&"font_size", 14)
		l.add_theme_constant_override(&"outline_size", 4)
		l.add_theme_color_override(&"font_outline_color", Color.BLACK)
		l.position = Vector2(28, 24)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(l)
		box.add_child(s)
		_slots[r] = l
	refresh()


func refresh() -> void:
	for r in _slots:
		var n := MenuBookData.prime_count(r)
		_slots[r].text = str(n)
		(_slots[r].get_parent() as Control).modulate.a = 1.0 if n > 0 else 0.4


## Nhặt được: hình bay từ `from` (toạ độ màn hình) vào ô, ô nảy lên và nháy sáng. level_up: nháy vàng lâu hơn.
func pickup_fx(role_key: String, from: Vector2, level_up := false) -> void:
	var slot: Control = _icons[role_key].get_parent()
	var fly := Icons.rect(MenuBookData.prime_tex(role_key), 40)
	fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fly)
	fly.position = from - Vector2(20, 20)
	var to := slot.global_position + Vector2(2, 2)
	var mid := (from + to) * 0.5 + Vector2(0, -140)
	var tw := fly.create_tween()
	tw.tween_method(func(t: float):
		var a := from.lerp(mid, t)
		var b := mid.lerp(to + Vector2(20, 20), t)
		fly.position = a.lerp(b, t) - Vector2(20, 20)
		fly.scale = Vector2.ONE * lerpf(1.3, 0.8, t), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		fly.queue_free()
		_bump(slot, level_up))


func _bump(slot: Control, level_up: bool) -> void:
	slot.pivot_offset = slot.size * 0.5
	var tw := slot.create_tween()
	tw.tween_property(slot, "scale", Vector2.ONE * 1.35, 0.07)
	tw.tween_property(slot, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var flash := Color(1.8, 1.6, 0.7) if level_up else Color(1.8, 1.8, 1.8)
	var n := 4 if level_up else 2
	var bl := slot.create_tween()
	for k in n:
		bl.tween_property(slot, "modulate", flash, 0.06)
		bl.tween_property(slot, "modulate", Color.WHITE, 0.1)


## Điểm trên mặt đất dưới con trỏ, kéo về trong tầm 3m quanh `center`.
func ground_under_mouse(center: Vector3) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return center
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) < 0.001:
		return center
	var hit := o + d * (-o.y / d.y)
	var off := Vector3(hit.x - center.x, 0, hit.z - center.z)
	if off.length() > 3.0:
		off = off.normalized() * 3.0
	return Vector3(center.x + off.x, 0, center.z + off.z)


class _Slot:
	extends PanelContainer
	var role_key := ""
	var bag: Node

	var _dragging := false

	func _get_drag_data(_at: Vector2) -> Variant:
		if MenuBookData.prime_count(role_key) <= 0:
			return null
		var pv := Icons.rect(MenuBookData.prime_tex(role_key), 40)
		pv.modulate = Color(1.4, 1.2, 0.6)
		set_drag_preview(pv)
		_dragging = true
		bag.emit_signal(&"dragging", true)
		return {"prime": role_key}

	func _notification(what: int) -> void:
		# thả ra ngoài túi -> vứt xuống đất (thả lại vào túi = huỷ)
		if what == NOTIFICATION_DRAG_END and _dragging:
			_dragging = false
			bag.emit_signal(&"dragging", false)
			if get_viewport().gui_is_drag_successful():
				return
			if get_parent().get_global_rect().has_point(get_viewport().get_mouse_position()):
				return
			bag.emit_signal(&"dropped", role_key, Vector3.ZERO)
