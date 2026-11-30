class_name SnowField
extends Node3D
## Mùa đông: tuyết phủ kín sân làng, tuyết rơi, người chơi đi tới đâu cày thành rãnh tới đó.
## Chỉ bật khi GameState.season() == "winter" (thử: chạy với  -- --season=winter).
## Rãnh lưu trong một ảnh nhỏ (mỗi ô ~0.22 m), shader snow_field.gdshader đọc để vẽ rãnh + gờ tuyết.

const SNOW_SHADER := preload("res://shaders/snow_field.gdshader")
const DOT := preload("res://assets/sprites/soft_dot.png")

## Vùng phủ tuyết (mét, mặt phẳng XZ)
@export var area := Rect2(-35, -25, 70, 50)
## Độ phân giải bản đồ rãnh (ô)
@export var trail_size := Vector2i(320, 228)
## Bán kính rãnh (mét)
@export var trail_radius := 0.42
## Ẩn các node này trong mùa đông (cỏ 3D, đom đóm...)
@export var hide_in_winter: Array[NodePath] = [^"../Grass", ^"../Fireflies"]

var _img: Image
var _tex: ImageTexture
var _dirty := false
var _upload_t := 0.0
var _last := {}
var _fall: GPUParticles3D


func _ready() -> void:
	var gs := get_node_or_null(^"/root/GameState")
	if gs == null or gs.season() != "winter":
		queue_free()
		return
	for p in hide_in_winter:
		var n := get_node_or_null(p) as Node3D
		if n:
			n.visible = false
	_img = Image.create(trail_size.x, trail_size.y, false, Image.FORMAT_R8)
	_tex = ImageTexture.create_from_image(_img)
	var mat := ShaderMaterial.new()
	mat.shader = SNOW_SHADER
	mat.set_shader_parameter("trail", _tex)
	mat.set_shader_parameter("area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	var plane := PlaneMesh.new()
	plane.size = area.size
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(area.get_center().x, 0.04, area.get_center().y)
	add_child(mi)
	_build_snowfall()
	# kiểm thử: vẽ sẵn một vệt đi vòng quanh sân (không cần người chơi)
	if "--snow-test" in OS.get_cmdline_user_args():
		var last := Vector2(4, 0)
		for i in range(1, 220):
			var a := i / 220.0 * TAU
			var p := Vector2(cos(a) * 4.0, sin(a * 2.0) * 2.5)
			_stamp(p)
			last = p
		_tex.update(_img)
		# rồi cho người chơi tự đi một đoạn để thử rãnh theo bước chân thật
		get_tree().create_timer(1.0).timeout.connect(func():
			Input.action_press(&"move_down")
			get_tree().create_timer(0.9).timeout.connect(func():
				Input.action_release(&"move_down")
				Input.action_press(&"move_left")
				get_tree().create_timer(0.9).timeout.connect(func(): Input.action_release(&"move_left"))))


func _build_snowfall() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 13)
	pm.direction = Vector3(0.3, -1, 0.1)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, -0.4, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = DOT
	mat.albedo_color = Color(1, 1, 1, 0.9)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	q.material = mat
	_fall = GPUParticles3D.new()
	_fall.amount = 420
	_fall.lifetime = 6.0
	_fall.preprocess = 6.0
	_fall.process_material = pm
	_fall.draw_pass_1 = q
	_fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fall.visibility_aabb = AABB(Vector3(-18, -8, -15), Vector3(36, 16, 30))
	_fall.position = Vector3(0, 7, 0)
	add_child(_fall)


func _process(delta: float) -> void:
	if _img == null:
		return
	for p in get_tree().get_nodes_in_group(&"player"):
		var n := p as Node3D
		if n == null:
			continue
		var at := Vector2(n.global_position.x, n.global_position.z)
		var prev: Vector2 = _last.get(n.get_instance_id(), at)
		# nối liền từ vị trí trước tới vị trí mới để rãnh không đứt quãng khi chạy nhanh
		var dist := prev.distance_to(at)
		if dist > 0.05:
			var steps := int(ceil(dist / (trail_radius * 0.5)))
			for i in range(1, steps + 1):
				_stamp(prev.lerp(at, float(i) / steps))
			_last[n.get_instance_id()] = at
			if n.get(&"is_local") != false:
				GameState.quest_event("snow_m", dist)
		elif not _last.has(n.get_instance_id()):
			_last[n.get_instance_id()] = at
	# tuyết rơi đi theo camera
	var rig := get_tree().get_first_node_in_group(&"camera_rig") as Node3D
	if rig and _fall:
		_fall.global_position = rig.global_position + Vector3(0, 7, 0)
	_upload_t -= delta
	if _dirty and _upload_t <= 0.0:
		_tex.update(_img)
		_dirty = false
		_upload_t = 1.0 / 20.0


func _stamp(w: Vector2) -> void:
	var cell := area.size / Vector2(trail_size)
	var c := (w - area.position) / cell
	var r := trail_radius / cell.x
	var ri := int(ceil(r)) + 1
	for y in range(int(c.y) - ri, int(c.y) + ri + 1):
		for x in range(int(c.x) - ri, int(c.x) + ri + 1):
			if x < 0 or y < 0 or x >= trail_size.x or y >= trail_size.y:
				continue
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			if d > 1.0:
				continue
			var v := clampf(1.15 - d, 0.0, 1.0)
			var old := _img.get_pixel(x, y).r
			if v > old:
				_img.set_pixel(x, y, Color(v, 0, 0))
				_dirty = true
