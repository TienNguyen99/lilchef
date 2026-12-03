@tool
class_name IconSlot
extends Button
## Ô có icon dùng chung (scenes/ui/icon_slot.tscn): icon luôn nằm giữa, chiếm `icon_ratio` cạnh ô,
## cách viền một lề cố định; số đếm (badge) nằm trong góc dưới phải, không đè lên viền.
## Kéo thả scene này vào bảng nào cũng được, chỉnh ở Inspector.

@export var tex: Texture2D:
	set(v):
		tex = v
		_apply()
@export var tint := Color(0.62, 0.7, 0.8):
	set(v):
		tint = v
		_apply()
@export var badge := "":
	set(v):
		badge = v
		_apply()
@export_range(24, 160) var slot_size := 64:
	set(v):
		slot_size = v
		_apply()
## Tỉ lệ cạnh icon so với cạnh ô (0.5 = icon bằng nửa ô)
@export_range(0.3, 0.9) var icon_ratio := 0.62:
	set(v):
		icon_ratio = v
		_apply()
## HUD v3: ô kim cương (svg viền sáng, ăn màu `tint`) thay cho ô vuông
@export var diamond := false:
	set(v):
		diamond = v
		_apply()
@export var dim := false:
	set(v):
		dim = v
		_apply()


## Kéo thả: ô có `drag_payload` (khác rỗng) thì kéo được; ô có `on_drop` thì nhận thả
## (`accept(data) -> bool` lọc dữ liệu nhận). Xem garden_ui: kéo hạt giống vào ô đất.
var drag_payload: Dictionary = {}
var accept: Callable
var on_drop: Callable


func _get_drag_data(_at: Vector2) -> Variant:
	if drag_payload.is_empty() or disabled:
		return null
	var pv := TextureRect.new()
	pv.texture = tex
	pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pv.size = Vector2(slot_size, slot_size) * 0.8
	pv.modulate = Color(1.2, 1.2, 1.2, 0.9)
	set_drag_preview(pv)
	return drag_payload


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	var ok: bool = on_drop.is_valid() and data is Dictionary and (not accept.is_valid() or bool(accept.call(data)))
	if ok and scale.x < 1.05:
		_pop(1.12, 0.08)
	return ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	_pop(1.0, 0.12)
	on_drop.call(data)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and not Engine.is_editor_hint():
		_pop(1.0, 0.1)


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_apply()
	if Engine.is_editor_hint():
		return
	Selector.follow(self)
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	button_down.connect(func(): _pop(0.92, 0.05))
	button_up.connect(func(): _pop(1.08 if is_hovered() else 1.0, 0.1))


## Rê chuột: ô phóng nhẹ 1.08 (không đẩy bố cục vì chỉ đổi scale quanh tâm)
func _hover(on: bool) -> void:
	if disabled:
		return
	_pop(1.08 if on else 1.0, 0.1)


func _pop(s: float, t: float) -> void:
	pivot_offset = size * 0.5
	create_tween().tween_property(self, "scale", Vector2.ONE * s, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply() -> void:
	if not is_inside_tree():
		return
	custom_minimum_size = Vector2(slot_size, slot_size)
	for st in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var c: Color = tint
		if st == &"hover":
			c = tint.lerp(Color.WHITE, 0.45)
		elif st == &"pressed":
			c = tint.lerp(Color.WHITE, 0.7)
		elif st == &"disabled":
			c = tint.darkened(0.5)
		if diamond:
			var sb := StyleBoxTexture.new()
			sb.texture = UISkin.v3_tex("diamond_tint")
			sb.modulate_color = c
			add_theme_stylebox_override(st, sb)
		else:
			add_theme_stylebox_override(st, UISkin.slot(c, 0))
	var ic: TextureRect = $Icon
	ic.texture = tex
	# icon vuông giữa ô: lề = (1 - tỉ lệ) / 2 cạnh ô
	var m := slot_size * (1.0 - icon_ratio) * 0.5
	ic.offset_left = m
	ic.offset_top = m
	ic.offset_right = -m
	ic.offset_bottom = -m
	ic.modulate = Color(1, 1, 1, 0.45) if dim else Color.WHITE
	var b: Label = $Badge
	b.text = badge
	b.visible = badge != ""
	b.add_theme_font_size_override(&"font_size", UISkin.fs(clampi(slot_size / 4, 12, 18)))
