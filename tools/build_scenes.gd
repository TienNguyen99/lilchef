extends Node
## Dựng toàn bộ scene + dữ liệu của Lilchef bằng API engine rồi lưu ra .tscn/.tres.
## Chạy lại an toàn (ghi đè). Lệnh:
##   Godot_console.exe --headless --path D:/lilchef res://tools/build_scenes.tscn
## Sau khi dựng, mở scene trong editor để chỉnh tiếp như bình thường.

const SPRITE_SHADER := "res://shaders/sprite_fx.gdshader"
const FLOOR_SHADER := "res://shaders/stone_floor.gdshader"
const S := "res://assets/sprites/"

const L_WORLD := 1
const L_PLAYER := 2
const L_ENEMY := 4
const L_PICKUP := 8


func _ready() -> void:
	for d in ["res://scenes", "res://scenes/player", "res://scenes/enemies", "res://scenes/world",
			"res://data", "res://data/ingredients", "res://data/recipes"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	build_data()
	save_scene(build_pickup(), "res://scenes/world/pickup.tscn")
	save_scene(build_player(), "res://scenes/player/player.tscn")
	save_scene(build_cherry(), "res://scenes/enemies/blast_cherry.tscn")
	save_scene(build_corn(), "res://scenes/enemies/lightning_corn.tscn")
	save_scene(build_pot(), "res://scenes/world/cooking_pot.tscn")
	save_scene(build_torch(), "res://scenes/world/torch.tscn")
	save_scene(build_main(), "res://scenes/main.tscn")
	save_scene(build_main(true), "res://scenes/horde_test.tscn")
	print("BUILD OK")
	get_tree().quit()


# =================================================================== helpers
func set_owner_rec(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		# không đi sâu vào scene được instance
		if c.scene_file_path == "":
			set_owner_rec(c, owner)


func save_scene(root: Node, path: String) -> void:
	set_owner_rec(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	assert(err == OK, "pack failed " + path)
	err = ResourceSaver.save(ps, path)
	print("saved ", path, " -> ", err)
	root.free()


func add(parent: Node, child: Node, name: String) -> Node:
	child.name = name
	parent.add_child(child)
	return child


func sprite_mat(tex: Texture2D, lit := 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SPRITE_SHADER)
	m.set_shader_parameter("sprite_texture", tex)
	m.set_shader_parameter("lit_amount", lit)
	return m


func make_sprite(tex_path: String, hf: int, vf: int, pixel_size: float, frame_h := 32) -> Sprite3D:
	var s := Sprite3D.new()
	var tex: Texture2D = load(tex_path)
	s.texture = tex
	s.hframes = hf
	s.vframes = vf
	s.pixel_size = pixel_size
	s.offset = Vector2(0, frame_h / 2.0)  # chân đặt ở gốc node
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.material_override = sprite_mat(tex)
	# sprite đổ bóng thật: trong shadow pass shader billboard quay về phía đèn
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return s


func shadow_decal(size: float) -> Decal:
	var d := Decal.new()
	d.texture_albedo = load(S + "blob_shadow.png")
	d.size = Vector3(size, 1.0, size)
	d.position = Vector3(0, 0.3, 0)
	d.albedo_mix = 0.7
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	return d


func body_shape(parent: Node, shape: Shape3D, pos := Vector3.ZERO) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.position = pos
	return add(parent, c, "CollisionShape3D")


## Animation chạy theo khung hình của Sprite3D. methods = [[time, "method", [args]], ...]
func frame_anim(sprite_path: String, frames: Array, ft: float, loop: bool, methods := []) -> Animation:
	var a := Animation.new()
	a.length = frames.size() * ft
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, NodePath(sprite_path + ":frame"))
	a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	a.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
	for i in frames.size():
		a.track_insert_key(t, i * ft, frames[i])
	if not methods.is_empty():
		var mt := a.add_track(Animation.TYPE_METHOD)
		a.track_set_path(mt, NodePath("."))
		for m in methods:
			a.track_insert_key(mt, m[0], {"method": StringName(m[1]), "args": m[2]})
	return a


func row(r: int, count: int, cols: int) -> Array:
	var out := []
	for i in count:
		out.append(r * cols + i)
	return out


func make_anim_player(parent: Node, anims: Dictionary) -> AnimationPlayer:
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	for k in anims:
		lib.add_animation(StringName(k), anims[k])
	ap.add_animation_library(&"", lib)
	return add(parent, ap, "AnimationPlayer")


func fire_particles(amount := 28, size := 0.22, height := 1.4) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.8
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = size * 0.6
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = height * 0.5
	pm.initial_velocity_max = height
	pm.gravity = Vector3(0, 0.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.6))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	g.set_color(1, Color(0.6, 0.05, 0.0, 0.0))
	g.add_point(0.35, Color(1.0, 0.55, 0.12, 1.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 1.0, 1.0)
	q.material = m
	p.draw_pass_1 = q
	return p


func rock_material(tint := Color(1, 1, 1), scale := 0.35) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.02
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var g := Gradient.new()
	g.set_color(0, Color(0.10, 0.09, 0.09) * tint)
	g.set_color(1, Color(0.52, 0.48, 0.44) * tint)
	g.add_point(0.45, Color(0.28, 0.26, 0.25) * tint)
	var alb := NoiseTexture2D.new()
	alb.width = 512
	alb.height = 512
	alb.seamless = true
	alb.noise = noise
	alb.color_ramp = g
	var nrm := NoiseTexture2D.new()
	nrm.width = 512
	nrm.height = 512
	nrm.seamless = true
	nrm.noise = noise
	nrm.as_normal_map = true
	nrm.bump_strength = 12.0
	var m := StandardMaterial3D.new()
	m.albedo_texture = alb
	m.normal_enabled = true
	m.normal_texture = nrm
	m.normal_scale = 1.4
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


# =================================================================== DATA
func build_data() -> void:
	var IG: Script = load("res://scripts/data/ingredient_data.gd")
	var RC: Script = load("res://scripts/data/recipe_data.gd")

	var c: Resource = IG.new()
	c.id = &"blast_cherry"
	c.display_name = "Blast Cherry"
	c.description = "Twin cherries from the Firework Cliffs. Its stem is a live fuse — the sweetness is only for those brave enough to cut it."
	c.icon = load(S + "icon_blast_cherry.png")
	c.danger_level = 3
	c.color = Color(1.0, 0.35, 0.35)
	c.prep_name = "Defuse the stem"
	c.prep_hint = "The fuse is sizzling! Cut the stem while the needle is in the green zone. Miss by a hair and it blows."
	c.prep_speed = 1.4
	c.prep_zone_size = 0.17
	c.prep_hits = 1
	c.fail_effect = &"explode"
	ResourceSaver.save(c, "res://data/ingredients/blast_cherry.tres")

	var k: Resource = IG.new()
	k.id = &"lightning_corn"
	k.display_name = "Lightning Corn"
	k.description = "Corn charged by the thunderstorms over the Stormgrass Plains. Every row of kernels is a tiny capacitor."
	k.icon = load(S + "icon_lightning_corn.png")
	k.danger_level = 4
	k.color = Color(0.5, 0.85, 1.0)
	k.prep_name = "Discharge each row"
	k.prep_hint = "Ground 3 rows of kernels in a row. Each hit moves the safe zone somewhere else."
	k.prep_speed = 1.1
	k.prep_zone_size = 0.16
	k.prep_hits = 3
	k.fail_effect = &"shock"
	ResourceSaver.save(k, "res://data/ingredients/lightning_corn.tres")

	var r1: Resource = RC.new()
	r1.id = &"cherry_tart"
	r1.display_name = "Firework Cherry Tart"
	r1.description = "A crisp crust with a cherry filling that crackles on your tongue like festival fireworks."
	r1.region = "Firework Cliffs"
	r1.icon = load(S + "icon_cherry_tart.png")
	r1.ingredients = {&"blast_cherry": 2}
	r1.heal = 2
	r1.buff_id = &"blast_step"
	r1.buff_duration = 45.0
	r1.buff_text = "Firework Step (45s): every dodge roll leaves an explosion that only hurts enemies."
	ResourceSaver.save(r1, "res://data/recipes/cherry_tart.tres")

	var r2: Resource = RC.new()
	r2.id = &"thunder_popcorn"
	r2.display_name = "Thunder Popcorn"
	r2.description = "Every kernel pops with a tiny spark. Your hair stands on end and your knife hand tingles."
	r2.region = "Stormgrass Plains"
	r2.icon = load(S + "icon_thunder_popcorn.png")
	r2.ingredients = {&"lightning_corn": 2}
	r2.heal = 2
	r2.buff_id = &"thunder_blade"
	r2.buff_duration = 45.0
	r2.buff_text = "Thunder Blade (45s): every hit chains lightning to up to 3 nearby enemies."
	ResourceSaver.save(r2, "res://data/recipes/thunder_popcorn.tres")

	var r3: Resource = RC.new()
	r3.id = &"storm_stew"
	r3.display_name = "Storm Hotpot"
	r3.description = "The legendary hotpot of hunter chefs: a broth boiled by lightning, seasoned with exploding cherries."
	r3.region = "Ancient Kitchen Vault"
	r3.icon = load(S + "icon_storm_stew.png")
	r3.ingredients = {&"blast_cherry": 2, &"lightning_corn": 2}
	r3.heal = 99
	r3.buff_id = &"storm"
	r3.buff_duration = 30.0
	r3.buff_text = "Feast Storm (30s): grants both Firework Step and Thunder Blade."
	ResourceSaver.save(r3, "res://data/recipes/storm_stew.tres")


# =================================================================== PICKUP
func build_pickup() -> Node:
	var root := Area3D.new()
	root.name = "Pickup"
	root.set_script(load("res://scripts/world/pickup.gd"))
	root.collision_layer = L_PICKUP
	root.collision_mask = L_PLAYER
	var sh := SphereShape3D.new()
	sh.radius = 0.6
	body_shape(root, sh, Vector3(0, 0.5, 0))
	var s := make_sprite(S + "icon_blast_cherry.png", 1, 1, 0.04, 16)
	s.offset = Vector2.ZERO
	s.position.y = 0.5
	var m: ShaderMaterial = s.material_override
	m.set_shader_parameter("lit_amount", 0.3)
	m.set_shader_parameter("glow_amount", 1.2)
	m.set_shader_parameter("glow_pulse_speed", 5.0)
	add(root, s, "Sprite3D")
	var l := OmniLight3D.new()
	l.omni_range = 2.5
	l.light_energy = 1.5
	l.position.y = 0.6
	add(root, l, "OmniLight3D")
	add(root, shadow_decal(0.6), "ShadowDecal")
	return root


# =================================================================== PLAYER
func build_player() -> Node:
	var root := CharacterBody3D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player/player.gd"))
	root.collision_layer = L_PLAYER
	root.collision_mask = L_WORLD
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.0
	body_shape(root, cap, Vector3(0, 0.5, 0))

	var chef := make_sprite(S + "chef.png", 6, 7, 0.045)
	# hiện bóng viền xuyên qua quái đứng che phía trước
	var sil := ShaderMaterial.new()
	sil.shader = load("res://shaders/silhouette.gdshader")
	sil.set_shader_parameter("sprite_texture", chef.texture)
	sil.render_priority = 1
	(chef.material_override as ShaderMaterial).next_pass = sil
	add(root, chef, "Sprite3D")
	add(root, shadow_decal(0.9), "ShadowDecal")

	# đèn sân khấu chiếu từ trên xuống người chơi (giống vùng sáng trong video)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0.6, 5.5, 2.2)
	spot.rotation = Vector3(deg_to_rad(-72), deg_to_rad(10), 0)
	spot.light_color = Color(1.0, 0.92, 0.8)
	spot.light_energy = 3.5
	spot.spot_range = 9.0
	spot.spot_angle = 24.0
	spot.spot_angle_attenuation = 1.6
	spot.shadow_enabled = true
	spot.light_volumetric_fog_energy = 0.6
	add(root, spot, "SpotLight3D")

	var hit := Area3D.new()
	hit.collision_layer = 0
	hit.collision_mask = L_ENEMY
	add(root, hit, "Hitbox")
	var hb := BoxShape3D.new()
	hb.size = Vector3(1.5, 1.4, 1.9)
	body_shape(hit, hb, Vector3(0.75, 0.6, 0))

	var C := 6
	var anims := {
		"idle": frame_anim("Sprite3D", row(0, 4, C), 0.16, true),
		"run": frame_anim("Sprite3D", row(1, 6, C), 0.08, true),
		"attack_1": frame_anim("Sprite3D", row(2, 6, C), 0.05, false, [[0.1, "_do_hit", [10, 4.0, 1]]]),
		"attack_2": frame_anim("Sprite3D", row(3, 6, C), 0.05, false, [[0.1, "_do_hit", [12, 4.0, 2]]]),
		"attack_3": frame_anim("Sprite3D", row(4, 6, C), 0.065, false, [[0.17, "_do_hit", [25, 9.0, 3]]]),
		"roll": frame_anim("Sprite3D", row(5, 6, C), 0.05, false),
		"hurt": frame_anim("Sprite3D", [36, 37, 37, 37], 0.08, false),
	}
	make_anim_player(root, anims)

	# ---------------- AnimationTree: state machine
	var sm := AnimationNodeStateMachine.new()
	var layout := {
		"idle": Vector2(300, 100), "run": Vector2(300, 260),
		"attack_1": Vector2(600, 0), "attack_2": Vector2(820, 0), "attack_3": Vector2(1040, 0),
		"roll": Vector2(600, 260), "hurt": Vector2(600, 400),
	}
	for n in layout:
		var node := AnimationNodeAnimation.new()
		node.animation = StringName(n)
		sm.add_node(StringName(n), node, layout[n])
	var A := AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	var E := AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
	var IMM := AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
	var END := AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
	var tr := func(from: String, to: String, adv: int, sw: int, expr := ""):
		var t := AnimationNodeStateMachineTransition.new()
		t.advance_mode = adv
		t.switch_mode = sw
		t.advance_expression = expr
		sm.add_transition(StringName(from), StringName(to), t)
	tr.call("Start", "idle", A, IMM)
	tr.call("idle", "run", A, IMM, "is_moving")
	tr.call("run", "idle", A, IMM, "not is_moving")
	tr.call("idle", "attack_1", E, IMM)
	tr.call("run", "attack_1", E, IMM)
	tr.call("attack_1", "attack_2", E, IMM)
	tr.call("attack_2", "attack_3", E, IMM)
	for a in ["attack_1", "attack_2", "attack_3", "roll", "hurt"]:
		tr.call(a, "idle", A, END)
	for a in ["idle", "run", "attack_1", "attack_2", "attack_3"]:
		tr.call(a, "roll", E, IMM)
		tr.call(a, "hurt", E, IMM)

	var at := AnimationTree.new()
	at.tree_root = sm
	add(root, at, "AnimationTree")
	at.anim_player = NodePath("../AnimationPlayer")
	at.advance_expression_base_node = NodePath("..")
	at.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	at.active = true
	return root


# =================================================================== ENEMIES
func enemy_common(root: CharacterBody3D, tex: String, radius: float) -> void:
	root.collision_layer = L_ENEMY
	root.collision_mask = L_WORLD | L_ENEMY
	var sh := SphereShape3D.new()
	sh.radius = radius
	body_shape(root, sh, Vector3(0, radius, 0))
	add(root, make_sprite(tex, 4, 4, 0.042), "Sprite3D")
	add(root, shadow_decal(1.0), "ShadowDecal")


func build_cherry() -> Node:
	var root := CharacterBody3D.new()
	root.name = "BlastCherry"
	root.set_script(load("res://scripts/enemies/blast_cherry.gd"))
	enemy_common(root, S + "blast_cherry.png", 0.42)
	root.set(&"display_name", "Blast Cherry")
	root.set(&"max_hp", 30)
	root.set(&"move_speed", 2.6)
	root.set(&"drop_id", &"blast_cherry")
	make_anim_player(root, {
		"idle": frame_anim("Sprite3D", row(0, 4, 4), 0.15, true),
		"hop": frame_anim("Sprite3D", row(1, 4, 4), 0.125, true),
		"fuse": frame_anim("Sprite3D", [8, 9, 10, 11, 10, 11], 0.09, true),
		"hurt": frame_anim("Sprite3D", row(3, 2, 4), 0.12, false),
	})
	return root


func build_corn() -> Node:
	var root := CharacterBody3D.new()
	root.name = "LightningCorn"
	root.set_script(load("res://scripts/enemies/lightning_corn.gd"))
	enemy_common(root, S + "lightning_corn.png", 0.4)
	root.set(&"display_name", "Lightning Corn")
	root.set(&"max_hp", 40)
	root.set(&"move_speed", 1.8)
	root.set(&"drop_id", &"lightning_corn")
	make_anim_player(root, {
		"idle": frame_anim("Sprite3D", row(0, 4, 4), 0.18, true),
		"charge": frame_anim("Sprite3D", row(1, 4, 4), 0.25, false),
		"fire": frame_anim("Sprite3D", row(2, 2, 4), 0.08, true),
		"hurt": frame_anim("Sprite3D", row(3, 2, 4), 0.12, false),
	})
	# đèn xanh nhẹ toả ra từ bắp
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.8, 1.0)
	l.light_energy = 0.8
	l.omni_range = 2.5
	l.position.y = 0.8
	add(root, l, "GlowLight")
	return root


# =================================================================== WORLD PROPS
func build_pot() -> Node:
	var root := StaticBody3D.new()
	root.name = "CookingPot"
	root.set_script(load("res://scripts/world/cooking_pot.gd"))
	root.collision_layer = L_WORLD
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.7
	cyl.height = 1.2
	body_shape(root, cyl, Vector3(0, 0.6, 0))
	var s := make_sprite(S + "cooking_pot.png", 1, 1, 0.055)
	add(root, s, "Sprite3D")
	var fire := fire_particles(36, 0.2, 1.0)
	fire.position = Vector3(0, 0.15, 0.2)
	add(root, fire, "Fire")
	var steam := fire_particles(10, 0.35, 0.8)
	var spm: ParticleProcessMaterial = steam.process_material
	var sg := Gradient.new()
	sg.set_color(0, Color(0.8, 0.8, 0.85, 0.12))
	sg.set_color(1, Color(0.9, 0.9, 0.9, 0.0))
	var sgt := GradientTexture1D.new()
	sgt.gradient = sg
	spm.color_ramp = sgt
	(steam.draw_pass_1.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	(steam.draw_pass_1.material as StandardMaterial3D).albedo_color = Color(1, 1, 1)
	steam.lifetime = 1.6
	steam.position = Vector3(0, 1.1, 0)
	add(root, steam, "Steam")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 2.2
	l.omni_range = 7.0
	l.shadow_enabled = true
	l.position = Vector3(0, 0.6, 0.4)
	add(root, l, "FireLight")
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = L_PLAYER
	add(root, area, "InteractArea")
	var sp := SphereShape3D.new()
	sp.radius = 2.0
	body_shape(area, sp, Vector3(0, 0.5, 0))
	var lbl := Label3D.new()
	lbl.text = "[E] Cook"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 40
	lbl.outline_size = 12
	lbl.pixel_size = 0.01
	lbl.modulate = Color(1, 0.9, 0.6)
	lbl.position.y = 2.3
	add(root, lbl, "Prompt")
	return root


func build_torch() -> Node:
	var root := Node3D.new()
	root.name = "Torch"
	root.set_script(load("res://scripts/world/torch.gd"))
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.1
	cm.bottom_radius = 0.16
	cm.height = 2.2
	pole.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.25, 0.16, 0.1)
	wm.roughness = 0.9
	pole.material_override = wm
	pole.position.y = 1.1
	add(root, pole, "Pole")
	var bowl := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.32
	bm.bottom_radius = 0.18
	bm.height = 0.25
	bowl.mesh = bm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.2, 0.2, 0.22)
	mm.metallic = 0.8
	mm.roughness = 0.4
	bowl.material_override = mm
	bowl.position.y = 2.25
	add(root, bowl, "Bowl")
	var fire := fire_particles(30, 0.24, 1.3)
	fire.position.y = 2.4
	add(root, fire, "Fire")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.18)
	l.light_energy = 5.0
	l.omni_range = 10.0
	l.omni_attenuation = 1.3
	l.shadow_enabled = true
	l.light_volumetric_fog_energy = 1.5
	l.position.y = 2.6
	add(root, l, "OmniLight3D")
	return root


# =================================================================== MAIN
## horde = true: scene thử nghiệm đàn quái + chơi mạng (không có nồi nấu, người chơi sinh ra lúc chạy)
func build_main(horde := false) -> Node:
	seed(1234)
	var root := Node3D.new()
	root.name = "Main"
	if horde:
		root.name = "HordeTest"
		root.set_script(load("res://scripts/horde/horde_test.gd"))
	else:
		root.set_script(load("res://scripts/world/arena.gd"))
		root.add_to_group(&"arena", true)

	# ---- môi trường: glow, SSAO, sương thể tích, tone ACES
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.45, 0.55)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 1.1
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.7, 0.7, 0.8)
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_anisotropy = 0.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add(root, we, "WorldEnvironment")

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.25
	moon.shadow_enabled = true
	moon.rotation = Vector3(deg_to_rad(-58), deg_to_rad(-35), 0)
	moon.directional_shadow_max_distance = 40.0
	add(root, moon, "MoonLight")

	# ---- sàn
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(34, 28)
	floor_mi.mesh = pm
	var fm := ShaderMaterial.new()
	fm.shader = load(FLOOR_SHADER)
	floor_mi.material_override = fm
	add(root, floor_mi, "Floor")

	# ---- tường đá: nhiều khối đá xoay ngẫu nhiên + 1 collider cho mỗi cạnh
	var walls := add(root, Node3D.new(), "Walls")
	var rock := rock_material()
	var rock_dark := rock_material(Color(0.7, 0.68, 0.7), 0.5)
	var hx := 11.5
	var hz := 8.5
	var sides := [
		[Vector3(0, 0, -hz - 1.2), Vector3(hx * 2 + 4, 4, 2), 3.8],  # bắc (xa)
		[Vector3(-hx - 1.2, 0, 0), Vector3(2, 4, hz * 2 + 4), 3.4],  # tây
		[Vector3(hx + 1.2, 0, 0), Vector3(2, 4, hz * 2 + 4), 3.4],   # đông
		[Vector3(0, 0, hz + 1.2), Vector3(hx * 2 + 4, 4, 2), 1.0],   # nam (gần camera, thấp)
	]
	var idx := 0
	for sd in sides:
		var center: Vector3 = sd[0]
		var size: Vector3 = sd[1]
		var height: float = sd[2]
		var sb := StaticBody3D.new()
		sb.collision_layer = L_WORLD
		sb.position = center
		add(walls, sb, "WallBody%d" % idx)
		var bx := BoxShape3D.new()
		bx.size = Vector3(size.x, 4, size.z)
		body_shape(sb, bx, Vector3(0, 2, 0))
		var along_x := size.x > size.z
		var length := size.x if along_x else size.z
		var t := -length / 2.0
		var n := 0
		while t < length / 2.0:
			var w := randf_range(1.4, 2.8)
			var h := height * randf_range(0.7, 1.3)
			var mi := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(w, h, randf_range(1.6, 2.6))
			mi.mesh = box
			mi.material_override = rock if randf() < 0.6 else rock_dark
			var off := Vector3(t + w * 0.5, h * 0.5 - 0.2, randf_range(-0.4, 0.4))
			if not along_x:
				off = Vector3(off.z, off.y, off.x)
				mi.rotation.y = PI / 2.0
			mi.position = off
			mi.rotation += Vector3(randf_range(-0.12, 0.12), randf_range(-0.35, 0.35), randf_range(-0.12, 0.12))
			add(sb, mi, "Rock%d" % n)
			n += 1
			t += w * randf_range(0.65, 0.9)
		idx += 1

	# ---- đá vụn, nhũ đá trong sân
	var deco := add(root, Node3D.new(), "Rubble")
	for i in 26:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 7
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = rock_dark
		var edge := randi() % 4
		var p := Vector3.ZERO
		match edge:
			0: p = Vector3(randf_range(-hx, hx), 0, -hz + randf_range(0, 1.0))
			1: p = Vector3(-hx + randf_range(0, 1.0), 0, randf_range(-hz, hz))
			2: p = Vector3(hx - randf_range(0, 1.0), 0, randf_range(-hz, hz))
			3: p = Vector3(randf_range(-hx, hx), 0, hz - randf_range(0, 0.6))
		mi.position = p
		var s := randf_range(0.4, 1.1)
		mi.scale = Vector3(s * randf_range(0.8, 1.6), s * randf_range(0.4, 0.9), s * randf_range(0.8, 1.4))
		mi.rotation = Vector3(randf() * 0.4, randf() * TAU, randf() * 0.4)
		add(deco, mi, "Stone%d" % i)
	# vài cột đá trong sân (che chắn tia sét)
	var pillars := add(root, Node3D.new(), "Pillars")
	for i in 4:
		var px: float = [-5.5, 5.5, -5.5, 5.5][i]
		var pz: float = [-3.0, -3.0, 3.5, 3.5][i]
		var sb := StaticBody3D.new()
		sb.position = Vector3(px, 0, pz)
		add(pillars, sb, "Pillar%d" % i)
		var cs := CylinderShape3D.new()
		cs.radius = 0.55
		cs.height = 3.0
		body_shape(sb, cs, Vector3(0, 1.5, 0))
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.6
		cm.height = randf_range(1.6, 2.6)
		cm.radial_segments = 8
		mi.mesh = cm
		mi.material_override = rock
		mi.position.y = cm.height / 2.0
		mi.rotation.y = randf() * TAU
		add(sb, mi, "Mesh")

	# ---- đuốc
	var torch_scene: PackedScene = load("res://scenes/world/torch.tscn")
	var torches := add(root, Node3D.new(), "Torches")
	var tpos := [Vector3(-9.5, 0, -7.2), Vector3(9.5, 0, -7.2), Vector3(-3.5, 0, -7.6),
			Vector3(3.5, 0, -7.6), Vector3(-10.4, 0, 3.5), Vector3(10.4, 0, 3.5)]
	for i in tpos.size():
		var t: Node3D = torch_scene.instantiate()
		t.position = tpos[i]
		add(torches, t, "Torch%d" % i)

	# ---- bụi than bay lơ lửng
	var motes := GPUParticles3D.new()
	motes.amount = 90
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.visibility_aabb = AABB(Vector3(-14, -1, -11), Vector3(28, 8, 22))
	var mpm := ParticleProcessMaterial.new()
	mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mpm.emission_box_extents = Vector3(12, 0.5, 9)
	mpm.direction = Vector3.UP
	mpm.spread = 60.0
	mpm.initial_velocity_min = 0.1
	mpm.initial_velocity_max = 0.35
	mpm.gravity = Vector3(0, 0.05, 0)
	mpm.turbulence_enabled = true
	mpm.turbulence_noise_strength = 0.6
	var mg := Gradient.new()
	mg.set_color(0, Color(1, 0.6, 0.25, 0))
	mg.set_color(1, Color(1, 0.6, 0.25, 0))
	mg.add_point(0.5, Color(1, 0.7, 0.3, 1))
	var mgt := GradientTexture1D.new()
	mgt.gradient = mg
	mpm.color_ramp = mgt
	motes.process_material = mpm
	var mq := QuadMesh.new()
	mq.size = Vector2.ONE * 0.05
	var mmat := StandardMaterial3D.new()
	mmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.vertex_color_use_as_albedo = true
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mmat.albedo_color = Color(4, 4, 4)
	mq.material = mmat
	motes.draw_pass_1 = mq
	motes.position.y = 0.5
	add(root, motes, "EmberMotes")

	# ---- nồi nấu, người chơi, quái
	if horde:
		add(root, Node3D.new(), "Players")
		var spawner := MultiplayerSpawner.new()
		add(root, spawner, "PlayerSpawner")
		spawner.spawn_path = NodePath("../Players")
		var hm := Node3D.new()
		hm.set_script(load("res://scripts/horde/horde_manager.gd"))
		add(root, hm, "Horde")
	else:
		var pot: Node3D = (load("res://scenes/world/cooking_pot.tscn") as PackedScene).instantiate()
		pot.position = Vector3(0, 0, -5.8)
		add(root, pot, "CookingPot")
		var player: Node3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
		player.position = Vector3(0, 0, 1.5)
		add(root, player, "Player")
		add(root, Node3D.new(), "Enemies")

	# ---- camera nghiêng kiểu HD-2D + DOF tilt-shift
	var rig := Node3D.new()
	rig.set_script(load("res://scripts/world/camera_rig.gd"))
	add(root, rig, "CameraRig")
	if not horde:
		rig.set(&"target_path", NodePath("../Player"))
	rig.set(&"bounds", Rect2(-5.5, -3.5, 11, 8))
	var cam := Camera3D.new()
	var pitch := deg_to_rad(52)
	var dist := 19.0
	cam.position = Vector3(0, sin(pitch) * dist, cos(pitch) * dist)
	cam.rotation.x = -pitch
	cam.fov = 32.0
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 23.0
	attr.dof_blur_far_transition = 6.0
	attr.dof_blur_near_enabled = true
	attr.dof_blur_near_distance = 16.0
	attr.dof_blur_near_transition = 3.0
	attr.dof_blur_amount = 0.09
	cam.attributes = attr
	cam.current = true
	add(rig, cam, "Camera3D")

	# ---- UI
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/ui/hud.gd"))
	add(root, hud, "HUD")
	if not horde:
		var cook := CanvasLayer.new()
		cook.set_script(load("res://scripts/ui/cooking_ui.gd"))
		add(root, cook, "CookingUI")
	return root
