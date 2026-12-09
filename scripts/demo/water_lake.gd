@tool
extends Node2D
## Hồ của map demo: Bed (LakeShape: cát, nước trong, caustics, sóng, bọt) -> ReflectionClip (Polygon2D cắt theo hình hồ,
## chứa bóng phản chiếu do reflect.gd tạo) -> Glint (ánh nắng + vệt đèn trên mặt nước) + va chạm bờ.
## Chỉnh hình hồ ở Bed (radius / wobble / seed), mọi lớp khác tự theo.

@export var lamps: Array[NodePath] = []


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	var bed := $Bed as LakeShape
	var clip := $ReflectionClip as Polygon2D
	var glint := $Glint as ColorRect
	var pts: PackedVector2Array = bed.water_outline(96, 1.0)
	clip.polygon = pts
	clip.add_to_group(&"reflection_clip")
	glint.position = bed.position
	glint.size = bed.size
	var m := glint.material as ShaderMaterial
	m.set_shader_parameter(&"center", bed.size * 0.5)
	m.set_shader_parameter(&"radius", bed.radius)
	m.set_shader_parameter(&"wobble", bed.wobble)
	m.set_shader_parameter(&"seed", bed.seed)
	var lp := PackedVector2Array()
	for np in lamps:
		var l := get_node_or_null(np) as Node2D
		if l:
			lp.append(to_local(l.global_position) - bed.position)
	m.set_shader_parameter(&"lamp_count", lp.size())
	m.set_shader_parameter(&"lamps", lp)
	if Engine.is_editor_hint():
		return
	var body := get_node_or_null(^"Shore") as StaticBody2D
	if body == null:
		body = StaticBody2D.new()
		body.name = "Shore"
		add_child(body)
	var cp := CollisionPolygon2D.new()
	cp.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	var inner := bed.water_outline(64, 8.0)
	inner.append(inner[0])
	cp.polygon = inner
	body.add_child(cp)
