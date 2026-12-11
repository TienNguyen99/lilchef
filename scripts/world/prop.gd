@tool
class_name Prop
extends Node3D
## Đồ trang trí đứng trên đất: kéo thả trong editor, chọn ảnh là xong.
## Ảnh pixel ở mật độ 0.036, billboard xoay quanh chân (GroundSprite); bóng do SpriteShadows gắn.

@export var art: Texture2D:
	set(v):
		art = v
		_apply()
## đung đưa theo gió (0 = đứng yên; sậy, hoa ~0.5)
@export var sway := 0.0
@export var flip := false:
	set(v):
		flip = v
		_apply()
## Khối lát (sprite stack, tools/build_stacks.py): có thì thay ảnh phẳng bằng khối 3D
@export var stack: Texture2D:
	set(v):
		stack = v
		_apply()
@export var slices := 1:
	set(v):
		slices = v
		_apply()
## Xoay khối quanh trục đứng (độ): ghế quay về nồi, biển chỉ đúng hướng
@export var yaw := 0.0:
	set(v):
		yaw = v
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	var s := get_node_or_null("Art") as Sprite3D
	if s == null:
		s = Sprite3D.new()
		s.name = "Art"
		s.set_meta(&"sway", sway)
		add_child(s)
	if art:
		GroundSprite.apply(s, art, flip)
	var vs := get_node_or_null("Stack") as VoxelStack
	s.visible = stack == null
	if stack == null:
		if vs:
			vs.queue_free()
		return
	if vs == null:
		vs = VoxelStack.new()
		vs.name = "Stack"
		add_child(vs)
	vs.slices = slices
	vs.strip = stack
	vs.rotation_degrees.y = yaw
