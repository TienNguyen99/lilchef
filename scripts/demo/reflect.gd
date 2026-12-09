extends Node2D
## Gắn vào Sprite2D đứng trên mặt đất (gốc ở chân): tạo bản lật ngược trong ReflectionClip của hồ,
## đồng bộ ảnh / khung / lật mỗi khung hình. Ngoài hồ thì bị cắt, nên gắn cho mọi thứ gần bờ.

const MAT := preload("res://shaders/demo/water_reflection.gdshader")
@export var alpha := 0.65
var _src: Sprite2D
var _mirror: Sprite2D
var _clip: Node2D


func _ready() -> void:
	_src = get_parent() as Sprite2D
	_link.call_deferred()


func _link() -> void:
	_clip = get_tree().get_first_node_in_group(&"reflection_clip") as Node2D
	if _clip == null or _src == null:
		return
	_mirror = Sprite2D.new()
	var m := ShaderMaterial.new()
	m.shader = MAT
	m.set_shader_parameter(&"alpha", alpha)
	_mirror.material = m
	_mirror.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_clip.add_child(_mirror)


func _process(_d: float) -> void:
	if not is_instance_valid(_mirror):
		return
	_mirror.texture = _src.texture
	_mirror.hframes = _src.hframes
	_mirror.vframes = _src.vframes
	_mirror.frame = _src.frame
	_mirror.flip_h = _src.flip_h
	_mirror.centered = _src.centered
	_mirror.flip_v = true
	_mirror.offset = Vector2(_src.offset.x, -_src.offset.y)   # lật quanh chân: ảnh kéo xuống dưới
	_mirror.global_position = _src.global_position.round()
	_mirror.visible = _src.is_visible_in_tree()
