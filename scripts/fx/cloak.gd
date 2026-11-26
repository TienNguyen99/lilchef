extends MeshInstance3D
## Áo choàng bay bằng code: chuỗi điểm verlet treo ở vai, kéo về phía sau hướng nhìn,
## trễ theo quán tính khi di chuyển + sóng phấp phới như cờ chạy từ vai xuống gấu.
## Dải vải luôn quay mặt về camera nên đi 8 hướng đều thấy bay. Chỉnh trong player.tscn.

@export var anchor := Vector3(0, 0.78, -0.04)   ## điểm treo (vai), toạ độ của nhân vật
@export var segments := 7
@export var length := 0.95
@export var width_top := 0.34
@export var width_bottom := 0.58
@export var gravity := 9.0
@export var damping := 0.86
@export var back_pull := 5.5          ## lực kéo vải ra sau lưng (ngược hướng nhìn)
@export var drag_from_motion := 0.55  ## vải bị kéo ngược khi chạy
@export var wave_amp := 0.07
@export var wave_freq := 7.0
@export var wave_len := 0.9
@export var pixel_grid := 0.045       ## bằng pixel_size của sprite để vải vuông pixel

var _p: PackedVector3Array = []
var _q: PackedVector3Array = []
var _last_anchor := Vector3.ZERO
var _vel := Vector3.ZERO
var _t := 0.0
var _im := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reset()


func _reset() -> void:
	var a := _anchor_world()
	_last_anchor = a
	_p.resize(segments + 1)
	_q.resize(segments + 1)
	for i in segments + 1:
		_p[i] = a + Vector3.DOWN * (length * i / segments)
		_q[i] = _p[i]


func _anchor_world() -> Vector3:
	var host := get_parent() as Node3D
	return host.global_transform * anchor if host else global_position


func _back_dir() -> Vector3:
	var host := get_parent()
	var f: Vector3 = host.get("facing") if host and host.get("facing") != null else Vector3.RIGHT
	f.y = 0.0
	return -f.normalized() if f.length() > 0.01 else Vector3.BACK


func _physics_process(dt: float) -> void:
	if dt <= 0.0:
		return
	_t += dt
	var a := _anchor_world()
	if a.distance_to(_last_anchor) > 3.0:   # dịch chuyển tức thời (teleport/respawn)
		_reset()
		a = _anchor_world()
	_vel = _vel.lerp((a - _last_anchor) / dt, 0.3)
	_last_anchor = a
	var back := _back_dir()
	var flat_vel := Vector3(_vel.x, 0, _vel.z)
	var force := Vector3.DOWN * gravity + back * back_pull - flat_vel * drag_from_motion * 6.0
	var seg := length / segments
	_p[0] = a
	_q[0] = a
	for i in range(1, segments + 1):
		var cur := _p[i]
		var v := (cur - _q[i]) * damping
		_q[i] = cur
		_p[i] = cur + v + force * dt * dt
		if _p[i].y < 0.05:                 # không xuyên đất
			_p[i].y = 0.05
	for _it in 4:
		_p[0] = a
		for i in segments:
			var d := _p[i + 1] - _p[i]
			var l := d.length()
			if l > 0.0001:
				var corr := d * (1.0 - seg / l)
				if i == 0:
					_p[i + 1] -= corr
				else:
					_p[i] += corr * 0.5
					_p[i + 1] -= corr * 0.5
	_rebuild()


func _snap(v: Vector3) -> Vector3:
	return (v / pixel_grid).round() * pixel_grid if pixel_grid > 0.0 else v


func _rebuild() -> void:
	_im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	var to_cam := (cam.global_basis.z if cam else Vector3.BACK).normalized()
	var speed: float = clampf(Vector3(_vel.x, 0, _vel.z).length() / 6.0, 0.0, 1.0)
	var amp := wave_amp * (0.35 + speed * 1.4)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segments + 1:
		var k := float(i) / segments
		var dir := (_p[mini(i + 1, segments)] - _p[maxi(i - 1, 0)]).normalized()
		var side := dir.cross(to_cam)
		if side.length() < 0.01:
			side = Vector3.RIGHT
		side = side.normalized()
		var wave := sin(_t * wave_freq * (0.6 + speed) - k * TAU / wave_len) * amp * k
		var c := _p[i] + side * wave + to_cam * wave * 0.5
		var w := lerpf(width_top, width_bottom, k) * (1.0 + 0.12 * sin(_t * wave_freq * 0.7 - k * 4.0) * k)
		_im.surface_set_uv(Vector2(0, k))
		_im.surface_add_vertex(_snap(c - side * w * 0.5))
		_im.surface_set_uv(Vector2(1, k))
		_im.surface_add_vertex(_snap(c + side * w * 0.5))
	_im.surface_end()
