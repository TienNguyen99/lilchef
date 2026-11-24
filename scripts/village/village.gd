extends Node3D
## Làng Đầu Bếp: nơi về sau mỗi lượt thám hiểm. Dùng xu kiếm được để xây và nâng cấp nhà,
## mỗi nhà cho một thưởng vĩnh viễn. Cổng Thám Hiểm ở phía bắc đưa vào tầng nhiều phòng.
## Toàn bộ cảnh được dựng bằng code (không phụ thuộc file scene có sẵn).

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCRIPT := preload("res://scripts/ui/hud.gd")
const CAMERA_SCRIPT := preload("res://scripts/world/camera_rig.gd")
const STONE_SHADER := preload("res://shaders/stone_floor.gdshader")

const BUILDINGS := {
	"kitchen": {"name": "Chef's Kitchen", "icon": "🍲", "pos": Vector2(-7.0, -4.0),
		"costs": [40, 90, 160], "desc": "+1 max heart per level", "color": Color(0.85, 0.35, 0.25)},
	"forge": {"name": "Tool Forge", "icon": "⚒", "pos": Vector2(7.0, -4.0),
		"costs": [50, 110, 180, 250, 330, 420, 520], "desc": "unlocks a new kitchen tool per level", "color": Color(0.35, 0.35, 0.42)},
	"pantry": {"name": "Pantry", "icon": "🥫", "pos": Vector2(-8.5, 3.6),
		"costs": [35, 80, 140], "desc": "dishes come 12% faster per level", "color": Color(0.35, 0.6, 0.3)},
	"market": {"name": "Spice Market", "icon": "🌶", "pos": Vector2(8.5, 3.6),
		"costs": [45, 100, 170], "desc": "+20% coins from expeditions per level", "color": Color(0.8, 0.6, 0.2)},
}
const GATE_POS := Vector2(0.0, -8.2)
const RACK_POS := Vector2(2.8, 1.2)
const WEAPON_INFO := {
	"cleaver": "🔪 Cleaver", "pan": "🍳 Iron Pan", "shaker": "🍸 Cocktail Shaker",
	"spear": "🍢 Grill Spear", "ladle": "🥄 Hotpot Ladle", "sushi": "🍣 Sushi Blade",
	"rolling_pin": "🥖 Rolling Pin", "whisk": "🥚 Whisk", "blowtorch": "🔥 Blowtorch",
	"pepper_mill": "🌶 Pepper Mill",
}

var player: Node3D
var _nodes: Dictionary = {}      # id nhà -> Node3D đang hiển thị
var _labels: Dictionary = {}     # id nhà -> Label3D tên
var _prompt: Label
var _coins: Label
var _info: Label
var _near := ""                  # vật đang đứng gần: id nhà / "gate" / "rack"
var _wood: StandardMaterial3D
var _plaster: StandardMaterial3D
var _stone: StandardMaterial3D
var _lanterns: Array[OmniLight3D] = []
var _gate_veil: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	GameState.net_mode = false
	GameState.run_active = false
	_make_materials()
	_build_world()
	for id in BUILDINGS:
		_rebuild(id, false)
	_build_gate()
	_build_rack()
	_spawn_player()
	_build_ui()
	_refresh_ui()
	GameState.hp = GameState.max_hp
	GameState.hp_changed.emit(GameState.hp, GameState.max_hp)
	get_tree().create_timer(0.6).timeout.connect(func():
		GameState.say("Lilchef Village", Color(1, 0.85, 0.55)))
	_maybe_autotest()


# =================================================================== THẾ GIỚI
func _make_materials() -> void:
	_wood = _noise_mat(Color(0.42, 0.27, 0.16), Color(0.25, 0.15, 0.08), 0.9)
	_plaster = _noise_mat(Color(0.86, 0.8, 0.68), Color(0.7, 0.63, 0.52), 0.95)
	_stone = _noise_mat(Color(0.5, 0.47, 0.44), Color(0.28, 0.26, 0.25), 0.9)


func _noise_mat(a: Color, b: Color, rough: float) -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.frequency = 0.08
	var g := Gradient.new()
	g.colors = PackedColorArray([b, a])
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.color_ramp = g
	tex.seamless = true
	tex.width = 128
	tex.height = 128
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	return m


func _build_world() -> void:
	# bầu trời hoàng hôn ấm + sương + glow (cùng phong cách HD-2D với hầm bếp)
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.25, 0.3, 0.55)
	psm.sky_horizon_color = Color(1.0, 0.62, 0.4)
	psm.ground_horizon_color = Color(0.5, 0.35, 0.3)
	psm.ground_bottom_color = Color(0.1, 0.08, 0.08)
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(1.0, 0.8, 0.65)
	env.volumetric_fog_anisotropy = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.rotation_degrees = Vector3(-38, -35, 0)
	add_child(sun)
	# nền cỏ
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 50)
	ground.mesh = pm
	ground.material_override = _noise_mat(Color(0.36, 0.5, 0.24), Color(0.2, 0.32, 0.14), 1.0)
	add_child(ground)
	# quảng trường đá ở giữa + đường lát dẫn lên cổng
	var plaza := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 6.0
	cm.bottom_radius = 6.0
	cm.height = 0.04
	cm.radial_segments = 40
	plaza.mesh = cm
	var sm := ShaderMaterial.new()
	sm.shader = STONE_SHADER
	plaza.material_override = sm
	plaza.position.y = 0.02
	add_child(plaza)
	var path := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.04, 6.0)
	path.mesh = bm
	path.material_override = sm
	path.position = Vector3(0, 0.02, -6.5)
	add_child(path)
	# giếng nước giữa quảng trường
	var well := _box(Vector3(1.6, 0.8, 1.6), _stone, Vector3(0, 0.4, 0))
	_collider(Vector3(0, 0, 0), Vector3(1.6, 2, 1.6))
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(1.2, 1.2)
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.2, 0.45, 0.7)
	wmat.metallic = 0.4
	wmat.roughness = 0.1
	water.material_override = wmat
	water.position = Vector3(0, 0.82, 0)
	add_child(water)
	well.name = "Well"
	# cây quanh làng
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 34:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a) * rng.randf_range(15.5, 22.0), sin(a) * rng.randf_range(11.0, 16.0))
		_tree(Vector3(p.x, 0, p.y), rng.randf_range(0.8, 1.4))
	for p in [Vector2(-13, -6), Vector2(13, -7), Vector2(-14, 7), Vector2(12.5, 8), Vector2(-4, 9), Vector2(5, 9.5)]:
		_tree(Vector3(p.x, 0, p.y), rng.randf_range(0.9, 1.3))
	# thảm cỏ lắc theo gió (tránh quảng trường, đường đi, các khoảnh đất nhà)
	var avoid: Array = [Rect2(-6.2, -6.2, 12.4, 12.4), Rect2(-1.4, -12, 2.8, 6.5)]
	for id in BUILDINGS:
		var bp: Vector2 = BUILDINGS[id].pos
		avoid.append(Rect2(bp - Vector2(2.6, 2.2), Vector2(5.2, 4.6)))
	Nature.grass_field(self, Rect2(-16, -11.5, 32, 22), 700, avoid)
	for k in 22:
		var a := rng.randf() * TAU
		var bp2 := Vector3(cos(a) * rng.randf_range(12.0, 15.0), 0, sin(a) * rng.randf_range(8.5, 10.5))
		if bp2.z > 6.0:
			bp2.z = -bp2.z   # không đặt bụi sát camera (che màn hình)
		Nature.bush(self, bp2, rng.randf_range(0.8, 1.4))
	# đom đóm lúc hoàng hôn
	Nature.motes(self, Vector3(15, 2.0, 10), Color(1.0, 0.9, 0.45), 70, 3.5)
	# đèn lồng dọc quảng trường
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		_lantern(Vector3(cos(a) * 6.6, 0, sin(a) * 6.6))
	# tường vô hình giữ người chơi trong làng
	for w in [[Vector3(0, 0, -12.0), Vector3(40, 4, 1)], [Vector3(0, 0, 11.0), Vector3(40, 4, 1)],
			[Vector3(-16.5, 0, 0), Vector3(1, 4, 30)], [Vector3(16.5, 0, 0), Vector3(1, 4, 30)]]:
		_collider(w[0], w[1])


func _box(size: Vector3, mat: Material, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _collider(pos: Vector3, size: Vector3, parent: Node = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	sb.add_child(cs)
	sb.position = pos
	(parent if parent else self).add_child(sb)
	return sb


func _tree(at: Vector3, sc: float) -> void:
	Nature.tree(self, at, sc)


func _lantern(at: Vector3) -> void:
	_box(Vector3(0.12, 1.8, 0.12), _wood, at + Vector3(0, 0.9, 0))
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.7, 0.35)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.6, 0.25)
	glow.emission_energy_multiplier = 3.0
	_box(Vector3(0.32, 0.38, 0.32), glow, at + Vector3(0, 1.95, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.35)
	l.light_energy = 1.3
	l.omni_range = 4.0
	l.position = at + Vector3(0, 1.9, 0)
	add_child(l)
	_lanterns.append(l)


# =================================================================== NHÀ
## Dựng lại hình nhà theo cấp: cấp 0 = khoảnh đất có cọc gỗ và bảng giá, cấp 1+ = ngôi nhà lớn dần.
func _rebuild(id: String, pop: bool) -> void:
	if _nodes.has(id):
		_nodes[id].queue_free()
	var b: Dictionary = BUILDINGS[id]
	var lv := GameState.building_level(id)
	var root := Node3D.new()
	root.position = Vector3(b.pos.x, 0, b.pos.y)
	add_child(root)
	_nodes[id] = root
	if lv == 0:
		for c in [Vector2(-1.5, -1.2), Vector2(1.5, -1.2), Vector2(-1.5, 1.2), Vector2(1.5, 1.2)]:
			_box(Vector3(0.14, 0.7, 0.14), _wood, Vector3(c.x, 0.35, c.y), root)
		var dirt := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(3.2, 2.6)
		dirt.mesh = pm
		dirt.material_override = _noise_mat(Color(0.45, 0.33, 0.22), Color(0.3, 0.2, 0.12), 1.0)
		dirt.position.y = 0.03
		root.add_child(dirt)
		_box(Vector3(0.1, 1.1, 0.1), _wood, Vector3(0, 0.55, 1.5), root)
		_box(Vector3(0.9, 0.5, 0.06), _wood, Vector3(0, 1.1, 1.52), root)
	else:
		var s := 1.0 + 0.13 * mini(lv - 1, 2) + 0.04 * maxi(lv - 3, 0)   # lò rèn lên tới Lv7: lớn chậm lại
		var body := Node3D.new()
		body.scale = Vector3(s, s, s)
		root.add_child(body)
		_box(Vector3(3.2, 2.0, 2.6), _plaster, Vector3(0, 1.0, 0), body)
		# khung gỗ
		for x in [-1.6, 1.6]:
			_box(Vector3(0.18, 2.0, 0.18), _wood, Vector3(x, 1.0, 1.3), body)
			_box(Vector3(0.18, 2.0, 0.18), _wood, Vector3(x, 1.0, -1.3), body)
		_box(Vector3(3.4, 0.18, 0.2), _wood, Vector3(0, 2.0, 1.32), body)
		var roof := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(3.9, 1.5, 3.1)
		roof.mesh = pr
		roof.material_override = _noise_mat(b.color, (b.color as Color).darkened(0.45), 0.85)
		roof.position = Vector3(0, 2.75, 0)
		body.add_child(roof)
		_box(Vector3(0.8, 1.3, 0.1), _wood, Vector3(0, 0.65, 1.32), body)
		var win := StandardMaterial3D.new()
		win.albedo_color = Color(1.0, 0.8, 0.45)
		win.emission_enabled = true
		win.emission = Color(1.0, 0.7, 0.3)
		win.emission_energy_multiplier = 2.2
		for x in [-1.0, 1.0]:
			_box(Vector3(0.55, 0.5, 0.08), win, Vector3(x, 1.25, 1.33), body)
		_box(Vector3(0.45, 1.2, 0.45), _stone, Vector3(1.0, 3.2, -0.6), body)
		Nature.smoke(body, Vector3(1.0, 3.9, -0.6), 0.8 + 0.15 * lv)
		if lv >= 2:
			# mái hiên + thùng hàng
			_box(Vector3(3.6, 0.1, 1.0), roof.material_override, Vector3(0, 1.85, 1.75), body)
			_box(Vector3(0.6, 0.6, 0.6), _wood, Vector3(-2.0, 0.3, 1.2), body)
		if lv >= 3:
			# lá cờ trên nóc
			_box(Vector3(0.06, 1.2, 0.06), _wood, Vector3(-1.2, 3.9, 0.4), body)
			var flag := StandardMaterial3D.new()
			flag.albedo_color = b.color
			flag.emission_enabled = true
			flag.emission = b.color
			flag.emission_energy_multiplier = 0.6
			_box(Vector3(0.6, 0.4, 0.04), flag, Vector3(-0.9, 4.25, 0.4), body)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 1.4
		l.omni_range = 4.5
		l.position = Vector3(0, 1.4, 2.2)
		root.add_child(l)
		_collider(Vector3.ZERO, Vector3(3.2 * s, 3, 2.6 * s), root)
	var lab := Label3D.new()
	lab.text = "%s %s%s" % [b.icon, b.name, ("  Lv%d" % lv) if lv > 0 else "\n(empty plot)"]
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font_size = 40
	lab.pixel_size = 0.01
	lab.outline_size = 10
	lab.modulate = Color(1, 0.92, 0.75) if lv > 0 else Color(0.85, 0.85, 0.85)
	lab.position = Vector3(0, 4.6 if lv > 0 else 2.2, 0)
	root.add_child(lab)
	_labels[id] = lab
	if pop:
		root.scale = Vector3(0.6, 0.2, 0.6)
		var tw := root.create_tween()
		tw.tween_property(root, "scale", Vector3.ONE * 1.08, 0.25).set_trans(Tween.TRANS_BACK)
		tw.tween_property(root, "scale", Vector3.ONE, 0.15)
		FX.sparks(self, root.position + Vector3.UP * 1.5, Color(1, 0.85, 0.5), 40, 5.0, 0.6)
		FX.sparks(self, root.position + Vector3.UP * 0.3, Color(0.7, 0.6, 0.5), 30, 3.0, 0.8, true)
		GameState.shake(0.35)


## Cổng Thám Hiểm: vòm đá có màn sáng tím dẫn xuống Hầm Bếp Cổ.
func _build_gate() -> void:
	var g := Node3D.new()
	g.position = Vector3(GATE_POS.x, 0, GATE_POS.y)
	add_child(g)
	for x in [-1.5, 1.5]:
		_box(Vector3(0.7, 3.4, 0.7), _stone, Vector3(x, 1.7, 0), g)
		_collider(Vector3(x, 0, 0), Vector3(0.7, 3, 0.7), g)
	_box(Vector3(4.0, 0.7, 0.9), _stone, Vector3(0, 3.6, 0), g)
	var veil := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.3, 3.2)
	veil.mesh = qm
	var vm := StandardMaterial3D.new()
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	vm.albedo_color = Color(0.7, 0.4, 1.0, 0.6)
	veil.material_override = vm
	_gate_veil = vm
	veil.position = Vector3(0, 1.6, 0)
	g.add_child(veil)
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 0.45, 1.0)
	l.light_energy = 2.5
	l.omni_range = 6.0
	l.position = Vector3(0, 1.8, 0.8)
	g.add_child(l)
	var lab := Label3D.new()
	lab.text = "🗺 Hunting Trail\nFirework Grove"
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font_size = 40
	lab.pixel_size = 0.01
	lab.outline_size = 10
	lab.modulate = Color(0.85, 0.7, 1.0)
	lab.position = Vector3(0, 4.7, 0)
	g.add_child(lab)


## Giá dụng cụ: chọn 2 dụng cụ mang theo (dụng cụ mở khoá từ Lò Rèn).
func _build_rack() -> void:
	var r := Node3D.new()
	r.position = Vector3(RACK_POS.x, 0, RACK_POS.y)
	add_child(r)
	_box(Vector3(1.6, 0.1, 0.7), _wood, Vector3(0, 0.9, 0), r)
	for x in [-0.7, 0.7]:
		_box(Vector3(0.1, 0.9, 0.6), _wood, Vector3(x, 0.45, 0), r)
	_box(Vector3(1.6, 1.2, 0.08), _wood, Vector3(0, 1.5, -0.3), r)
	_collider(Vector3.ZERO, Vector3(1.6, 1.5, 0.7), r)
	var lab := Label3D.new()
	lab.name = "Label"
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font_size = 36
	lab.pixel_size = 0.01
	lab.outline_size = 10
	lab.position = Vector3(0, 2.6, 0)
	r.add_child(lab)
	r.name = "Rack"


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	var lo: Array = GameState.meta.loadout
	var ws: Array[String] = []
	ws.assign(lo)
	player.set(&"weapons", ws)
	player.set(&"peaceful", true)
	add_child(player)
	player.global_position = Vector3(0, 0, 3.0)
	var rig := Node3D.new()
	rig.set_script(CAMERA_SCRIPT)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0, 14.972204, 11.697568)
	cam.rotation_degrees = Vector3(-52.0, 0, 0)
	cam.fov = 32.0
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 23.0
	attr.dof_blur_far_transition = 6.0
	attr.dof_blur_near_enabled = true
	attr.dof_blur_near_distance = 16.0
	attr.dof_blur_near_transition = 3.0
	attr.dof_blur_amount = 0.08
	cam.attributes = attr
	cam.current = true
	rig.add_child(cam)
	rig.set(&"bounds", Rect2(-9, -6.5, 18, 12))
	add_child(rig)
	rig.call(&"set_target", player)


# =================================================================== TƯƠNG TÁC
func _process(delta: float) -> void:
	_t += delta
	# đèn lồng lập lòe, màn cổng gợn sáng
	for k in _lanterns.size():
		var l := _lanterns[k]
		l.light_energy = 1.2 + 0.25 * sin(_t * 9.0 + k * 1.7) + 0.15 * sin(_t * 23.0 + k)
	if _gate_veil:
		_gate_veil.albedo_color.a = 0.45 + 0.2 * sin(_t * 2.5)
	if player == null:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	var best := ""
	var best_d := 3.0
	for id in BUILDINGS:
		var d: float = p.distance_to(BUILDINGS[id].pos + Vector2(0, 2.0))
		if d < best_d:
			best_d = d
			best = id
	if p.distance_to(GATE_POS + Vector2(0, 1.2)) < 2.2:
		best = "gate"
	elif p.distance_to(RACK_POS + Vector2(0, 0.9)) < 1.8:
		best = "rack"
	_near = best
	_refresh_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R and _near == "rack":
		_cycle_tool(1)


func _interact() -> void:
	match _near:
		"":
			return
		"gate":
			GameState.begin_run()
			get_tree().change_scene_to_file("res://scenes/horde_test.tscn")
		"rack":
			_cycle_tool(0)
		_:
			_build(_near)


func _build(id: String) -> void:
	var b: Dictionary = BUILDINGS[id]
	var lv := GameState.building_level(id)
	if lv >= b.costs.size():
		GameState.say("%s is at max level" % b.name, Color(0.8, 0.8, 0.8))
		return
	var cost: int = b.costs[lv]
	if int(GameState.meta.coins) < cost:
		GameState.say("Not enough coins (%d needed)" % cost, Color(1, 0.5, 0.4))
		return
	GameState.meta.coins = int(GameState.meta.coins) - cost
	GameState.meta.buildings[id] = lv + 1
	GameState.save_meta()
	_rebuild(id, true)
	var msg := "%s %s reached Lv%d!" % [b.icon, b.name, lv + 1]
	if id == "forge":
		var w: String = GameState.FORGE_UNLOCKS[mini(lv, GameState.FORGE_UNLOCKS.size() - 1)]
		msg += "  New tool: " + WEAPON_INFO[w]
	GameState.say(msg, Color(1, 0.85, 0.4))
	_refresh_ui()


## Đổi dụng cụ ở giá: slot 0 = dụng cụ chính [E], slot 1 = dụng cụ phụ [R].
func _cycle_tool(slot: int) -> void:
	var un := GameState.unlocked_weapons()
	var lo: Array = GameState.meta.loadout.duplicate()
	var k := un.find(lo[slot])
	for step in un.size():
		k = (k + 1) % un.size()
		if un[k] != lo[1 - slot]:
			break
	lo[slot] = un[k]
	GameState.meta.loadout = lo
	GameState.save_meta()
	var ws: Array[String] = []
	ws.assign(lo)
	player.set(&"weapons", ws)
	player.set(&"weapon_idx", 0)
	player.call(&"_update_weapon_label")
	FX.sparks(self, Vector3(RACK_POS.x, 1.4, RACK_POS.y), Color(1, 0.9, 0.6), 14, 2.5, 0.4)
	_refresh_ui()


# =================================================================== UI
func _build_ui() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	add_child(hud)
	var ui := CanvasLayer.new()
	ui.layer = 8
	add_child(ui)
	_coins = _label(ui, 26, Color(1, 0.85, 0.3))
	_coins.position = Vector2(24, 70)
	_info = _label(ui, 16, Color(0.9, 0.88, 0.8))
	_info.position = Vector2(24, 108)
	_prompt = _label(ui, 22, Color.WHITE)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -560
	_prompt.offset_right = 560
	_prompt.offset_top = -150
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _label(parent: Node, size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 8)
	parent.add_child(l)
	return l


func _refresh_ui() -> void:
	_coins.text = "%d coins" % int(GameState.meta.coins)
	var lo: Array = GameState.meta.loadout
	_info.text = "Expeditions: %d  ·  Best: %d rooms\nTools: %s  +  %s\nMax hearts: %d" % [
		int(GameState.meta.runs), int(GameState.meta.best_rooms), WEAPON_INFO[lo[0]], WEAPON_INFO[lo[1]],
		8 + GameState.building_level("kitchen")]
	var rack := get_node_or_null("Rack")
	if rack:
		(rack.get_node("Label") as Label3D).text = "🗡 Tool Rack\n%s + %s" % [WEAPON_INFO[lo[0]], WEAPON_INFO[lo[1]]]


func _refresh_prompt() -> void:
	match _near:
		"":
			_prompt.text = ""
		"gate":
			_prompt.text = "[E] Go hunting: Firework Grove"
		"rack":
			_prompt.text = "[E] change main tool  ·  [R] change second tool   (%d tools unlocked)" % GameState.unlocked_weapons().size()
		_:
			var b: Dictionary = BUILDINGS[_near]
			var lv := GameState.building_level(_near)
			if lv >= b.costs.size():
				_prompt.text = "%s %s  Lv%d (max)  ·  %s" % [b.icon, b.name, lv, b.desc]
			else:
				var cost: int = b.costs[lv]
				var can := int(GameState.meta.coins) >= cost
				_prompt.text = "[E] %s %s %s — %d%s\n%s" % ["Build" if lv == 0 else "Upgrade", b.icon, b.name,
						cost, "" if can else "  (not enough)", b.desc]


## Kiểm thử: --village-test đi tới Lò Rèn và xây.
func _maybe_autotest() -> void:
	if not "--village-test" in OS.get_cmdline_user_args():
		return
	await get_tree().create_timer(1.0).timeout
	player.global_position = Vector3(7.0, 0, -1.6)
	await get_tree().create_timer(0.5).timeout
	_near = "forge"
	_interact()
	player.global_position = Vector3(-7.0, 0, -1.6)
	await get_tree().create_timer(0.3).timeout
	_near = "kitchen"
	_interact()
	player.global_position = Vector3(2.8, 0, 2.3)
