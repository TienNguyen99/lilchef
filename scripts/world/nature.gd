class_name Nature
extends RefCounted
## Dựng thiên nhiên dùng chung cho Làng và các vùng đất ngoài trời:
## cây, bụi, thảm cỏ đung đưa theo gió, khói bếp, đom đóm / phấn hoa.

const SWAY := preload("res://shaders/foliage_sway.gdshader")
const SOFT_DOT := preload("res://assets/sprites/soft_dot.png")

static var _mats := {}


## Vật liệu lá (dùng chung theo màu để không tạo vật liệu mới mỗi cây).
static func leaf_mat(top: Color, bottom: Color, h: float, sway := 0.12, emission := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s" % [top.to_html(), bottom.to_html(), h, sway, emission]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = SWAY
	m.set_shader_parameter("color_top", top)
	m.set_shader_parameter("color_bottom", bottom)
	m.set_shader_parameter("height", h)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("emission", emission)
	_mats[key] = m
	return m


static func bark_mat() -> StandardMaterial3D:
	if _mats.has("bark"):
		return _mats["bark"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.24, 0.15)
	m.roughness = 0.95
	_mats["bark"] = m
	return m


## Cây tròn tán lá (lá lắc theo gió). Trả về node gốc.
static func tree(parent: Node, at: Vector3, s := 1.0, top := Color(0.45, 0.68, 0.28),
		bottom := Color(0.16, 0.32, 0.14)) -> Node3D:
	var t := Node3D.new()
	t.position = at
	t.scale = Vector3.ONE * s
	t.rotation.y = randf() * TAU
	parent.add_child(t)
	var trunk := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.14
	cy.bottom_radius = 0.26
	cy.height = 1.7
	trunk.mesh = cy
	trunk.material_override = bark_mat()
	trunk.position.y = 0.85
	t.add_child(trunk)
	# tán lá: vài khối cầu chồng lên nhau, một mesh = một vật liệu lắc theo gió
	var mat := leaf_mat(top, bottom, 4.2, 0.16)
	for k in 4:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := 1.05 - k * 0.12
		sm.radius = r
		sm.height = r * 1.7
		sm.radial_segments = 10
		sm.rings = 6
		sp.mesh = sm
		sp.material_override = mat
		var off := Vector3(randf_range(-0.45, 0.45), 1.9 + k * 0.42, randf_range(-0.45, 0.45))
		sp.position = off
		t.add_child(sp)
	return t


## Bụi cây thấp.
static func bush(parent: Node, at: Vector3, s := 1.0) -> Node3D:
	var b := Node3D.new()
	b.position = at
	b.scale = Vector3.ONE * s
	parent.add_child(b)
	var mat := leaf_mat(Color(0.4, 0.62, 0.26), Color(0.14, 0.28, 0.12), 1.0, 0.07)
	for k in 3:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.45
		sm.height = 0.7
		sm.radial_segments = 8
		sm.rings = 5
		sp.mesh = sm
		sp.material_override = mat
		sp.position = Vector3(randf_range(-0.4, 0.4), 0.3, randf_range(-0.3, 0.3))
		b.add_child(sp)
	return b


## Thảm cỏ: một MultiMesh hàng trăm ngọn cỏ, lắc theo gió. avoid: các hình chữ nhật không mọc cỏ.
static func grass_field(parent: Node, area: Rect2, count: int, avoid: Array = []) -> MultiMeshInstance3D:
	var blade := PrismMesh.new()
	blade.size = Vector3(0.2, 0.6, 0.02)
	blade.left_to_right = 0.5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	var xs: Array[Transform3D] = []
	var tries := 0
	while xs.size() < count and tries < count * 4:
		tries += 1
		var p := Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		var bad := false
		for r in avoid:
			if (r as Rect2).has_point(p):
				bad = true
				break
		if bad:
			continue
		# mỗi bụi cỏ 3 ngọn xoay khác nhau
		for k in 3:
			var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.7, 1.3))
			xs.append(Transform3D(b, Vector3(p.x + randf_range(-0.15, 0.15), 0.28, p.y + randf_range(-0.15, 0.15))))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = leaf_mat(Color(0.6, 0.82, 0.34), Color(0.22, 0.38, 0.15), 0.6, 0.12)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Khói bốc lên liên tục (ống khói, lửa trại).
static func smoke(parent: Node, at: Vector3, s := 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 3.2
	p.preprocess = 3.0
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.35, 0.25, 0)  # gió đẩy khói nghiêng
	pm.scale_min = 0.8 * s
	pm.scale_max = 1.4 * s
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.82, 0.8, 0.5))
	g.set_color(1, Color(0.7, 0.7, 0.72, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = SOFT_DOT
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


## Đom đóm (đêm/hoàng hôn) hoặc phấn hoa (ban ngày) bay lơ lửng khắp vùng.
static func motes(parent: Node, area: Vector3, col: Color, amount := 60, glow := 3.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.visibility_aabb = AABB(-area, area * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = area
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3(0.05, 0.02, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_speed_random = 0.4
	var g := Gradient.new()
	var c0 := Color(col.r, col.g, col.b, 0.0)
	var c1 := Color(col.r, col.g, col.b, 1.0)
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([c0, c1, c1, c0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(glow, glow, glow)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p
