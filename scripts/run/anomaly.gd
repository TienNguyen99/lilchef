class_name Anomaly
extends Node3D
## Điểm lạ ẩn trong khu đã dọn: gần như vô hình, lại gần thì hiện rõ dần (truy tìm), chạm vào -> loé + Sự Kiện.
## Mảnh pha lê bay vòng quanh, xoay và nhấp nhô. floor_run tạo / kích hoạt / xoá.

var id := ""
var _mat: ShaderMaterial
var _shards: Array[MeshInstance3D] = []
var _t := 0.0
var reveal := 0.08


func _ready() -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 2.6)
	q.mesh = qm
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://assets/shaders/anomaly.gdshader")
	q.material_override = _mat
	q.position.y = 1.3
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	for i in 3:
		var s := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.16, 0.32, 0.16)
		s.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.8, 0.65, 1.0, 0.0)
		s.material_override = m
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		_shards.append(s)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter(&"reveal", reveal)
	for i in _shards.size():
		var s := _shards[i]
		var a := _t * 1.6 + i * TAU / 3.0
		s.position = Vector3(cos(a) * 1.0, 1.3 + sin(_t * 2.5 + i) * 0.35, sin(a) * 1.0)
		s.rotation = Vector3(_t * 2.0, _t * 3.0 + i, 0)
		(s.material_override as StandardMaterial3D).albedo_color.a = clampf(reveal * 1.4, 0.0, 0.9)


## Chạm vào: loé lên, phình ra rồi biến mất
func burst() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_method(func(x): _mat.set_shader_parameter(&"flare", x), 0.0, 2.0, 0.25)
	tw.tween_property(self, "scale", Vector3.ONE * 2.2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(self, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
