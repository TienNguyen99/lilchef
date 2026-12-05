@tool
extends Node3D
## Chỉ dùng cho scene xem trước: vệt chém tự lặp ngay trong editor,
## để vừa kéo node shader (bảng dưới) vừa thấy animation ở khung 3D, không cần bấm Animation.

@export var play_in_editor := true
@export_range(0.05, 1.0) var swing_time := 0.16
@export_range(0.0, 2.0) var pause_time := 0.35

var _t := 0.0


func _process(delta: float) -> void:
	if not play_in_editor:
		return
	var ap: AnimationPlayer = get_node_or_null("AnimationPlayer")
	if ap and ap.is_playing():
		return
	var arc: MeshInstance3D = get_node_or_null("Arc")
	if arc == null or not (arc.material_override is ShaderMaterial):
		return
	_t = fmod(_t + delta, swing_time + pause_time)
	var k := clampf(_t / swing_time, 0.0, 1.0)
	arc.material_override.set_shader_parameter("progress", 1.0 - (1.0 - k) * (1.0 - k))
