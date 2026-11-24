class_name FX
extends RefCounted
## Tạo nhanh các hiệu ứng: vệt chém, vụ nổ, tia sét, số sát thương, tia lửa.
## Tất cả đều là node Godot thật (MeshInstance3D + shader, GPUParticles3D, OmniLight3D, Label3D).

const SLASH_SHADER := preload("res://shaders/slash.gdshader")
const SHOCK_SHADER := preload("res://shaders/shockwave.gdshader")
const BOLT_SHADER := preload("res://shaders/lightning.gdshader")


static func _plane(size: Vector2, shader: Shader) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _flash_light(parent: Node, pos: Vector3, color: Color, energy: float, rng: float, time: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	l.global_position = pos + Vector3.UP * 0.8
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## Vệt chém hình cung. facing: hướng trên mặt phẳng XZ.
static func slash(parent: Node, pos: Vector3, facing: Vector3, radius := 1.6, reverse := false,
		color := Color(0.75, 0.92, 1.0)) -> void:
	var mi := _plane(Vector2(radius * 2.0, radius * 2.0), SLASH_SHADER)
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.35
	mi.rotation.y = atan2(-facing.z, facing.x)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("reverse", 1.0 if reverse else 0.0)
	mat.set_shader_parameter("color", color)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.22)
	tw.tween_callback(mi.queue_free)


## Vụ nổ: sóng xung kích + tia lửa + khói + đèn loé.
static func explosion(parent: Node, pos: Vector3, radius := 2.2,
		inner := Color(1.0, 0.85, 0.4), outer := Color(1.0, 0.25, 0.05)) -> void:
	var mi := _plane(Vector2(radius * 2.0, radius * 2.0), SHOCK_SHADER)
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.05
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("inner_color", inner)
	mat.set_shader_parameter("outer_color", outer)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.45) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)
	sparks(parent, pos + Vector3.UP * 0.5, outer.lerp(Color.WHITE, 0.3), 48, 7.0, 0.7)
	sparks(parent, pos + Vector3.UP * 0.6, Color(0.25, 0.22, 0.22), 18, 2.0, 1.2, true)
	_flash_light(parent, pos, outer.lerp(inner, 0.5), 12.0, radius * 3.0, 0.5)


## Hạt bắn tung toé (one-shot). smoke = hạt to, chậm, bay lên.
static var _spark_cache := {}


static func sparks(parent: Node, pos: Vector3, color: Color, amount := 16, speed := 5.0,
		lifetime := 0.5, smoke := false) -> void:
	var key := "%s|%s|%s|%s" % [color.to_html(), speed, smoke, lifetime]
	var p := GPUParticles3D.new()
	if _spark_cache.has(key):
		var c: Array = _spark_cache[key]
		p.amount = amount
		p.lifetime = lifetime
		p.one_shot = true
		p.explosiveness = 0.95
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.process_material = c[0]
		p.draw_pass_1 = c[1]
		parent.add_child(p)
		p.global_position = pos
		p.emitting = true
		# tự xoá theo giờ: tín hiệu "finished" đôi khi không phát ra (rò rỉ node)
		p.get_tree().create_timer(lifetime + 0.6).timeout.connect(p.queue_free)
		return
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.95
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, 1.5, 0) if smoke else Vector3(0, -9.0, 0)
	pm.damping_min = 2.0 if smoke else 0.5
	pm.damping_max = 4.0 if smoke else 1.5
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var curve := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	curve.curve = c
	pm.scale_curve = curve
	pm.color = color
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.35 if smoke else 0.08)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if smoke:
		# khói: chấm tròn mềm, mờ dần (không còn ô vuông xám)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = preload("res://assets/sprites/soft_dot.png")
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.45))
		g.set_color(1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
	else:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 4.0
	quad.material = m
	p.draw_pass_1 = quad
	_spark_cache[key] = [pm, quad]
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	# tự xoá theo giờ: tín hiệu "finished" đôi khi không phát ra (rò rỉ node)
	p.get_tree().create_timer(lifetime + 0.6).timeout.connect(p.queue_free)


## Hiệu ứng trúng đòn tại một con quái: tia lửa kim loại trắng nóng + hạt lửa cam (theo lượng lửa
## của kỹ thuật) + chớp sáng nhỏ. Chỉ gọi khi lưỡi dao thật sự trúng.
static func hit_burst(parent: Node, pos: Vector3, fire := 0.4, light := false) -> void:
	sparks(parent, pos, Color(1.0, 0.95, 0.75), 10, 7.0, 0.22)
	if fire > 0.05:
		sparks(parent, pos, Color(1.0, 0.5, 0.12), int(6.0 + 16.0 * fire), 4.0, 0.6)
	if light:
		_flash_light(parent, pos, Color(1.0, 0.7, 0.35), 2.5, 3.0, 0.12)


## Tia sét thật sự (gây sát thương do bên gọi xử lý).
static func lightning(parent: Node, from: Vector3, to: Vector3, duration := 0.3, width := 1.2) -> void:
	var mi := _bolt_mesh(parent, from, to, width)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("seed", randf() * 100.0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, duration)
	tw.tween_callback(mi.queue_free)
	_flash_light(parent, (from + to) * 0.5, Color(0.5, 0.8, 1.0), 10.0, from.distance_to(to) + 3.0, duration)
	sparks(parent, to, Color(0.6, 0.9, 1.0), 20, 6.0, 0.4)


## Vạch cảnh báo trước khi bắn sét. Trả về node để bên gọi cập nhật/xoá.
static func telegraph_line(parent: Node, from: Vector3, to: Vector3) -> MeshInstance3D:
	var mi := _bolt_mesh(parent, from, to, 0.8)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("telegraph", 1.0)
	mi.global_position.y = 0.04
	return mi


static func _bolt_mesh(parent: Node, from: Vector3, to: Vector3, width: float) -> MeshInstance3D:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var mi := _plane(Vector2(max(flat.length(), 0.1), width), BOLT_SHADER)
	parent.add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.rotation.y = atan2(-flat.z, flat.x)
	return mi


## Vòng cảnh báo trên đất (cho quả anh đào sắp nổ).
static func telegraph_ring(parent: Node, radius: float) -> MeshInstance3D:
	var mi := _plane(Vector2(radius * 2.0, radius * 2.0), SHOCK_SHADER)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("mode", 1.0)
	mat.set_shader_parameter("intensity", 2.5)
	parent.add_child(mi)
	mi.position = Vector3(0, 0.04, 0)
	return mi


## Số sát thương bay lên.
static func damage_number(parent: Node, pos: Vector3, text: String, color := Color.WHITE, big := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.012 if big else 0.009
	l.font_size = 48
	l.outline_size = 14
	l.modulate = color
	l.outline_modulate = Color(0.08, 0.04, 0.08)
	parent.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 1.4, 0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 0.6) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)
