class_name PrimeBagTex
extends CanvasLayer
## Túi nguyên liệu quý (Sổ Menu) trong ván. Kéo một viên ra ngoài túi rồi thả: nó rơi xuống đất
## chỗ con trỏ (trong tầm 3m quanh nhân vật), đồng đội đi qua sẽ nhặt. horde_test lo phần mạng.

signal dropped(role_key: String, at: Vector3)
## Đang kéo (khoá điều khiển nhân vật để chuột trái không chém).
signal dragging(on: bool)

var _slots := {}   # role -> Label số lượng
var _icons := {}   # role -> TextureRect trong ô
var _ibox: HBoxContainer


func _ready() -> void:
	layer = 12
	# một khung Túi ở góc dưới trái: hàng trên nguyên liệu quý (Sổ Menu), hàng dưới nguyên liệu nấu
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UISkin.frame("hud_plaque", 44, 18))
	frame.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	frame.offset_left = 16
	frame.offset_bottom = -16
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 6)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rows)
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	rows.add_child(box)
	for r in MenuBookData.ROLE_ORDER:
		var s := _Slot.new()
		s.role_key = r
		s.bag = self
		s.custom_minimum_size = Vector2(44, 44)
		s.tooltip_text = "%s (%s)\nDrag out to drop it for a teammate" % [MenuBookData.PRIMES[r].name, MenuBookData.ROLES[r].name]
		s.add_theme_stylebox_override(&"panel", UISkin.slot(MenuBookData.ROLES[r].color, 0))
		var ic := Icons.rect(MenuBookData.prime_tex(r), 28)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 8
		ic.offset_top = 8
		ic.offset_right = -8
		ic.offset_bottom = -8
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(ic)
		_icons[r] = ic
		var l := Label.new()
		l.add_theme_font_size_override(&"font_size", 14)
		l.add_theme_constant_override(&"outline_size", 4)
		l.add_theme_color_override(&"font_outline_color", Color.BLACK)
		l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_right = -4
		l.offset_bottom = -1
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(l)
		box.add_child(s)
		_slots[r] = l
	# hàng trên: nguyên liệu quái rơi (GameState.pantry), chỉ hiện vị đang có
	var ibox := HBoxContainer.new()
	ibox.add_theme_constant_override(&"separation", 6)
	rows.add_child(ibox)
	_ibox = ibox
	for f in DishDB.WHEEL + ["star"]:
		var k: String = "ing:" + f
		var s := _Slot.new()
		s.role_key = k
		s.bag = self
		s.custom_minimum_size = Vector2(44, 44)
		s.tooltip_text = "%s ingredient\nDrag out to drop it for a teammate · C: cook" % (DishDB.FLAVORS[f].name if f != "star" else "Star")
		s.add_theme_stylebox_override(&"panel", UISkin.slot(DishDB.FLAVORS[f].color if f != "star" else Color(1, 0.85, 0.3), 0))
		var ic := Icons.rect(tex(k), 24)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 9
		ic.offset_top = 9
		ic.offset_right = -9
		ic.offset_bottom = -9
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(ic)
		_icons[k] = ic
		var l := Label.new()
		l.add_theme_font_size_override(&"font_size", 14)
		l.add_theme_constant_override(&"outline_size", 4)
		l.add_theme_color_override(&"font_outline_color", Color.BLACK)
		l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_right = -4
		l.offset_bottom = -1
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(l)
		ibox.add_child(s)
		_slots[k] = l
	GameState.pantry_changed.connect(refresh)
	refresh()


## Số lượng / hình của một ô: vai trò (nguyên liệu quý) hoặc "ing:<vị>" (nguyên liệu quái rơi)
static func count(k: String) -> int:
	if k.begins_with("ing:"):
		return int(GameState.pantry.get(k.trim_prefix("ing:"), 0))
	return MenuBookData.prime_count(k)


static func tex(k: String) -> Texture2D:
	if k.begins_with("ing:"):
		var f := k.trim_prefix("ing:")
		return Icons.ui("star") if f == "star" else LarderData.icon(f)
	return MenuBookData.prime_tex(k)


func refresh() -> void:
	for r in _slots:
		var n := count(r)
		_slots[r].text = str(n)
		var slot := _slots[r].get_parent() as Control
		slot.modulate.a = 1.0 if n > 0 else 0.4
		if String(r).begins_with("ing:"):
			slot.visible = n > 0
	if _ibox:
		var any := false
		for c in _ibox.get_children():
			any = any or (c as Control).visible
		_ibox.visible = any


## Nhặt được: hình bay từ `from` (toạ độ màn hình) vào ô, ô nảy lên và nháy sáng. level_up: nháy vàng lâu hơn.
func pickup_fx(role_key: String, from: Vector2, level_up := false) -> void:
	if not _icons.has(role_key):
		return
	var slot: Control = _icons[role_key].get_parent()
	var fly := Icons.rect(tex(role_key), 40)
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

	func _ready() -> void:
		mouse_entered.connect(func(): _pop(1.1))
		mouse_exited.connect(func(): _pop(1.0))

	func _pop(k: float) -> void:
		pivot_offset = size * 0.5
		create_tween().tween_property(self, "scale", Vector2.ONE * k, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _get_drag_data(_at: Vector2) -> Variant:
		if bag.count(role_key) <= 0:
			return null
		var pv := Icons.rect(bag.tex(role_key), 40)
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
