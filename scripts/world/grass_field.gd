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
## bản đồ pixel (tools/gen_village_map.py): có thì cỏ chỉ mọc ở chấm cỏ / cỏ cao (holes bỏ qua)
@export var map: Texture2D
@export var map_origin := Vector2(-20, -14)
@export var map_cell := 0.5
@export var regen := false:
	set(v):
		_build()


func _ready() -> void:
	if Engine.is_editor_hint():
		if multimesh == null or multimesh.instance_count != count:
			_build()
	else:
		# chờ mọi Sprite3D (đồ trang trí, cây, nhà) vào cây cảnh rồi mới rải, để chừa chân chúng
		_build.call_deferred()


var _map_img: Image
## Chân các sprite đứng: không mọc cỏ ngay trước chân (phía camera), kẻo lá cỏ che lên thân sprite.
## Băm theo ô 1 m cho nhanh: ô -> danh sách Rect2 (x, z theo toạ độ cục bộ của cỏ).
var _clear := {}
@export var foot_front := 0.2   # chừa phía camera (+z)
@export var foot_back := 0.65   # sprite ngả về sau theo góc camera: lá cỏ sau chân xuyên lên thân


func _collect_feet() -> void:
	_clear.clear()
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	for n in get_tree().current_scene.find_children("*", "SpriteBase3D", true, false):
		var s := n as SpriteBase3D
		if s.axis != Vector3.AXIS_Z or not s.is_visible_in_tree():
			continue   # sprite nằm phẳng (cá, lá sen) thì kệ
		var w := s.get_item_rect().size.x * s.pixel_size * s.global_basis.get_scale().x
		if w < 0.15:
			continue
		var c := Vector2(s.global_position.x - position.x, s.global_position.z - position.z)
		var r := Rect2(c.x - w * 0.45, c.y - foot_back, w * 0.9, foot_back + foot_front)
		for gx in range(floori(r.position.x), floori(r.end.x) + 1):
			for gz in range(floori(r.position.y), floori(r.end.y) + 1):
				var k := Vector2i(gx, gz)
				if not _clear.has(k):
					_clear[k] = []
				_clear[k].append(r)


func _at_foot(p: Vector2) -> bool:
	for r in _clear.get(Vector2i(floori(p.x), floori(p.y)), []):
		if r.has_point(p):
			return true
	return false


func _in_hole(p: Vector2) -> bool:
	if map:
		if _map_img == null:
			_map_img = map.get_image()
			if _map_img.is_compressed():
				_map_img.decompress()
		var c := Vector2i(((p + global_position_xz()) - map_origin) / map_cell)
		if c.x < 0 or c.y < 0 or c.x >= _map_img.get_width() or c.y >= _map_img.get_height():
			return false
		var k := _map_img.get_pixel(c.x, c.y)
		# cỏ (63c74d) / cỏ cao (3e8948) / hoa (f6757a)
		for ok in [Color8(99, 199, 77), Color8(62, 137, 72), Color8(246, 117, 122)]:
			if k.is_equal_approx(ok) or (Vector3(k.r, k.g, k.b) - Vector3(ok.r, ok.g, ok.b)).length() < 0.03:
				return false
		return true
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
	q.size = Vector2(16, 16) * 0.036
	q.center_offset = Vector3(0, 8 * 0.036, 0)
	mm.mesh = q
	var pts: Array[Transform3D] = []
	var tries := 0
	_collect_feet()
	while pts.size() < count and tries < count * 4:
		tries += 1
		var p := Vector2(rng.randf_range(-area.x, area.x), rng.randf_range(-area.y, area.y)) * 0.5
		if _in_hole(p) or _at_foot(p):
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


func global_position_xz() -> Vector2:
	return Vector2(position.x, position.z)
