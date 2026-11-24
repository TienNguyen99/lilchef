@tool
class_name GrassField
extends Node3D
## Thảm cỏ lắc theo gió: rải ngẫu nhiên hàng trăm ngọn cỏ trong một vùng chữ nhật.
## Đổi vùng / mật độ / hạt giống trong Inspector là thấy ngay trong editor.
## Cỏ được tạo lại mỗi lần mở scene (không lưu vào file), nên file scene vẫn nhẹ.

## Vùng mọc cỏ (x, z, rộng, sâu) tính theo toạ độ của node này
@export var area := Rect2(-16, -11.5, 32, 22):
	set(v):
		area = v
		_rebuild()
## Số bụi cỏ (mỗi bụi 3 ngọn)
@export_range(0, 4000) var count := 700:
	set(v):
		count = v
		_rebuild()
@export var random_seed := 1:
	set(v):
		random_seed = v
		_rebuild()
## Các vùng KHÔNG mọc cỏ (quảng trường, đường đi, nền nhà...)
@export var avoid: Array[Rect2] = []:
	set(v):
		avoid = v
		_rebuild()
@export var material: Material:
	set(v):
		material = v
		_rebuild()

var _mmi: MultiMeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _mmi == null:
		_mmi = MultiMeshInstance3D.new()
		_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mmi)   # không đặt owner: không lưu vào scene
	var blade := PrismMesh.new()
	blade.size = Vector3(0.2, 0.6, 0.02)
	blade.left_to_right = 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var xs: Array[Transform3D] = []
	var tries := 0
	while xs.size() < count * 3 and tries < count * 4:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var bad := false
		for r in avoid:
			if r.has_point(p):
				bad = true
				break
		if bad:
			continue
		for k in 3:
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
			xs.append(Transform3D(b, Vector3(p.x + rng.randf_range(-0.15, 0.15), 0.28, p.y + rng.randf_range(-0.15, 0.15))))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	_mmi.multimesh = mm
	_mmi.material_override = material
