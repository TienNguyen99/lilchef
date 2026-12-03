@tool
class_name GrassField
extends MultiMeshInstance3D
## Cỏ dày: rải lá cỏ ngẫu nhiên trong một hình chữ nhật, tránh các vùng trống (ao, nhà, đường).
## Bấm "regen" trong Inspector để rải lại. Hình lá cỏ và gió nằm ở shader grass_blade.

@export var area := Vector2(20, 14)
@export var count := 5000
@export var seed := 1
## vùng trống: Vector4(x, z, bán kính, 0) = tròn ; Vector4(x, z, nửa rộng, nửa sâu) với w > 0 = chữ nhật
@export var holes: Array[Vector4] = []
@export var regen := false:
	set(v):
		_build()


func _ready() -> void:
	if multimesh == null or multimesh.instance_count != count:
		_build()


func _in_hole(p: Vector2) -> bool:
	for h in holes:
		if h.w > 0.0:
			if absf(p.x - h.x) < h.z and absf(p.y - h.y) < h.w:
				return true
		elif p.distance_to(Vector2(h.x, h.y)) < h.z:
			return true
	return false


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(12, 16) * 0.036
	q.center_offset = Vector3(0, 8 * 0.036, 0)
	mm.mesh = q
	var pts: Array[Transform3D] = []
	var tries := 0
	while pts.size() < count and tries < count * 4:
		tries += 1
		var p := Vector2(rng.randf_range(-area.x, area.x), rng.randf_range(-area.y, area.y)) * 0.5
		if _in_hole(p):
			continue
		# thưa dần ra mép vùng
		var edge := maxf(absf(p.x) / (area.x * 0.5), absf(p.y) / (area.y * 0.5))
		if rng.randf() < smoothstep(0.6, 1.0, edge):
			continue
		var s := rng.randf_range(0.45, 1.0) if rng.randf() < 0.6 else rng.randf_range(1.0, 1.35)
		pts.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(p.x, 0, p.y)))
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, pts[i])
	multimesh = mm
