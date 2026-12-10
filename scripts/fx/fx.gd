class_name FX
extends RefCounted
## Tạo nhanh các hiệu ứng: vệt chém, vụ nổ, tia sét, số sát thương, tia lửa.
## Tất cả đều là node Godot thật (MeshInstance3D + shader, GPUParticles3D, OmniLight3D, Label3D).

## Vệt chém mặt đất: chỉnh màu/độ cong/độ sáng trong Inspector khi mở file này.
const SLASH_MAT := preload("res://assets/fx/materials/slash_ground.tres")
const GLOW_TEX := preload("res://assets/fx/particles/fx_glow.png")
const STAR_TEX := preload("res://assets/fx/particles/fx_star.png")
const STAR_SHADER := preload("res://shaders/ui/impact_star.gdshader")
const FLIP_SHADER := preload("res://shaders/ui/vfx_flip.gdshader")
## Hiệu ứng pixel vẽ bằng PixelLab vfx_workbench (assets/fx/sprites): [rộng, cao, số khung, fps, tâm]
const VFX := {
	"boom": [96, 96, 10, 14, Vector2(0.5, 0.5)],
	"hit": [64, 64, 5, 16, Vector2(0.5, 0.5)],
	"crit": [66, 69, 7, 16, Vector2(0.53, 0.435)],
	"slam": [63, 94, 14, 16, Vector2(0.127, 0.84)],
	"flambe": [80, 78, 11, 14, Vector2(0.487, 0.5)],
	# tự viết bằng engine PXFX (tools/vfx: fx/lc-*.js -> node tools/vfx/export.mjs -> assets/fx/gen), dán lại các dòng nó in ra
	"chunk_shatter": [112, 74, 23, 20, Vector2(0.429, 0.583)],
	"crit_star": [136, 104, 17, 20, Vector2(0.500, 0.674)],
	"frost_spikes": [102, 91, 27, 20, Vector2(0.559, 0.672)],
	"knife_spark": [45, 49, 11, 20, Vector2(0.422, 0.839)],
	"steam_poof": [70, 79, 17, 20, Vector2(0.629, 0.812)],
}
const VFX_TEX := {
	"boom": preload("res://assets/fx/sprites/boom.png"),
	"hit": preload("res://assets/fx/sprites/hit.png"),
	"crit": preload("res://assets/fx/sprites/crit.png"),
	"slam": preload("res://assets/fx/sprites/slam.png"),
	"flambe": preload("res://assets/fx/sprites/flambe.png"),
	"knife_spark": preload("res://assets/fx/gen/knife_spark.png"),
	"crit_star": preload("res://assets/fx/gen/crit_star.png"),
	"steam_poof": preload("res://assets/fx/gen/steam_poof.png"),
	"chunk_shatter": preload("res://assets/fx/gen/chunk_shatter.png"),
	"frost_spikes": preload("res://assets/fx/gen/frost_spikes.png"),
}
static var _crit_frame := -1
static var _crit_n := 0
const PX_M := 0.036   # 1 px hiệu ứng = 1 px sprite


## Hiệu ứng tự viết (tools/vfx) đúng cỡ pixel gốc; mirror = lật ngang (đánh từ phải sang).
static func px(parent: Node, name: String, pos: Vector3, mirror := false, glow := 1.2, speed := 1.0) -> MeshInstance3D:
	var mi := flip(parent, name, pos, float(VFX[name][0]) * PX_M, Color.WHITE, 0.0, Vector3.ZERO, speed, false, glow)
	if mirror:
		(mi.material_override as ShaderMaterial).set_shader_parameter(&"flip_h", 1.0)
		var qm := mi.mesh as QuadMesh
		qm.center_offset.x = -qm.center_offset.x
	return mi
const SHOCK_SHADER := preload("res://shaders/shockwave.gdshader")
const BOLT_SHADER := preload("res://shaders/lightning.gdshader")


## Cảnh hiệu ứng trong scenes/fx/ (hạt + AnimationPlayer tự chạy rồi tự xoá; xem tools/gen_fx_scenes.py).
## dir: hướng "trước mặt" (-Z của cảnh). tint: nhân màu hạt (vd. màu loại quái).
static func play(parent: Node, fx_name: String, pos: Vector3, dir := Vector3.ZERO, tint := Color.WHITE) -> Node3D:
	var ps: PackedScene = load("res://scenes/fx/%s.tscn" % fx_name)   # ResourceLoader tự giữ bộ nhớ đệm
	var n: Node3D = ps.instantiate()
	parent.add_child(n)
	n.global_position = pos
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() > 0.0001:
		n.global_basis = Basis.looking_at(d.normalized())
	for c in n.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).set_instance_shader_parameter(&"seed", randf() * 50.0)   # mỗi lần một hình méo khác
	if tint != Color.WHITE:
		for c in n.find_children("*", "GPUParticles3D", true, false):
			var pm: ParticleProcessMaterial = (c as GPUParticles3D).process_material.duplicate()
			pm.color = tint
			c.process_material = pm
		for c in n.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).set_instance_shader_parameter(&"tint", tint)
	return n


## Vệt thẳng từ from tới to (dao bay, xiên ném, tiêu, bát lăn...): ô pixel nhân màu tint.
## Không dùng tia sét cho thứ không phải sét.
static func streak(parent: Node, from: Vector3, to: Vector3, tint := Color.WHITE) -> void:
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if d.length() < 0.05:
		return
	var n := play(parent, "line_streak", Vector3(from.x, from.y - 0.5, from.z), d, tint)
	n.scale = Vector3(1.0, 1.0, d.length() / 4.0)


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
	if _lights_alive >= MAX_LIGHTS:
		return
	_lights_alive += 1
	parent.get_tree().create_timer(time).timeout.connect(func(): _lights_alive -= 1)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)
	l.global_position = pos + Vector3.UP * 0.8
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## Chạy một hiệu ứng pixel PixelLab. size: chiều rộng (m). ground = nằm trên mặt đất theo hướng facing
## (thay vì luôn quay về camera). tint_amount > 0 nhuộm theo vị. speed > 1 chạy nhanh hơn.
static func flip(parent: Node, name: String, pos: Vector3, size := 2.0, tint := Color.WHITE, tint_amount := 0.0,
		facing := Vector3.ZERO, speed := 1.0, flip_v := false, glow := 1.3) -> MeshInstance3D:
	var d: Array = VFX[name]
	var w := float(d[0])
	var h := float(d[1])
	var pv: Vector2 = d[4]
	var mi := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = FLIP_SHADER
	mat.set_shader_parameter(&"sheet", VFX_TEX[name])
	mat.set_shader_parameter(&"frames", float(d[2]))
	mat.set_shader_parameter(&"texels", Vector2(w, h))
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"tint_amount", tint_amount)
	mat.set_shader_parameter(&"glow", glow)
	mat.set_shader_parameter(&"flip_v", 1.0 if flip_v else 0.0)
	var sz := Vector2(size, size * h / w)
	if facing != Vector3.ZERO:
		var pm := PlaneMesh.new()
		pm.size = sz
		pm.center_offset = Vector3((0.5 - pv.x) * sz.x, 0, (0.5 - pv.y) * sz.y)
		mi.mesh = pm
		mat.set_shader_parameter(&"billboard", 0.0)
	else:
		var qm := QuadMesh.new()
		qm.size = sz
		qm.center_offset = Vector3((0.5 - pv.x) * sz.x, (pv.y - 0.5) * sz.y, 0)
		mi.mesh = qm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	if facing != Vector3.ZERO:
		mi.rotation.y = atan2(-facing.z, facing.x)
	var tw := mi.create_tween()
	tw.tween_method(func(x): mat.set_shader_parameter(&"t", x), 0.0, 1.0, float(d[2]) / float(d[3]) / speed)
	tw.tween_callback(mi.queue_free)
	return mi


## Vệt chém hình cung. facing: hướng trên mặt phẳng XZ.
static func slash(parent: Node, pos: Vector3, facing: Vector3, radius := 1.6, reverse := false,
		color := Color(0.75, 0.92, 1.0)) -> void:
	# màu vệt chém lấy từ slash_ground.tres (màu đòn không nhuộm vệt chém)
	var mi := _plane(Vector2(radius * 2.0, radius * 2.0), null)
	mi.material_override = SLASH_MAT.duplicate()
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.35
	mi.rotation.y = atan2(-facing.z, facing.x)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("reverse", 1.0 if reverse else 0.0)
	var tw := mi.create_tween()
	# lực: quét nhanh hơn, giật mạnh lúc đầu rồi chậm lại (ease out)
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.16) 			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)


## Vụ nổ: sóng xung kích + tia lửa + khói + đèn loé.
static var _boom_ms := 0
static var _boom_n := 0
## Tối đa 3 vụ nổ lớn mỗi 0.2 s; quá thì chỉ còn tia lửa nhỏ (cả bầy nổ cùng lúc không phủ kín màn hình).
static func explosion(parent: Node, pos: Vector3, radius := 2.2,
		inner := Color(1.0, 0.85, 0.4), outer := Color(1.0, 0.25, 0.05)) -> void:
	var now := Time.get_ticks_msec()
	if now - _boom_ms > 200:
		_boom_ms = now
		_boom_n = 0
	_boom_n += 1
	if _boom_n > 3:
		sparks(parent, pos + Vector3.UP * 0.5, outer.lerp(Color.WHITE, 0.3), 6, 5.0, 0.35)
		return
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
	flip(parent, "boom", pos + Vector3.UP * 0.6, radius * 2.4, outer, 0.0 if outer.r > 0.8 and outer.g < 0.5 else 0.6)
	sparks(parent, pos + Vector3.UP * 0.5, outer.lerp(Color.WHITE, 0.3), 24, 7.0, 0.5)
	if radius >= 2.4:
		sparks(parent, pos + Vector3.UP * 0.6, Color(0.25, 0.22, 0.22), 10, 2.0, 0.8, true)
	_flash_light(parent, pos, outer.lerp(inner, 0.5), 6.0, radius * 2.0, 0.3)
	if parent.is_inside_tree():
		Sfx.play(&"boom" if radius >= 2.4 else &"pop", -4.0)


## Nổ kiểu bom: vụ nổ + khói đen cuộn bốc lên + mặt đất nám đen vài giây.
## Hình khói / vết nám chỉnh trong scenes/fx/cherry_bomb_fx.tscn.
const BOMB_SCENE := preload("res://scenes/fx/cherry_bomb_fx.tscn")


static func bomb(parent: Node, pos: Vector3, radius := 1.6,
		inner := Color(1.0, 0.85, 0.45), outer := Color(1.0, 0.3, 0.08)) -> void:
	explosion(parent, pos, radius, inner, outer)
	if not parent.is_inside_tree():
		return
	var fx: CherryBombFX = BOMB_SCENE.instantiate()
	fx.radius = radius
	parent.add_child(fx)
	fx.global_position = Vector3(pos.x, 0.0, pos.z)
	debris(parent, pos, int(clampf(radius * 3.0, 4.0, 10.0)), radius)


const PICKUP_SHADER := preload("res://shaders/pickup_outline.gdshader")


## Đồ rơi dưới đất: gắn shader viền trắng (billboard, tự sáng). tint: nhuộm màu (vàng cho đồ Hoàng Kim).
static func pickup_look(sp: Sprite3D, tint := Color.WHITE) -> void:
	var m := ShaderMaterial.new()
	m.shader = PICKUP_SHADER
	m.set_shader_parameter(&"sprite_texture", sp.texture)
	m.set_shader_parameter(&"tex_size", sp.texture.get_size() if sp.texture else Vector2(32, 32))
	m.set_shader_parameter(&"tint", tint)
	sp.material_override = m
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.add_to_group(&"no_sprite_shadow")


## Độ cao nảy lúc rơi ra: tung lên rồi nảy 2 lần nhỏ dần (giây t kể từ lúc rơi). 0 khi đã nằm yên.
static func drop_bounce(t: float) -> float:
	if t >= 1.1:
		return 0.0
	return absf(sin(t * PI * 2.6)) * 1.2 * exp(-3.2 * t)


## Hạt bắn tung toé (one-shot). smoke = hạt to, chậm, bay lên.
static var _spark_cache := {}
## Giới hạn khói/đèn loé đang tồn tại cùng lúc: chuỗi đòn liên tục không được phủ kín màn hình
const MAX_SMOKE := 4
const MAX_LIGHTS := 3
static var _smoke_alive := 0
static var _lights_alive := 0


static func sparks(parent: Node, pos: Vector3, color: Color, amount := 16, speed := 5.0,
		lifetime := 0.5, smoke := false, size := 0.0) -> void:
	if smoke:
		if _smoke_alive >= MAX_SMOKE:
			return
		_smoke_alive += 1
		amount = mini(amount, 10)
		lifetime = minf(lifetime, 0.55)
		parent.get_tree().create_timer(lifetime).timeout.connect(func(): _smoke_alive -= 1)
	var key := "%s|%s|%s|%s|%s" % [color.to_html(), speed, smoke, lifetime, size]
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
	pm.gravity = Vector3(0, 6.0, 0) if smoke else Vector3(0, -9.0, 0)  # khói vọt lên rồi tan nhanh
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
	quad.size = Vector2.ONE * (size if size > 0.0 else (0.35 if smoke else 0.08))
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if smoke:
		# khói: chấm tròn mềm, mờ dần (không còn ô vuông xám)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = preload("res://assets/fx/particles/soft_dot.png")
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.22))
		g.set_color(1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
	else:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = GLOW_TEX
		quad.size *= 2.2
		pm.color = Color.WHITE
		var g2 := Gradient.new()
		g2.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		g2.colors = PackedColorArray([Color(1, 1, 0.95, 1), Color(color, 1), Color(color.darkened(0.5), 0)])
		var gt2 := GradientTexture1D.new()
		gt2.gradient = g2
		pm.color_ramp = gt2
		pm.hue_variation_min = -0.03
		pm.hue_variation_max = 0.03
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
## Chém trúng một con: tia lửa kim loại trắng nóng + mảnh/nước theo chất liệu (quả đỏ, bắp vàng...)
const MAT_COL := {"fruit": Color(0.95, 0.12, 0.18), "veg": Color(1.0, 0.85, 0.3),
	"meat": Color(0.8, 0.12, 0.1), "wood": Color(0.62, 0.44, 0.26)}


## Tia sao loé tại chỗ trúng đòn (0.14 giây): các tia nhọn bung ra rồi tắt, cộng màu
static func impact_star(parent: Node, pos: Vector3, color := Color(1, 0.95, 0.75), size := 1.1, life := 0.14) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * size * 0.35   # user 2026-12-07: sao 4 cánh khi chém trúng to đùng -> nhỏ lại
	mi.mesh = qm
	var mat := ShaderMaterial.new()
	mat.shader = STAR_SHADER
	mat.set_shader_parameter(&"tint", color)
	mat.set_shader_parameter(&"rot", randf() * TAU)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.2
	var tw := mi.create_tween()
	tw.tween_method(func(x): mat.set_shader_parameter(&"t", x), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)


## Lấp lánh: vài ngôi sao 4 cánh loé lên quanh một điểm (nhặt đồ, chí mạng, phần thưởng)
static func sparkle(parent: Node, pos: Vector3, color := Color(1, 0.9, 0.5), amount := 8, radius := 0.6) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.7
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	pm.scale_max = 0.8
	pm.angle_min = -45.0
	pm.angle_max = 45.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.25, 1))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	pm.color = color
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.2   # sao lấp lánh nhỏ xíu (user 2026-12-07: hạt sao quá to)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = STAR_TEX
	q.material = m
	p.draw_pass_1 = q
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(1.4).timeout.connect(p.queue_free)


## Hạt bay lơ lửng khắp sân theo vùng (than hồng, tuyết, bong bóng, phấn sáng). Trả về node để xoá.
## kind: "ember" (bay lên, lập loè), "snow" (rơi chậm, lắc), "bubble" (nổi lên), "mote" (trôi + sao)
static func ambient(parent: Node, kind: String, color: Color, half := Vector2(16, 12)) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 90 if kind != "snow" else 160
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-half.x, -2, -half.y), Vector3(half.x * 2, 12, half.y * 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(half.x, 0.3 if kind != "snow" else 0.5, half.y)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_noise_speed = Vector3(0.2, 0.1, 0.2)
	match kind:
		"snow":
			pm.direction = Vector3.DOWN
			pm.initial_velocity_min = 0.4
			pm.initial_velocity_max = 0.9
			pm.gravity = Vector3(0, -0.3, 0)
			p.position.y = 7.0
		"bubble":
			pm.direction = Vector3.UP
			pm.initial_velocity_min = 0.5
			pm.initial_velocity_max = 1.1
			pm.gravity = Vector3(0, 0.15, 0)
		_:
			pm.direction = Vector3.UP
			pm.initial_velocity_min = 0.3
			pm.initial_velocity_max = 0.9
			pm.gravity = Vector3(0, 0.25, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.15, 1))
	c.add_point(Vector2(0.8, 0.8))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	# lập loè: màu dao động theo đời hạt
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 1.0])
	var hot := color.lightened(0.15) if kind != "snow" else Color(0.75, 0.82, 0.95)
	g.colors = PackedColorArray([Color(hot, 0), Color(hot, 1), Color(color, 0.55), Color(hot, 1), Color(color, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.16 if kind == "ember" else (0.2 if kind == "snow" else 0.24))
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if kind != "snow" else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = STAR_TEX if kind == "mote" else GLOW_TEX
	q.material = m
	p.draw_pass_1 = q
	parent.add_child(p)
	p.emitting = true
	return p


static func material_hit(parent: Node, pos: Vector3, mat: String, heavy := false) -> void:
	impact_star(parent, pos, Color(1, 0.95, 0.8), 1.5 if heavy else 1.0)
	# tia trắng mảnh toả ra + vụn pixel theo chất liệu (trước: 2 chùm cầu sáng mờ, nhìn bệt)
	play(parent, "hit_streaks", pos)
	play(parent, "hit_chips_" + (mat if mat in ["fruit", "veg", "beast"] else "veg"), pos)
	if heavy:
		play(parent, "hit_streaks", pos)
		var fr := Engine.get_process_frames()
		if fr != _crit_frame:
			_crit_frame = fr
			_crit_n = 0
		_crit_n += 1
		if _crit_n <= 2:   # tối đa 2 sao chí mạng mỗi khung hình, cả bầy trúng cùng lúc không thành rừng vòng
			px(parent, "crit_star", pos, randf() < 0.5, 1.3)


static func hit_burst(parent: Node, pos: Vector3, fire := 0.4, light := false) -> void:
	impact_star(parent, pos, Color(1, 0.85, 0.55) if fire > 0.05 else Color(1, 0.95, 0.8), 1.2)
	px(parent, "knife_spark", pos, randf() < 0.5, 1.3, 1.3)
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
	# sét theo bảng màu: lõi trắng, viền vàng (màu vị Sét), bám lưới pixel
	mat.set_shader_parameter("core_color", Color(1, 1, 1))
	mat.set_shader_parameter("glow_color", Color(0.996, 0.906, 0.380))
	mat.set_shader_parameter("intensity", 1.6)
	mat.set_shader_parameter("px_m", 0.036)
	_flash_light(parent, (from + to) * 0.5, Color(1.0, 0.9, 0.5), 6.0, from.distance_to(to) + 3.0, duration)
	play(parent, "zap_hit", Vector3(to.x, to.y - 0.6, to.z))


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
## Chữ nổi trên đầu (tên chiêu, CRACK, POUND...). Tắt: màn hình gọn, hiệu ứng tự nói.
const SHOW_TEXT := false
static func damage_number(parent: Node, pos: Vector3, text: String, color := Color.WHITE, big := false) -> void:
	if not SHOW_TEXT:
		return
	var l := Label3D.new()
	l.text = Icons.strip(text)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	# cùng font pixel với UI (Label3D không ăn theme nên phải gán tay); cỡ 40 = 4x lưới pixel cho nét
	var th := ThemeDB.get_project_theme()
	if th and th.default_font:
		l.font = th.default_font
	l.pixel_size = 0.0145 if big else 0.011
	l.font_size = 40
	l.outline_size = 12
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.modulate = color
	l.outline_modulate = Color(0.08, 0.04, 0.08)
	parent.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.15, 0.15), 1.4, 0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 0.6) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------------ cảnh báo + phá hoại
const TELEGRAPH_SHADER := preload("res://shaders/telegraph.gdshader")
const SCORCH_SHADER := preload("res://shaders/scorch.gdshader")
enum Tele { CIRCLE, DONUT, LINE, CONE }
static var _debris_mat: StandardMaterial3D
static var _scorch_n := 0
static var _debris_n := 0
const MAX_SCORCH := 28
const MAX_DEBRIS := 90
static var _debris_mesh: BoxMesh


## Cảnh báo kỹ năng quái trên mặt đất. Phần tô lan dần trong `duration` giây, kín thì chớp trắng
## rồi tắt. shape: Tele.CIRCLE / DONUT (size.x = đường kính) · LINE (size = dài × rộng, bắt đầu
## tại pos, chạy theo dir) · CONE (size.x = bán kính × 2, mở theo dir).
static func telegraph(parent: Node, shape: int, pos: Vector3, size: Vector2, dir := Vector2.RIGHT,
		duration := 1.0, inner := 0.45, half_angle := 0.6) -> MeshInstance3D:
	var mi := _plane(size, TELEGRAPH_SHADER)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("inner", inner)
	mat.set_shader_parameter("half_angle", half_angle)
	parent.add_child(mi)
	var d := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	mi.rotation.y = atan2(-d.y, d.x)
	var center := pos
	if shape == Tele.LINE:
		center = pos + Vector3(d.x, 0, d.y) * size.x * 0.5
	mi.global_position = Vector3(center.x, 0.035, center.z)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, duration)
	tw.tween_method(func(v: float): mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.18)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.15)
	tw.tween_callback(mi.queue_free)
	return mi


## Vết phá hoại: đất cháy sém + vết nứt phát sáng, nguội dần rồi tan biến sau `life` giây.
static func scorch(parent: Node, pos: Vector3, radius := 2.0, glow := Color(1.0, 0.45, 0.12),
		life := 5.0) -> void:
	if _scorch_n >= MAX_SCORCH:
		return
	_scorch_n += 1
	var mi := _plane(Vector2(radius * 2.0, radius * 2.0), SCORCH_SHADER)
	mi.tree_exited.connect(func(): _scorch_n -= 1)
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("glow", glow)
	mat.set_shader_parameter("seed", randf() * 100.0)
	mat.set_shader_parameter("cracks", float(randi_range(6, 10)))
	mat.set_shader_parameter("radius_m", radius)
	parent.add_child(mi)
	mi.rotation.y = randf() * TAU
	mi.global_position = Vector3(pos.x, 0.02 + randf() * 0.01, pos.z)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("heat", v), 1.0, 0.0, life * 0.55) \
			.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, life * 0.45)
	tw.tween_callback(mi.queue_free)


## Đất đá văng tung lên theo đường cong, rơi xuống nảy nhẹ rồi thu nhỏ biến mất.
static func debris(parent: Node, pos: Vector3, count := 8, spread := 2.5, col := Color(0.32, 0.24, 0.17)) -> void:
	if _debris_mesh == null:
		_debris_mesh = BoxMesh.new()
		_debris_mesh.size = Vector3(0.16, 0.12, 0.14)
		_debris_mat = StandardMaterial3D.new()
		_debris_mat.vertex_color_use_as_albedo = false
		_debris_mat.roughness = 1.0
	count = mini(count, MAX_DEBRIS - _debris_n)
	for k in count:
		_debris_n += 1
		var mi := MeshInstance3D.new()
		mi.tree_exited.connect(func(): _debris_n -= 1)
		mi.mesh = _debris_mesh
		var m := _debris_mat
		if not col.is_equal_approx(Color(0.32, 0.24, 0.17)):
			m = _debris_mat.duplicate()
			m.albedo_color = col
		else:
			m.albedo_color = col
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		var s := randf_range(0.6, 1.6)
		mi.scale = Vector3.ONE * s
		var a := randf() * TAU
		var dist := randf_range(0.4, 1.0) * spread
		var start := pos + Vector3(0, 0.2, 0)
		var end := pos + Vector3(cos(a) * dist, 0.06, sin(a) * dist)
		var h := randf_range(1.0, 2.4)
		var t := randf_range(0.45, 0.75)
		var spin := Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
		mi.global_position = start
		var tw := mi.create_tween()
		tw.tween_method(func(v: float):
			if not is_instance_valid(mi):
				return
			mi.global_position = start.lerp(end, v) + Vector3.UP * (4.0 * h * v * (1.0 - v))
			mi.rotation = spin * v, 0.0, 1.0, t)
		tw.tween_property(mi, "position:y", 0.14, 0.08).as_relative()
		tw.tween_property(mi, "position:y", -0.14, 0.1).as_relative()
		tw.tween_property(mi, "scale", Vector3.ZERO, 0.6).set_delay(randf_range(0.8, 1.6))
		tw.tween_callback(mi.queue_free)


## Đòn mạnh "phá hoại" mặt đất: nổ + vết nứt cháy + đất đá văng + rung màn hình.
static func ground_impact(parent: Node, pos: Vector3, radius := 2.2, glow := Color(1.0, 0.45, 0.12),
		shake := 0.4) -> void:
	scorch(parent, pos, radius * 0.95, glow, 5.5)
	flip(parent, "slam", pos + Vector3(-radius * 0.3, 0.1, 0), radius * 1.4, Color(0.8, 0.95, 1.0), 0.0, Vector3.ZERO, 1.3)
	debris(parent, pos, int(clamp(radius * 4.0, 5.0, 14.0)), radius * 1.1)
	sparks(parent, pos + Vector3.UP * 0.3, Color(0.42, 0.33, 0.24), 14, 3.0, 1.0, true)
	if shake > 0.0 and parent.is_inside_tree():
		parent.get_tree().call_group(&"camera_rig", &"shake", shake)
