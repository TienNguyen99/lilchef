@tool
class_name LakeShape
extends ColorRect
## Hồ vẽ theo pixel (shaders/lake_shape.gdshader) trong cảnh nền TileMap. Chỉnh tâm / bán kính / độ lượn ở đây,
## kéo ColorRect để dời. TileGround hỏi water_outline() để dựng va chạm.

@export var radius := Vector2(280, 150):
	set(v):
		radius = v
		_sync()
@export_range(0.0, 0.3) var wobble := 0.08:
	set(v):
		wobble = v
		_sync()
@export var seed := 1.3:
	set(v):
		seed = v
		_sync()
@export var sand_px := 30.0:
	set(v):
		sand_px = v
		_sync()


func _ready() -> void:
	add_to_group(&"water_shape")
	item_rect_changed.connect(_sync)
	_sync()


func _sync() -> void:
	var m := material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter(&"center", size * 0.5)
	m.set_shader_parameter(&"radius", radius)
	m.set_shader_parameter(&"wobble", wobble)
	m.set_shader_parameter(&"seed", seed)
	m.set_shader_parameter(&"sand_px", sand_px)
	m.set_shader_parameter(&"grid_off", Vector2(posmod(int(position.x), 32), posmod(int(position.y), 32)))


## Bán kính mép theo hướng d (px), cùng công thức shader
func shape_r(d: Vector2) -> float:
	var a := atan2(d.y, d.x)
	var r := radius.x * radius.y / sqrt(pow(radius.y * cos(a), 2) + pow(radius.x * sin(a), 2))
	var w := 0.55 * sin(2.0 * a + seed) + 0.3 * sin(3.0 * a + 2.1 * seed) + 0.15 * sin(5.0 * a + 0.7 * seed)
	return r * (1.0 + wobble * w)


## Đường mép nước (px trong ảnh nền), lùi vào inset px để đứng sát bờ được
func water_outline(n := 48, inset := 10.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := position + size * 0.5
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * maxf(shape_r(d) - inset, 0.0))
	return pts
