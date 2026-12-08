class_name SlashFX
extends Node3D
## Hiệu ứng mỗi nhát chém của đầu bếp:
##  - vệt sáng lưỡi dao (dải mesh sinh mỗi khung hình + shader blade_trail)
##  - tia lửa kim loại và hạt lửa CHỈ văng ra tại chỗ trúng quái (FX.hit_burst)

## Chỉnh thông số trong Inspector: mở file này (độ sáng, màu đuôi thép).
const TRAIL_MAT := preload("res://assets/fx/materials/blade_trail.tres")
const MAX_POINTS := 24

var _trail_mi: MeshInstance3D
var _mesh := ImmediateMesh.new()
var _mat: ShaderMaterial
var _sparks: GPUParticles3D
var _embers: GPUParticles3D

# điểm của vệt: [mép trong, mép ngoài, thời điểm sinh]
var _points: Array = []
var _swinging := false
var _t := 0.0
var _dur := 0.12
var _center := Vector3.ZERO
var _a0 := 0.0
var _a1 := 0.0
var _radius := 1.5
var _fade := 0.0
var _clock := 0.0


func _ready() -> void:
	_trail_mi = MeshInstance3D.new()
	_trail_mi.top_level = true
	_trail_mi.mesh = _mesh
	_trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = TRAIL_MAT.duplicate()
	_hot_steel = _mat.get_shader_parameter("hot_color")
	_trail_mi.material_override = _mat
	add_child(_trail_mi)
	_trail_mi.global_transform = Transform3D.IDENTITY


func _make_emitter(amount: int, life: float, size: float, col: Color, vmin: float, vmax: float,
		grav: float, emission_energy: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 6, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = Vector3(0, grav, 0)
	pm.damping_min = 1.0
	pm.damping_max = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	pm.color = col
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(3.0, 3.0, 3.0) * emission_energy  # HDR để glow bắt sáng
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p


func _ember_ramp() -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
	g.set_color(1, Color(0.6, 0.08, 0.0, 0.0))
	g.add_point(0.35, Color(1.0, 0.5, 0.1, 1.0))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Bắt đầu một nhát chém. facing: hướng trên mặt đất; reverse: chém ngược chiều;
## fire: 0..1 lượng hạt lửa (kỹ thuật lửa như Áp Chảo, Flambé thì nhiều hơn).
func swing(center: Vector3, facing: Vector3, radius := 1.5, reverse := false,
		col := Color(0.75, 0.92, 1.0), fire := 0.4, arc_deg := 150.0) -> void:
	_center = center
	_radius = radius
	var base := atan2(facing.z, facing.x)
	var h := deg_to_rad(arc_deg) * 0.5
	_a0 = base + (h if reverse else -h)
	_a1 = base + (-h if reverse else h)
	_t = 0.0
	_dur = 0.11
	_swinging = true
	_fade = 1.0
	_points.clear()
	_mat.set_shader_parameter("color", col)
	# tia lửa / hạt lửa chỉ văng ra khi lưỡi dao TRÚNG quái (xem FX.hit_burst), chém hụt chỉ có vệt sáng
	set_fire(fire)


## Kỹ thuật lửa (Áp Chảo, Flambé, vị Cay): nhát đang chém văng nhiều hạt lửa hơn.
func set_fire(amount: float) -> void:
	_fire = clampf(amount, 0.0, 1.0)
	# đuôi vệt: chỉ đòn lửa mới đỏ cam; dao thường đuôi xanh thép (không có vệt lửa)
	_mat.set_shader_parameter("hot_color", HOT_FIRE if _fire >= 0.5 else _hot_steel)


const HOT_FIRE := Color(1.0, 0.55, 0.2)
var _hot_steel := Color(0.353, 0.412, 0.533)  # lấy từ blade_trail.tres


## Lượng hạt lửa của nhát đang chém (0..1), dùng khi trúng quái.
var _fire := 0.4
func fire_amount() -> float:
	return _fire


func _process(delta: float) -> void:
	_clock += delta
	if _swinging:
		_t += delta / _dur
		var k := clampf(_t, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)  # nhanh đầu, chậm cuối
		var ang := lerpf(_a0, _a1, e)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var tip := _center + dir * _radius + Vector3.UP * 0.75
		var inner := _center + dir * (_radius * 0.35) + Vector3.UP * 0.65
		_points.append([inner, tip, _clock])
		if _points.size() > MAX_POINTS:
			_points.pop_front()
		if _t >= 1.0:
			_swinging = false
	elif _fade > 0.0:
		_fade = maxf(0.0, _fade - delta * 6.0)
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _points.size() < 2 or _fade <= 0.0:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _points.size()
	for i in n:
		var age := 1.0 - float(i) / float(n - 1)   # điểm cuối mảng là mới nhất
		var pt: Array = _points[i]
		_mesh.surface_set_color(Color(1, 1, 1, _fade))
		_mesh.surface_set_uv(Vector2(age, 0.0))
		_mesh.surface_add_vertex(pt[0])
		_mesh.surface_set_color(Color(1, 1, 1, _fade))
		_mesh.surface_set_uv(Vector2(age, 1.0))
		_mesh.surface_add_vertex(pt[1])
	_mesh.surface_end()
