class_name FloorRun
extends Node
## Một chuyến săn ngoài trời: một vùng đất gồm nhiều khu vực nối nhau bằng cổng gỗ (không phải hầm ngục).
## - Vào phòng: cửa khoá, quái ra theo từng đợt (số lượng hữu hạn).
## - Dọn sạch phòng: cửa mở, thấy loại phòng phía sau mỗi cửa, tự chọn đường đi.
## - Khu cuối là Boss. Hạ boss = săn xong vùng, về làng với số xu kiếm được.
## - Từ khu thứ 2 trở đi có tỉ lệ gặp cây nguyên liệu (khu càng sâu càng hay gặp, cây vàng từ khu 4).
## Chủ phòng quyết định mọi thứ, máy khách nhận qua RPC.
##
## Hình ảnh nằm trong scene (chỉnh bằng editor), script này chỉ lo luật chơi:
## - scenes/run/regions/firework_grove.tscn: rừng, cỏ, trời của vùng + danh sách bố cục, sân boss, cây nguyên liệu
## - scenes/run/layouts/*.tscn: cột đá giữa sân · scenes/run/props/: cổng gỗ, cây nguyên liệu, sạp cháy

const ROOM_INFO := {
	"start": {"name": "Trailhead", "color": Color(0.85, 0.85, 0.8)},
	"hunt": {"name": "Hunting Meadow", "color": Color(1.0, 0.6, 0.4)},
	"elite": {"name": "Elite Nest", "color": Color(0.85, 0.5, 1.0)},
	"camp": {"name": "Campfire", "color": Color(1.0, 0.8, 0.35)},
	"pantry": {"name": "Hidden Grove", "color": Color(0.5, 1.0, 0.6)},
	"boss": {"name": "Boss Clearing", "color": Color(1.0, 0.3, 0.25)},
	"harvest": {"name": "Harvest Grove", "color": Color(0.5, 1.0, 0.6)},
}
## Đĩa Thế Giới: mục tiêu của khu (hiện khi vào khu)
## Thanh Phục Vụ mỗi nhát chặt cây (10 = một lần lên món)
const TREE_INSP := 1.5
const OBJ_TEXT := {"hunt": "Clear the zone", "elite": "Hunt the elites", "harvest": "Chop every tree", "boss": "Defeat the boss", "camp": "Rest by the fire"}
## Bắc, Đông, Nam, Tây (trên bản đồ: y âm = Bắc = phía xa camera)
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Phòng rộng hơn sân gốc bao nhiêu lần (tường, cửa, rừng, vùng quái đều giãn theo)
const ROOM_SCALE := 1.3
const ROOM_COUNT := 10
## Vùng săn hiện tại (đổi scene này để sang vùng khác)
const REGION_SCENE := preload("res://scenes/run/regions/firework_grove.tscn")
const RAVINE_SCENE := preload("res://scenes/run/ravine_arena.tscn")
const RAVINE_FLOOR := preload("res://shaders/ravine_floor.gdshader")
## Style 2D pixel (2026-12-08): sàn đất một màu thay mọi nền cũ (_flat_2d gọi lại sau mỗi chỗ đổi nền), môi trường phẳng.
const SOIL_SHADER := preload("res://shaders/arena_soil.gdshader")
var _soil: ShaderMaterial
var _ravine: RavineArena   # Firework Grove: khu kiểu khe núi (concept arena_concept_ravine.png)
const EXIT_SCENE := preload("res://scenes/run/props/room_exit.tscn")
## Giữa khe hở mỗi vách (N, E, S, W): đường mòn chạy tới đây, đá lấp khe đứng ở đây
const GAP := [Vector2(0, -9.7 * ROOM_SCALE), Vector2(12.7 * ROOM_SCALE, 0), Vector2(0, 9.7 * ROOM_SCALE), Vector2(-12.7 * ROOM_SCALE, 0)]
## Quả anh đào bom boss ném (chiêu Mưa Bom)
const LOB_SCENE := preload("res://scenes/fx/lobbed_bomb.tscn")
const ICONS := {"firework": preload("res://assets/items/icon_blast_cherry.png"),
		"thunder": preload("res://assets/items/icon_lightning_corn.png")}
const ITEM_IDS := {"firework": &"blast_cherry", "thunder": &"lightning_corn"}
## Chảo Lửa: dọn xong một đợt (trước đợt kế, và lúc dọn sạch khu) -> mở Nắp Vung; vào khu (loại khu)
signal wave_cleared
signal zone_entered(type: String)
var _wave_n := 0
var region: RunRegion
## Đĩa Thế Giới: khu đang đứng (PlateData), -1 = chế độ chuỗi phòng cũ
var zone := -1
var _plate: PlateMap
var _look := -1   # vùng (WorldData) đang dựng hình
var _props: Array[Node3D] = []
var _ground_mat: ShaderMaterial
var _layout: RoomLayout
## Màu trời / sương / cỏ bình thường của vùng (để trả lại sau sân boss)
var _mood: Dictionary = {}
## Cây nguyên liệu trong khu hiện tại: {node, pos, kind, golden, hp, alive}
var _trees: Array = []
var _chop_test_t := 1.0
## Nguyên liệu văng ra đang bay / nằm chờ nhặt: {node, kind, golden, t}
var _drops: Array = []

var hg: Node           # horde_test
var horde: HordeManager
## Mỗi phòng: {cell: Vector2i, type: String, cleared: bool, visited: bool}
var rooms: Array = []
var cur := -1
var state := "idle"    # fighting / cleared / moving / done
var rooms_cleared := 0
# chủ phòng: điều khiển đợt quái
var _waves: Array = []           # mỗi phần tử: [số quái, tỉ lệ bắp, kích thước, hệ số máu]
var _wave_t := 0.0
var _grace := 0.0
var _boss := -1
var _boss_max := 1.0
var _boss_t := 0.0
var _minion_t := 0.0
var _boss_sync := 0.0
var _phases: Array[BossPhase] = []
var _phase_i := 0
var _invuln_t := 0.0
# Thế (poise): đầy thì boss gục, nhận thêm sát thương
var _poise := 0.0
var _poise_max := 100.0
var _poise_idle := 0.0
var _stagger_t := 0.0
var _stagger_n := 0
var _stagger_fx_t := 0.0
var _demo_t := 0.0
# quái tinh anh: id -> máu tối đa (chủ phòng), id -> thanh máu (mọi máy)
var _elites := {}
var _elite_bars := {}
var _elite_sync := 0.0
var _boss_cd := 2.0
var _boss_last := ""
var sealed: Array[String] = []   # chiêu boss bị khóa do Break bộ phận (Prime Cut)
var _dash_t := -1.0            # đang lao: thời gian còn lại
var _dash_from := Vector2.ZERO
var _dash_to := Vector2.ZERO
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _arena: BossArena
var _hidden: Array[Node3D] = []
var _move_cd := 0.0
var _hurt_in_room := false
## Anomaly ẩn trong khu hiện tại (WorldData): node, id; _anom_active = đang trong sự kiện
var _anom: Anomaly
var _anom_active := ""
var _anom_count := 0   # nhiệm vụ bí mật "Untouched": dọn khu không bị đánh trúng
# hình ảnh
var _doors: Array = [null, null, null, null]
## Đĩa Thế Giới: khe vách theo hướng N/E/S/W -> khu phía sau. -1 vách liền, -2 về Làng (lửa trại),
## -3 khe vừa bước vào nhưng không quay lại được (đá lấp sau lưng, không biển)
var _zone_exits: Array[int] = [-1, -1, -1, -1]
var _ui: CanvasLayer
var _minimap: Control
var _banner: Label
var _room_label: RichTextLabel
var _coin_label: Label
var _ticket: Control
var _ticket_menu: Label
var _ticket_rooms: Label
var _ticket_rooms_t: Label
var _ticket_order: Label
var _ticket_dash_y := 40.0
var _fade: ColorRect
var _boss_bar: TrailBar
var _boss_poise: TrailBar
var _poise_label: Label
var _boss_box: Control
var _boss_plaque: PanelContainer
var _elite_layer: Control
var _boss_name: Label


func _ready() -> void:
	GameState.player_hurt.connect(func(): _hurt_in_room = true)
	name = "FloorRun"
	add_to_group(&"floor_run")
	_build_ui()
	_outdoor_setup.call_deferred()


# =================================================================== CẢNH NGOÀI TRỜI
## Biến sân đá của horde_test thành vùng săn ngoài trời: thêm scene vùng (rừng, cỏ, trời),
## bỏ đuốc / tàn lửa / cột đá của hầm (cột đá giờ nằm trong scene bố cục của từng khu).
func _outdoor_setup() -> void:
	if region:
		return
	region = REGION_SCENE.instantiate()
	hg.add_child(region)
	_widen_room()
	for n in ["Torches", "EmberMotes", "Pillars"]:
		var nd := hg.get_node_or_null(n)
		if nd:
			nd.queue_free()
	var fl := hg.get_node_or_null("Floor") as MeshInstance3D
	if fl and region.ground_material:
		_ground_mat = region.ground_material.duplicate()
		fl.material_override = _ground_mat
	var we := hg.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and region.environment:
		_env = region.environment.duplicate(true)
		we.environment = _env
		_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial if _env.sky else null
	# vùng đang đi (bản đồ thế giới): tên, màu trời, màu cỏ
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--region="):
			WorldData.w().cur = arg.trim_prefix("--region=").to_int()
	_apply_look()
	var sun := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if sun:
		sun.rotation_degrees = region.sun_rotation


## Màu trời / cỏ / đất / vật trang trí theo vùng WorldData.cur(). Gọi lại khi sang khu thuộc vùng khác.
func _apply_look() -> void:
	_look = WorldData.cur()
	var wr := WorldData.region()
	region.region_name = wr.name
	if _sky_mat:
		_sky_mat.sky_top_color = wr.sky
		_sky_mat.sky_horizon_color = wr.horizon
	if _ground_mat:
		_ground_mat.set_shader_parameter(&"grass_a", wr.grass[0])
		_ground_mat.set_shader_parameter(&"grass_b", wr.grass[1])
	_dress_region.call_deferred()
	_region_ambient.call_deferred()
	_flat_2d.call_deferred()
	if _env:
		_env.adjustment_enabled = WorldData.cur() > 0
	if _env and WorldData.cur() > 0:
		# màu bình thường (user 2026-12-06 "nhìn tối quá"): ánh sáng môi trường trung tính, không giảm bão hoà
		_env.ambient_light_color = Color(0.9, 0.9, 0.92)
		_env.adjustment_enabled = false
		_env.adjustment_color_correction = null
		_env.volumetric_fog_albedo = Color(wr.horizon)
	if _sky_mat:
		_mood = {"top": _sky_mat.sky_top_color, "horizon": _sky_mat.sky_horizon_color}
	if _env:
		_mood["fog"] = _env.volumetric_fog_density
		_mood["fog_albedo"] = _env.volumetric_fog_albedo
	if _ground_mat:
		for k in ["grass_a", "grass_b", "dirt_amount"]:
			_mood[k] = _ground_mat.get_shader_parameter(k)


## Vùng khác Firework Grove: nền đất Wang riêng (PixelLab) + cây rừng thay bằng vật trang trí của vùng
## (Sprite3D đung đưa nhẹ theo gió). Firework Grove giữ nguyên scene gốc.
func _dress_region() -> void:
	var c := WorldData.cur()
	# dỡ đồ của vùng trước (sang khu khác vùng)
	for sp in _props:
		if is_instance_valid(sp):
			sp.queue_free()
	_props.clear()
	for n in ["Forest", "Bushes"]:
		var nd := region.get_node_or_null(n)
		if nd:
			for t in nd.get_children():
				if t is Node3D and not t is Sprite3D:
					t.visible = true
	if _ground_mat:
		_ground_mat.set_shader_parameter(&"use_tiles", false)
	_set_ravine(c == 0)
	if c <= 0:
		return
	if _ground_mat:
		var g := "res://assets/world/regions/textures/ground_%d.png" % c
		if ResourceLoader.exists(g):
			_ground_mat.set_shader_parameter(&"tiles", load(g))
			_ground_mat.set_shader_parameter(&"use_tiles", true)
	var props: Array[Texture2D] = []
	for k in ["a", "b"]:
		var pp: String = WorldData.region().get("props", "r%d" % c) + "_prop_%s.png" % k
		pp = "res://assets/world/regions/sprites/" + pp
		if ResourceLoader.exists(pp):
			props.append(load(pp))
	if props.is_empty():
		return
	var j := 0
	for n in ["Forest", "Bushes"]:
		var nd := region.get_node_or_null(n)
		if nd == null:
			continue
		for t in nd.get_children():
			var t3 := t as Node3D
			if t3 == null:
				continue
			# cùng luật mọi vật đứng trên đất: 0.036, chân chạm đất
			var sp := GroundSprite.make(props[j % props.size()])
			nd.add_child(sp)
			_props.append(sp)
			sp.position = Vector3(t3.position.x, 0.0, t3.position.z)
			t3.visible = false
			j += 1


## Khe núi (user duyệt concept 2026-12-06): nền đá lát/đất PixelLab, vách đá 3D, bỏ cây tròn + đá cầu cũ.
func _set_ravine(on: bool) -> void:
	var fl := hg.get_node_or_null("Floor") as MeshInstance3D
	if not on:
		if is_instance_valid(_ravine):
			_ravine.queue_free()
		_ravine = null
		if fl and _ground_mat and _ground_mat.shader == RAVINE_FLOOR and region.ground_material:
			_ground_mat = region.ground_material.duplicate()
			fl.material_override = _ground_mat
		_flat_2d()
		return
	if _ravine == null:
		_ravine = RAVINE_SCENE.instantiate()
		hg.add_child(_ravine)
	for n in ["Forest", "Bushes"]:
		var nd := region.get_node_or_null(n)
		if nd:
			for t in nd.get_children():
				if t is Node3D:
					t.visible = false
	var rub := hg.get_node_or_null("Rubble") as Node3D   # đá cuội cũ quanh sân
	if rub:
		rub.visible = false
	var walls := hg.get_node_or_null("Walls")
	if walls:
		for m in walls.find_children("*", "GeometryInstance3D", true, false):
			(m as Node3D).visible = false
	if fl and (_ground_mat == null or _ground_mat.shader != RAVINE_FLOOR):
		# nền bằng shader (đá nện + phiến mờ + nứt), không dùng ô vẽ sẵn
		_ground_mat = ShaderMaterial.new()
		_ground_mat.shader = RAVINE_FLOOR
		fl.material_override = _ground_mat
	if _env:
		# ánh sáng khe núi: môi trường dịu lạnh, nắng ấm rọi giữa sân, bớt sương mờ, bloom cho đòn đánh
		_env.ambient_light_color = Color(0.62, 0.72, 0.85)
		_env.ambient_light_energy = 0.8
		_env.volumetric_fog_enabled = false   # sương + GI làm ảnh đục sữa
		_env.fog_enabled = false
		_env.glow_enabled = true
		_env.glow_intensity = 0.9
		_env.glow_bloom = 0.0   # chỉ chỗ thật sáng (lửa, đòn đánh) mới toả
		_env.glow_hdr_threshold = 1.1
		_mood["fog"] = _env.volumetric_fog_density
		# ánh sáng thật (user 2026-12-06 "không realistic, đổ bóng tệ"): AgX, GI dội từ vách (SDFGI),
		# che khuất SSAO + SSIL, môi trường lấy từ trời
		_env.tonemap_mode = Environment.TONE_MAPPER_AGX
		_env.tonemap_exposure = 1.05
		_env.tonemap_white = 4.0
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_sky_contribution = 1.0
		_env.ambient_light_energy = 0.6
		_env.sdfgi_enabled = true
		_env.sdfgi_use_occlusion = true
		_env.sdfgi_energy = 1.1
		_env.sdfgi_cascades = 4
		_env.sdfgi_min_cell_size = 0.15
		_env.ssao_enabled = true
		_env.ssao_radius = 1.6
		_env.ssao_intensity = 2.2
		_env.ssao_power = 1.6
		_env.ssao_detail = 0.8
		_env.ssil_enabled = true
		_env.ssil_radius = 4.0
		_env.ssil_intensity = 1.0
	var sun := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if sun:
		# nắng chiều thấp từ trên-trái: bóng dài; bóng sắc ở chân, nhoè dần ra xa (angular distance)
		sun.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = 36.0
		sun.directional_shadow_blend_splits = true
		sun.light_angular_distance = 1.4
		sun.shadow_opacity = 1.0
		sun.shadow_blur = 1.0
		sun.shadow_bias = 0.03
		sun.shadow_normal_bias = 1.0
	if cur >= 0 and cur < rooms.size():
		_ravine.build([_doors[0] != null, _doors[1] != null, _doors[2] != null, _doors[3] != null],
				rooms[cur].cell.x * 7919 + rooms[cur].cell.y * 104729)
	_flat_2d()


## Style 2D pixel: sàn đất phẳng + bỏ ánh sáng thật / hậu kỳ / cỏ 3D. Gọi sau mọi chỗ dựng môi trường.
func _flat_2d() -> void:
	# bóng đồng bộ với làng: bóng sprite thật, mép sắc (không PCSS / nhoè), phủ kín khung camera vuông góc
	var sun := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if sun:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 48.0
		sun.light_angular_distance = 0.0
		sun.shadow_opacity = 1.0
		sun.shadow_blur = 0.0
		sun.shadow_bias = 0.04
		sun.shadow_normal_bias = 1.2
	var fl := hg.get_node_or_null("Floor") as MeshInstance3D
	if fl:
		if _soil == null:
			_soil = ShaderMaterial.new()
			_soil.shader = SOIL_SHADER
		fl.material_override = _soil   # _ground_mat cũ vẫn nhận tham số nhưng không còn hiện ra
		# vách 3D đã ẩn: sàn phải trải kín khung hình, không lộ trời ở mép
		var pm := fl.mesh as PlaneMesh
		if pm and pm.size.x < 90.0:
			pm = pm.duplicate()
			pm.size = Vector2(maxf(pm.size.x, 90.0), maxf(pm.size.y, 70.0))
			fl.mesh = pm
	if _env:
		_env.glow_enabled = false
		_env.ssao_enabled = false
		_env.ssil_enabled = false
		_env.sdfgi_enabled = false
		_env.volumetric_fog_enabled = false
		_env.fog_enabled = false
		_env.adjustment_enabled = false
		_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_env.tonemap_exposure = 1.0
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.9, 0.9, 0.92)
		_env.ambient_light_energy = 0.85
	if is_instance_valid(_ravine):
		# vách khe núi là khối 3D: ẩn đi, mép sân do hàng trang trí sprite (dương xỉ, đèn lồng, đá) đánh dấu
		for m in _ravine.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visible = false
	if region:
		for n in ["Grass", "Pollen"]:   # cỏ lá 3D + phấn hoa mờ: không hợp sàn phẳng
			var nd := region.get_node_or_null(n) as Node3D
			if nd:
				nd.visible = false


## Vài cụm trang trí của vùng nằm sát mép sân (cố định theo ô bản đồ), đung đưa nhẹ
func _room_decor(idx: int) -> void:
	var c := WorldData.cur()
	if c <= 0:
		return
	var texs: Array[Texture2D] = []
	for k in ["a", "b"]:
		var pp := "res://assets/world/regions/sprites/%s_prop_%s.png" % [WorldData.region().get("props", "r%d" % c), k]
		if ResourceLoader.exists(pp):
			texs.append(load(pp))
	if texs.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = rooms[idx].cell.x * 7919 + rooms[idx].cell.y * 104729 + c
	for n in rng.randi_range(3, 5):
		var ang := rng.randf() * TAU
		var p := Vector2(cos(ang) * 11.5 * ROOM_SCALE, sin(ang) * 8.0 * ROOM_SCALE)
		var sp := GroundSprite.make(texs[rng.randi() % texs.size()])
		sp.add_to_group(&"room_decor")
		hg.add_child(sp)
		sp.global_position = Vector3(p.x, 0, p.y)


# =================================================================== BẢN ĐỒ
## Chủ phòng: sinh bản đồ bằng cách "bò" ngẫu nhiên từ phòng đầu, boss ở phòng xa nhất.
func generate(seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	var guard := 0
	while cells.size() < ROOM_COUNT and guard < 500:
		guard += 1
		var from: Vector2i = cells[rng.randi() % cells.size()]
		var c: Vector2i = from + DIRS[rng.randi() % 4]
		if c in cells:
			continue
		# tránh bản đồ thành một khối vuông: ô mới chỉ được chạm tối đa 2 ô cũ
		var touch := 0
		for d in DIRS:
			if (c + d) in cells:
				touch += 1
		if touch > 1 and rng.randf() < 0.7:
			continue
		cells.append(c)
	# khoảng cách từ phòng đầu (BFS)
	var dist := {Vector2i.ZERO: 0}
	var q: Array[Vector2i] = [Vector2i.ZERO]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		for d in DIRS:
			var n: Vector2i = c + d
			if n in cells and not dist.has(n):
				dist[n] = dist[c] + 1
				q.append(n)
	var far := Vector2i.ZERO
	for c in cells:
		if dist[c] > dist[far]:
			far = c
	var pool := ["camp", "pantry", "elite", "elite"]
	rooms.clear()
	for c in cells:
		var t := "hunt"
		if c == Vector2i.ZERO:
			t = "start"
		elif c == far:
			t = "boss"
		elif not pool.is_empty() and dist[c] >= 2 and rng.randf() < 0.55:
			t = pool.pop_back()
		rooms.append({"cell": c, "type": t, "cleared": false, "visited": false, "depth": dist[c]})
	# kiểm thử: --boss-first đặt boss ngay cạnh lối vào
	if "--boss-first" in OS.get_cmdline_user_args():
		for r in rooms:
			if r.type == "boss":
				r.type = "hunt"
		for r in rooms:
			if dist[r.cell] == 1:
				r.type = "boss"
				break


func _map_data() -> Array:
	var out: Array = []
	for r in rooms:
		out.append([r.cell.x, r.cell.y, r.type, r.cleared, r.visited, r.depth])
	return out


func _load_map(data: Array) -> void:
	rooms.clear()
	for d in data:
		rooms.append({"cell": Vector2i(d[0], d[1]), "type": d[2], "cleared": d[3], "visited": d[4], "depth": d[5]})


func _neighbor(idx: int, dir: int) -> int:
	var c: Vector2i = rooms[idx].cell + DIRS[dir]
	for i in rooms.size():
		if rooms[i].cell == c:
			return i
	return -1


## Chủ phòng: bắt đầu tầng.
func begin() -> void:
	multiplayer.peer_connected.connect(_on_peer_joined)
	if "--rooms" in OS.get_cmdline_user_args():
		generate(randi())   # chuỗi phòng cũ (kiểm thử)
		_enter_room.rpc(_map_data(), 0, -1)
		return
	var z := PlateData.run_start
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--zone="):
			z = arg.trim_prefix("--zone=").to_int()
	if z < 0:
		z = 0
	if PlateData.run_start != z:
		PlateData.start_run(z)
	_enter_zone.rpc(z, -1)


## Người chơi vào muộn: gửi bản đồ + khu đang đứng cho riêng máy đó.
func _on_peer_joined(id: int) -> void:
	if zone >= 0:
		_enter_zone.rpc_id(id, zone, -1)
	elif cur >= 0:
		_enter_room.rpc_id(id, _map_data(), cur, -1)


## Vào một khu của Đĩa Thế Giới: một sân mở, một mục tiêu. Vùng -> loài quái + hình; vòng -> độ khó.
## from_dir: khe vách vừa bước qua ở khu trước (-1 = vào thẳng giữa sân).
@rpc("authority", "call_local", "reliable")
func _enter_zone(z: int, from_dir: int) -> void:
	zone = z
	if PlateData.route.is_empty() or PlateData.route[-1] != z:
		PlateData.route.append(z)
		var n := PlateData.route.size()
		if n >= 2 and PlateData.is_pair(PlateData.route[n - 2], z) and PlateData.pairs() <= PlateData.MAX_PAIRS:
			_pair_step(PlateData.route[n - 2], z)
	horde.kind_pool = PlateData.kind_pool(z)
	WorldData.w().cur = PlateData.LOOK[PlateData.flavor(z)]
	if region:
		region.region_name = PlateData.zone_name(z)
	rooms = [{"cell": Vector2i(z, 0), "type": PlateData.objective(z), "cleared": false, "visited": false,
			"depth": PlateData.ring(z)}]
	_enter_room(_map_data(), 0, from_dir)
	if "--journal-test" in OS.get_cmdline_user_args():   # kiểm thử: giả lập phím B sau 4 giây
		get_tree().create_timer(4.0).timeout.connect(func():
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_B
			ev.pressed = true
			Input.parse_input_event(ev))
	if multiplayer.is_server() and "--plate-test" in OS.get_cmdline_user_args():
		get_tree().create_timer(2.0).timeout.connect(_open_plate)


# =================================================================== VÀO PHÒNG
@rpc("authority", "call_local", "reliable")
func _enter_room(map: Array, idx: int, from_dir: int) -> void:
	_load_map(map)
	state = "moving"
	var slide := from_dir >= 0 and cam_rig_bounds_ok()
	var shot: ImageTexture = null
	if slide:
		shot = await _grab_frame()
	else:
		await _fade_to(1.0, 0.25)
	cur = idx
	rooms[idx].visited = true
	var t: String = rooms[idx].type
	var info: Dictionary = ROOM_INFO[t]
	var entry_d := (from_dir + 2) % 4 if from_dir >= 0 else -1
	_dress_room(idx, t, entry_d)
	zone_entered.emit(t)
	# đặt người chơi của máy mình ở khe vừa bước vào (phía đối diện), rồi bước vào sân
	var lp: Node3D = hg.local_player()
	var walk_from := Vector3.ZERO
	var walk_to := Vector3.ZERO
	if entry_d >= 0:
		var g: Vector2 = GAP[entry_d]
		walk_from = Vector3(g.x, 0, g.y) * 0.86
		walk_to = Vector3(g.x, 0, g.y) * 0.7
	if lp:
		lp.global_position = walk_from
		lp.set(&"net_pos", walk_from)
		lp.set(&"velocity", Vector3.ZERO)
	var title: String = info.name
	if zone >= 0:
		title = PlateData.zone_name(zone)
		region.region_name = title
	_room_label.text = "[center]%s[/center]" % title
	_update_ticket()
	if "--perf-log" in OS.get_cmdline_user_args():
		print("ROOM enter ", idx, " ", t, " cleared=", rooms[idx].cleared)
		if zone >= 0:
			print("ZONE ", zone, " exits=", _zone_exits, " next=", PlateData.next(zone))
	_minimap.queue_redraw()
	if multiplayer.is_server():
		_start_room(idx)
	if slide:
		await _slide_in(shot, from_dir, lp, walk_from, walk_to)
	else:
		await _fade_to(0.0, 0.3)
	# lối vừa đi qua: đá trồi lên lấp lại sau lưng (trừ khi khu này là ngõ cụt đã dọn)
	if entry_d >= 0 and _doors[entry_d] and cur == idx:
		_doors[entry_d].set_blocked(not _exit_open(idx, entry_d), true)
	if zone >= 0:
		_show_banner("%s  ·  %s" % [title, OBJ_TEXT.get(t, "")], DishDB.FLAVORS[PlateData.flavor(zone)].color)
		_prep_hint()
	else:
		_show_banner(info.name, info.color)


## Chụp khung hình hiện tại (không có HUD) để trượt ra khỏi màn hình khi sang khu mới.
func _grab_frame() -> ImageTexture:
	var hidden: Array[CanvasLayer] = []
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl.visible:
			cl.visible = false
			hidden.append(cl)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for cl in hidden:
		cl.visible = true
	return ImageTexture.create_from_image(img)


## Camera đi theo người chơi sang màn hình mới: khung cũ trượt đi, khu mới trượt vào cùng tốc độ.
func _slide_in(shot: ImageTexture, dir: int, lp: Node3D, walk_from: Vector3, walk_to: Vector3) -> void:
	var rig := hg.get(&"cam_rig") as Node3D
	var cam := rig.get_node(^"Camera3D") as Camera3D
	var r: Rect2 = rig.get(&"bounds")
	var final := Vector3(clampf(walk_to.x, r.position.x, r.end.x), 0.0, clampf(walk_to.z, r.position.y, r.end.y))
	var d3 := Vector3(DIRS[dir].x, 0, DIRS[dir].y)
	var vp := get_viewport().get_visible_rect().size
	# bao nhiêu pixel màn hình cho 1 mét theo hướng đi
	var sd := cam.unproject_position(rig.global_position + d3) - cam.unproject_position(rig.global_position)
	var screen_len := vp.y if dir % 2 == 0 else vp.x
	var world_len := screen_len / maxf(sd.length(), 1.0)
	var u := sd.normalized()
	var layer := CanvasLayer.new()
	layer.layer = -1   # trên thế giới 3D, dưới HUD
	add_child(layer)
	var tr := TextureRect.new()
	tr.texture = shot
	tr.size = vp
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tr)
	rig.set(&"hold", true)
	var step := func(t: float) -> void:
		tr.position = -u * screen_len * t
		rig.global_position = final - d3 * world_len * (1.0 - t)
		if is_instance_valid(lp):
			var p := walk_from.lerp(walk_to, t)
			lp.global_position = p
			lp.set(&"net_pos", p)
	var tw := create_tween()
	tw.tween_method(step, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	rig.set(&"hold", false)
	layer.queue_free()


## Đặt bố cục giữa sân + màu nắng theo loại khu; dựng cổng.
func _dress_room(idx: int, t: String, entry_d := -1) -> void:
	if region == null:
		_outdoor_setup()
	elif _look != WorldData.cur():
		_apply_look()
	if _layout:
		_layout.queue_free()
		_layout = null
	# sân thoáng: bỏ 4 cột đá giữa sân; thay bằng vài cụm trang trí của vùng sát mép (không chắn đường)
	horde.pillars = []
	get_tree().call_group(&"room_decor", &"queue_free")
	if t != "boss":
		_room_decor(idx)
	if t == "camp" or (t == "start" and "--camp-demo" in OS.get_cmdline_user_args()):
		# lửa trại (PixelLab, đèn có bóng: sprite đứng gần đổ bóng toả ra từ lửa)
		var fire := preload("res://scenes/run/props/campfire.tscn").instantiate()
		fire.add_to_group(&"room_decor")
		hg.add_child(fire)
		fire.global_position = Vector3(1.6, 0.0, -1.2)
	var moon := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if moon:
		# màu nắng theo loại khu, nhuộm thêm màu chân trời của vùng (bản đồ thế giới)
		var sc: Color = region.sun_colors.get(t, region.sun_colors.get("default", Color.WHITE))
		moon.light_color = sc.lerp(sc * Color(WorldData.region().horizon), 0.6)
		moon.light_energy = 1.15 if t in ["boss", "elite"] else 1.35
		if is_instance_valid(_ravine):
			moon.light_color = Color(1.0, 0.86, 0.68)   # nắng chiều ấm lọt xuống khe
			moon.light_energy = 1.45
	if _ground_mat:
		_ground_mat.set_shader_parameter("seed", float(rooms[idx].cell.x * 37 + rooms[idx].cell.y * 91))
	_clear_trees()
	_boss_arena(t == "boss")
	if zone >= 0:
		_plan_zone_exits(zone, entry_d)
	for d in 4:
		if _doors[d]:
			_doors[d].queue_free()
			_doors[d] = null
		if zone >= 0:
			if _zone_exits[d] != -1:
				_doors[d] = _make_zone_door(d, _zone_exits[d])
			continue
		var n := _neighbor(idx, d)
		if n >= 0:
			_doors[d] = _make_door(d, rooms[n].type)
			_doors[d].show_info = not rooms[n].visited
	_set_doors_open(false)
	# khe vừa bước vào để trống lúc đi vào; đá lấp sau lưng khi camera tới nơi
	if entry_d >= 0 and _doors[entry_d]:
		_doors[entry_d].set_blocked(false)
	_carve_gaps()
	if is_instance_valid(_ravine):
		_ravine.build([_doors[0] != null, _doors[1] != null, _doors[2] != null, _doors[3] != null],
				rooms[idx].cell.x * 7919 + rooms[idx].cell.y * 104729)
		_flat_2d()
	if _ground_mat:
		var ex := Vector4.ZERO
		for d in 4:
			if _doors[d]:
				ex[d] = 1.0
		_ground_mat.set_shader_parameter("exits", ex)
		_ground_mat.set_shader_parameter("gap", Vector2(GAP[1].x, GAP[2].y))


## Ẩn đá của vách ở chỗ có lối ra để đường mòn chạy qua khe; chỗ không có lối thì vách liền.
func _carve_gaps() -> void:
	var walls := hg.get_node_or_null("Walls")
	if walls == null or is_instance_valid(_ravine):
		return
	for s in walls.find_children("*", "Sprite3D", true, false):
		var p := Vector2((s as Node3D).global_position.x, (s as Node3D).global_position.z)
		var show := true
		for d in 4:
			if _doors[d] == null:
				continue
			var n := Vector2(DIRS[d])
			var g: Vector2 = GAP[d]
			if p.dot(n) > g.dot(n) - 2.5 and absf(p.dot(n.orthogonal())) < 2.4:
				show = false
		(s as Node3D).visible = show


## Chủ phòng: quái theo loại phòng.
func _start_room(idx: int) -> void:
	get_tree().call_group(&"room_waypoint", &"queue_free")
	if is_instance_valid(_anom):
		_anom.queue_free()
	_anom_active = ""
	horde.clear_all()
	hg.call(&"clear_room_fx")
	_boss = -1
	_waves.clear()
	_elites.clear()
	_elite_ui.rpc(PackedInt32Array(), PackedFloat32Array())
	var r: Dictionary = rooms[idx]
	var depth: int = r.depth
	if not r.cleared or r.type == "pantry":
		_roll_trees(r)
	if r.cleared:
		state = "cleared"
		return
	match r.type:
		# GDD v3: mỗi lúc 6–20 con, 2–3 đợt; đợt cuối của bãi dọn có 1 tinh anh (phần tử thứ 5 = số tinh anh kèm)
		"hunt":
			var n := 7 + depth
			_waves = [[n, 0.25, 1.0, 1.0], [n + 3, 0.35, 1.0, 1.0], [mini(n + 6, 19), 0.45, 1.0, 1.1, 1]]
		"elite":
			_waves = [[8 + depth, 0.3, 1.0, 1.0], [3, 0.5, 1.7, 9.0], [mini(10 + depth, 17), 0.4, 1.0, 1.2, 1]]
		"harvest":
			_waves = [[6 + depth, 0.3, 1.0, 1.0], [mini(9 + depth, 20), 0.4, 1.0, 1.1]]
		"boss":
			_waves = [[1, 0.0, 3.0, 55.0]]  # 3.0 = sheet 96 px trên khung 32 px, đúng 1:1
			_phase_i = 0
			_invuln_t = 0.0
			_poise = 0.0
			_stagger_t = 0.0
			_stagger_n = 0
			_boss_cd = 2.5
			_boss_last = ""
			_dash_t = -1.0
		"start", "camp", "pantry":
			if r.type == "start" and "--elite-demo" in OS.get_cmdline_user_args():
				_waves = [[8, 0.5, 1.7, 9.0]]   # test: 8 tinh anh ngay phòng đầu để xem sprite
			else:
				_room_cleared_host(idx)
				return
	state = "fighting"
	if zone >= 0 and "--zone-clear" in OS.get_cmdline_user_args():
		# kiểm thử: khu tự dọn sau 3 giây (xem luồng chọn khu)
		var zz := zone
		get_tree().create_timer(3.0).timeout.connect(func():
			if state == "fighting" and zone == zz:
				horde.clear_all()
				_room_cleared_host(idx))
	_hurt_in_room = false
	_wave_n = 0
	_wave_t = 1.2
	_grace = 0.0


func _physics_process(delta: float) -> void:
	_move_cd -= delta
	if cur < 0:
		return
	if multiplayer.is_server() and state == "fighting":
		_host_fight(delta)
	if multiplayer.is_server():
		_carry_tick(delta)
	_update_drops(delta)
	_anomaly_tick()
	if multiplayer.is_server() and "--chop-test" in OS.get_cmdline_user_args():
		_chop_test_t -= delta
		if _chop_test_t <= 0.0:
			_chop_test_t = 0.4
			for tr in _trees:
				if tr.alive:
					hit_trees(tr.pos, 0.1)
					break
	if state == "cleared":
		_peek_exit()
		_check_doors()
		_auto_door(delta)


func _host_fight(delta: float) -> void:
	_wave_t -= delta
	_grace -= delta
	# đợt tiếp theo: khi đợt hiện tại còn ≤ 2 con, hoặc hết giờ chờ
	if not _waves.is_empty() and (_wave_t <= 0.0 or (horde.alive_count <= 2 and _grace <= 0.0)):
		var w: Array = _waves.pop_front()
		_wave_n += 1
		if _wave_n > 1 and rooms[cur].type != "boss":
			_wave_done.rpc()
		var hpk: float = PlateData.RING_HP[PlateData.ring(zone) - 1] if zone >= 0 else float(WorldData.region().hp)
		# chơi chung: quái đông hơn, khoẻ hơn (người thử: hai người chém bừa vẫn thắng) -> phải canh Món Tiệc
		var extra := multiplayer.get_peers().size() if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) else 0
		if "--coop-scale" in OS.get_cmdline_user_args():
			extra = 1
		hpk *= 1.0 + 0.6 * extra
		var ids := horde.spawn_group(int(round(w[0] * (1.0 + 0.7 * extra))), w[1], w[2], w[3] * hpk)
		if (rooms[cur].type == "elite" or _anom_active != "") and w[2] > 1.5:
			for i in ids:
				_elites[i] = horde.hp[i]
		if w.size() > 4:
			var el := horde.spawn_group(w[4], 0.5, 1.7, 9.0 * hpk)
			for i in el:
				_elites[i] = horde.hp[i]
			ids.append_array(el)
		if rooms[cur].type == "boss" and _boss < 0 and ids.size() > 0:
			_boss = ids[0]
			if _arena and _arena.boss_kind >= 0:
				horde.kind[_boss] = _arena.boss_kind
			_boss_max = horde.hp[_boss]
			horde.boss_idx = _boss
			_phases = _arena.phases.duplicate() if _arena and not _arena.phases.is_empty() else [BossPhase.new()]
			_poise_max = _arena.poise_max if _arena else 100.0
			_raise_shield()
			var marks := PackedFloat32Array()
			for k in range(1, _phases.size()):
				marks.append(_phases[k].at)
			_boss_begin.rpc(_arena.boss_name if _arena else "Boss", marks)
			for m in _mechanics():
				m.begin(self, _boss, _boss_max)
		_wave_t = 20.0
		_grace = 1.5
		_fx_spawn.rpc(_spawn_points(ids))
	if not _elites.is_empty():
		_elite_tick(delta)
	if rooms[cur].type == "boss" and _boss >= 0:
		_boss_ai(delta)
		return
	if rooms[cur].type == "harvest" and _trees.any(func(tr): return tr.alive):
		return   # mục tiêu: chặt hết cây
	if _waves.is_empty() and horde.alive_count == 0 and _grace <= 0.0:
		if _anom_active != "":
			_anomaly_done.rpc(_anom_active)
		else:
			_room_cleared_host(cur)


## Boss: cứ 3.5 giây đập xuống (báo trước bằng vòng đỏ), cứ 7 giây gọi thêm lính.
func _boss_ai(delta: float) -> void:
	if horde.state[_boss] != 1:
		# boss gục: quét sạch lính còn lại
		for i in horde.high:
			if horde.state[i] == 1:
				horde.hit_one(i, 99999.0)
		_boss_ui.rpc(false, 0.0, 0.0, 0.0, false)
		for m in _mechanics():
			m.end()
		_boss = -1
		_stagger_t = 0.0
		sealed.clear()
		if _shield_max > 0.0:
			_shield_fx.rpc(false, -1, "", Color.WHITE)
		_shield_max = 0.0
		horde.boss_shield = 0.0
		horde.boss_idx = -1
		horde.boss_stagger_mult = 1.0
		_room_cleared_host(cur)
		return
	var ph: BossPhase = _phases[_phase_i]
	_minion_t += delta
	_poise_tick(delta)
	if "--boss-demo" in OS.get_cmdline_user_args():
		_demo_t -= delta
		if _demo_t <= 0.0:
			_demo_t = 1.1
			horde.boss_poise_k = 1.0
			horde.hit_one(_boss, 110.0)
	# bất tử khi chuyển phase
	if _invuln_t > 0.0:
		_invuln_t -= delta
		if _invuln_t <= 0.0:
			horde.boss_stagger_mult = _arena.stagger_dmg_mult if _stagger_t > 0.0 and _arena else 1.0
			_raise_shield()
	elif _phase_i + 1 < _phases.size() and horde.hp[_boss] <= _boss_max * _phases[_phase_i + 1].at:
		_next_phase()
		ph = _phases[_phase_i]
	_boss_sync -= delta
	if _boss_sync <= 0.0:
		_boss_sync = 0.1
		var st := _stagger_t / (_arena.stagger_time if _arena else 4.0)
		_boss_ui.rpc(true, horde.hp[_boss] / _boss_max, _poise / _poise_max, st, _invuln_t > 0.0)
		if _shield_max > 0.0:
			_shield_ui.rpc(horde.boss_shield / _shield_max)
	if _shield_max > 0.0 and horde.boss_shield <= 0.0:
		# KHIÊN VỠ: boss gục ngay (đầy thế), mở cửa dồn sát thương
		_shield_max = 0.0
		_poise = _poise_max
		_shield_fx.rpc(false, _boss, "SHIELD BROKEN!", Color(1.0, 0.95, 0.75))
	# cơ chế riêng của boss (node con của sân boss)
	var blocked := _stagger_t > 0.0 or _invuln_t > 0.0
	for m in _mechanics():
		m.host_tick(delta)
		blocked = blocked or m.blocks_skills()
	if _dash_t >= 0.0:
		_dash_t -= delta
		var k := clampf(1.0 - _dash_t / 0.35, 0.0, 1.0)
		horde.pos[_boss] = _dash_from.lerp(_dash_to, k)
		if _dash_t < 0.0:
			_boss_hit_line(_dash_from, _dash_to, 1.1)
			_impact.rpc(_dash_to, 2.0, 3)
	elif not blocked:
		_boss_cd -= delta
		if _boss_cd <= 0.0:
			_boss_cast()
	if _minion_t >= ph.minion_every:
		_minion_t = 0.0
		_fx_spawn.rpc(_spawn_points(horde.spawn_group(ph.minion_count, 0.3, 1.0, 1.0)))


## Phase hiện tại của boss (1 = phase đầu). Cơ chế boss (vd. FusePits) đọc để mạnh lên.
func boss_phase() -> int:
	return _phase_i + 1


## Thế của boss (chủ phòng): đòn trúng dồn lên, ngừng đánh thì tụt; đầy thì boss gục.
func _poise_tick(delta: float) -> void:
	var gain := horde.boss_poise_in
	horde.boss_poise_in = 0.0
	horde.boss_poise_k = 1.0
	var a := _arena
	if _stagger_t > 0.0:
		_stagger_t -= delta
		horde.frozen_t[_boss] = maxf(horde.frozen_t[_boss], 0.15)
		_stagger_fx_t -= delta
		if _stagger_fx_t <= 0.0:
			_stagger_fx_t = 0.5
			_stagger_fx.rpc(horde.pos[_boss], false)
		if _stagger_t <= 0.0:
			_end_stagger()
		return
	if _invuln_t > 0.0:
		return
	if gain > 0.0:
		_poise += gain
		_poise_idle = 0.0
	else:
		_poise_idle += delta
		if _poise_idle > (a.poise_decay_delay if a else 1.5):
			_poise = maxf(0.0, _poise - (a.poise_decay if a else 14.0) * delta)
	if _poise >= _poise_max:
		_poise = _poise_max
		_stagger_t = a.stagger_time if a else 4.0
		_stagger_n += 1
		_stagger_fx_t = 0.5
		_dash_t = -1.0
		horde.boss_stagger_mult = a.stagger_dmg_mult if a else 1.5
		_stagger_fx.rpc(horde.pos[_boss], true)
		if "--boss-demo" in OS.get_cmdline_user_args():
			print("BOSS staggered #%d hp=%.0f%%" % [_stagger_n, horde.hp[_boss] / _boss_max * 100.0])


## Khiên boss (chủ phòng): bật theo BossPhase.shield khi phase bắt đầu (sau thời gian bất tử).
var _shield_max := 0.0
var _shield_node: BossShield
const BOSS_SHIELD := preload("res://scenes/fx/boss_shield.tscn")
const SHIELD_HINT := {"frost": "Frost breaks it", "fire": "Fire breaks it", "cuts": "Hit its weak points", "any": ""}


func _raise_shield() -> void:
	var ph: BossPhase = _phases[_phase_i]
	if ph.shield <= 0.0 or _boss < 0:
		return
	_shield_max = ph.shield * _boss_max
	horde.boss_shield = _shield_max
	horde.boss_shield_key = ph.shield_break
	var hint: String = SHIELD_HINT.get(ph.shield_break, "")
	_shield_fx.rpc(true, _boss, ph.shield_name.to_upper() + (" - " + hint if hint != "" else ""), ph.shield_color)


@rpc("authority", "call_local", "reliable")
func _shield_fx(on: bool, idx: int, text: String, col: Color) -> void:
	if on:
		if is_instance_valid(_shield_node):
			_shield_node.queue_free()
		_shield_node = BOSS_SHIELD.instantiate()
		hg.add_child(_shield_node)
		_shield_node.setup(horde, idx, col)
	elif is_instance_valid(_shield_node):
		_shield_node.shatter()
		if idx >= 0:
			var p: Vector2 = horde.pos[idx]
			FX.explosion(hg, Vector3(p.x, 1.6, p.y), 2.2, Color(1.0, 0.97, 0.85), col)
	if text != "":
		_show_banner(text, col if on else Color(1.0, 0.95, 0.75))


# ================================================================== NHẤC BOM (F)
## F tay không: nhấc bom gần chân (hạt pháo ngòi của boss, bom rơi) lên đầu.
## F lần nữa: ném vòng cung tới chỗ trỏ (tự bám quái gần đó), nổ AOE + cháy, mòn mọi loại khiên mạnh.
## Cầm quá CARRY_TIME giây: bom nổ trong tay (trúng cả đồng đội đứng gần).
const CARRY_TIME := 4.0
const THROW_RANGE := 7.5
const THROW_TIME := 0.6
const BOMB_RADIUS := 2.6
const BOMB_DMG := 45.0
const LOBBED := preload("res://scenes/fx/lobbed_bomb.tscn")
const SEED_TEX := preload("res://assets/characters/boss/firework_seed.png")
var _carry := {}                      # máy chủ: peer -> giây còn lại
var loose_bombs: Array[Vector2] = []  # máy chủ: bom nằm đất nhặt được
var _carry_vis := {}                  # mọi máy: peer -> [Sprite3D, giây còn lại]
var _loose_vis: Array[Sprite3D] = []
var _bomb_test_t := 2.0


## Máy khách gửi F lên chủ phòng.
@rpc("any_peer", "call_remote", "reliable")
func _req_lift(at: Vector2, to: Vector2) -> void:
	if multiplayer.is_server():
		lift_press(multiplayer.get_remote_sender_id(), at, to)


## Máy chủ: người chơi `peer` đứng ở `at` bấm F, trỏ tới `to`.
func lift_press(peer: int, at: Vector2, to: Vector2) -> void:
	to = _throw_target(at, to)
	for m in _mechanics():
		if m.throw_held(peer, at, to):
			return
	if _carry.has(peer):
		_carry.erase(peer)
		_carry_fx.rpc(peer, 0.0)
		throw_arc(peer, at, to, bomb_blast.bind(to, peer))
		return
	for m in _mechanics():
		if m.lift(peer, at):
			_give_bomb(peer)
			return
	for k in loose_bombs.size():
		if loose_bombs[k].distance_to(at) <= 1.3:
			loose_bombs.remove_at(k)
			_loose_fx.rpc(PackedVector2Array(loose_bombs))
			_give_bomb(peer)
			return


## Chỗ rơi: tối đa THROW_RANGE, trong sân; bám vào boss / quái gần điểm trỏ.
func _throw_target(at: Vector2, to: Vector2) -> Vector2:
	var v := to - at
	if v.length() > THROW_RANGE:
		to = at + v.normalized() * THROW_RANGE
	to = to.clamp(-horde.arena_half, horde.arena_half)
	if _boss >= 0 and horde.state[_boss] == 1 and horde.pos[_boss].distance_to(to) <= 2.5:
		return horde.pos[_boss]
	var near := horde.nearest_alive(to, 1, 1.5, PackedInt32Array())
	return horde.pos[near[0]] if near.size() > 0 else to


func _give_bomb(peer: int) -> void:
	_carry[peer] = CARRY_TIME
	_carry_fx.rpc(peer, CARRY_TIME)


## Máy chủ: bom bay vòng cung (mọi máy thấy), tới nơi gọi `done`.
func throw_arc(peer: int, from: Vector2, to: Vector2, done: Callable) -> void:
	_throw_fx.rpc(from, to)
	get_tree().create_timer(THROW_TIME).timeout.connect(done)
	if "--mech-log" in OS.get_cmdline_user_args():
		print("BOMB throw peer=", peer, " to=", to)


## Máy chủ: vụ nổ bom ném: AOE + cháy, chỉ trúng quái; khiên boss mòn x4 (khiên lửa x6).
func bomb_blast(at: Vector2, peer := 1) -> void:
	horde.dmg_owner = peer
	horde.shield_blast = true
	horde.apply_hit(at, Vector2.ZERO, BOMB_RADIUS, BOMB_DMG, 8.0, 4.0)
	horde.shield_blast = false
	hit_trees(at, BOMB_RADIUS)
	_bomb_fx.rpc(at)


## Máy chủ: đếm giờ bom đang cầm.
func _carry_tick(delta: float) -> void:
	if "--bomb-test" in OS.get_cmdline_user_args():
		_bomb_test_tick(delta)
	if _carry.is_empty():
		return
	for peer in _carry.keys():
		_carry[peer] -= delta
		var pl := _peer_player(peer)
		if pl == null or pl.get(&"dead"):
			_carry.erase(peer)
			_carry_fx.rpc(peer, 0.0)
		elif _carry[peer] <= 0.0:
			# cầm quá lâu: nổ trong tay
			_carry.erase(peer)
			_carry_fx.rpc(peer, 0.0)
			var at := Vector2(pl.global_position.x, pl.global_position.z)
			_boss_hurt_if(func(pp: Vector2) -> bool: return pp.distance_to(at) <= 1.8)
			bomb_blast(at, peer)


func _peer_player(peer: int) -> Node3D:
	for pl in hg.call(&"_players"):
		if int(pl.get(&"peer_id")) == peer:
			return pl
	return null


## Thử nghiệm --bomb-test: thả bom dưới chân, nhấc lên, ném vào boss (hoặc quái gần nhất).
func _bomb_test_tick(delta: float) -> void:
	_bomb_test_t -= delta
	if _bomb_test_t > 0.0:
		return
	_bomb_test_t = 1.2
	var pl := _peer_player(1)
	if pl == null:
		return
	var at := Vector2(pl.global_position.x, pl.global_position.z)
	if not _carry.has(1):
		loose_bombs.append(at)
		_loose_fx.rpc(PackedVector2Array(loose_bombs))
		lift_press(1, at, at)
		return
	var tgt := at + Vector2(5, 0)
	if horde.boss_idx >= 0:
		tgt = horde.pos[horde.boss_idx]
	lift_press(1, at, tgt)


@rpc("authority", "call_local", "reliable")
func _carry_fx(peer: int, left: float) -> void:
	var old: Array = _carry_vis.get(peer, [])
	if left <= 0.0:
		if not old.is_empty() and is_instance_valid(old[0]):
			old[0].queue_free()
		_carry_vis.erase(peer)
		return
	var sp: Sprite3D = old[0] if not old.is_empty() and is_instance_valid(old[0]) else _bomb_sprite()
	_carry_vis[peer] = [sp, left]
	Sfx.play(&"tech_sizzle", -10.0, 1.4, 0.05, 0.3)


func _bomb_sprite() -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = SEED_TEX
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.pixel_size = 0.036
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = 3
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	hg.add_child(s)
	return s


@rpc("authority", "call_local", "reliable")
func _loose_fx(pts: PackedVector2Array) -> void:
	for s in _loose_vis:
		if is_instance_valid(s):
			s.queue_free()
	_loose_vis.clear()
	for p in pts:
		var s := _bomb_sprite()
		s.no_depth_test = false
		s.global_position = Vector3(p.x, 0.3, p.y)
		_loose_vis.append(s)


@rpc("authority", "call_local", "reliable")
func _throw_fx(from: Vector2, to: Vector2) -> void:
	var b: LobbedBomb = LOBBED.instantiate()
	hg.add_child(b)
	b.launch(Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y), THROW_TIME)
	Sfx.play(&"tech_sizzle", -8.0, 1.8, 0.05, 0.25)


@rpc("authority", "call_local", "unreliable")
func _bomb_fx(at: Vector2) -> void:
	FX.bomb(hg, Vector3(at.x, 0, at.y), BOMB_RADIUS * 0.7)
	GameState.shake(0.35)


## Mọi máy: bom trên đầu người cầm, càng gần nổ càng rung + nháy đỏ.
func _carry_visuals(delta: float) -> void:
	for peer in _carry_vis.keys():
		var e: Array = _carry_vis[peer]
		var sp: Sprite3D = e[0]
		var pl := _peer_player(peer)
		if pl == null or not is_instance_valid(sp):
			continue
		e[1] -= delta
		var urg := clampf(1.0 - e[1] / 2.0, 0.0, 1.0)
		var jit := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.04 * urg
		sp.global_position = pl.global_position + Vector3.UP * 1.75 + jit
		var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.01 + urg * 0.04))
		sp.modulate = Color.WHITE.lerp(Color(2.0, 0.5, 0.3), blink * urg)
		if randf() < 0.4:
			FX.sparks(hg, sp.global_position + Vector3.UP * 0.35, Color(1.0, 0.7, 0.25), 1, 1.2, 0.2)


@rpc("authority", "call_local", "unreliable")
func _shield_ui(frac: float) -> void:
	if is_instance_valid(_shield_node):
		_shield_node.set_frac(frac)


func _end_stagger() -> void:
	_stagger_t = 0.0
	_poise = 0.0
	_poise_idle = 0.0
	var a := _arena
	_poise_max = (a.poise_max if a else 100.0) * (1.0 + (a.poise_grow if a else 0.45) * _stagger_n)
	horde.boss_stagger_mult = 1.0
	_boss_cd = minf(_boss_cd, 1.2)


## Sang phase tiếp: bất tử ngắn, thoại, rung màn hình, bộ chiêu mới.
func _next_phase() -> void:
	if _stagger_t > 0.0:
		_end_stagger()
	_phase_i += 1
	var ph: BossPhase = _phases[_phase_i]
	_invuln_t = ph.invuln
	if _invuln_t > 0.0:
		horde.boss_stagger_mult = 0.0
	_dash_t = -1.0
	_boss_cd = ph.invuln + 0.7
	_minion_t = 0.0
	_boss_phase_fx.rpc(ph.banner, ph.line, ph.color, ph.enrage, horde.pos[_boss])
	if "--boss-demo" in OS.get_cmdline_user_args():
		print("BOSS phase %d at hp=%.0f%%" % [_phase_i + 1, horde.hp[_boss] / _boss_max * 100.0])


## Quái tinh anh (chủ phòng): gửi tỉ lệ máu cho mọi máy vẽ thanh máu trên đầu.
func _elite_tick(delta: float) -> void:
	_elite_sync -= delta
	if _elite_sync > 0.0:
		return
	_elite_sync = 0.1
	var ids := PackedInt32Array()
	var fr := PackedFloat32Array()
	for i in _elites.keys():
		var alive: bool = horde.state[i] == 1
		ids.append(i)
		fr.append(horde.hp[i] / float(_elites[i]) if alive else 0.0)
		if not alive:
			_elites.erase(i)
	_elite_ui.rpc(ids, fr)


## Chọn và tung một chiêu (chủ phòng). Mỗi chiêu: cảnh báo trên đất -> trúng đòn -> phá mặt đất.
func _boss_cast() -> void:
	var bp: Vector2 = horde.pos[_boss]
	var target := _boss_target(bp)
	var ph: BossPhase = _phases[_phase_i]
	var skills: Array[String] = ph.skills.duplicate()
	for sk0 in sealed:
		if skills.size() > 1:
			skills.erase(sk0)
	if skills.size() > 1:
		while skills.has(_boss_last):
			skills.erase(_boss_last)
	var sk: String = skills.pick_random()
	if "--boss-skill" in OS.get_cmdline_user_args():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--skill="):
				sk = a.substr(8)
	_boss_last = sk
	var fast := ph.cd_mult
	match sk:
		"slam":
			_tele.rpc(FX.Tele.CIRCLE, bp, Vector2(7.0, 7.0), Vector2.RIGHT, 1.1 * fast, 0.0, 0.0)
			_after(1.1 * fast, func():
				var p2: Vector2 = horde.pos[_boss]
				_boss_hit_circle(p2, 3.5, 0.0)
				_impact.rpc(p2, 3.4, 0))
			_boss_cd = 2.6 * fast
		"barrage":
			var pts: Array[Vector2] = []
			for pl in hg.call(&"_players"):
				var pp := Vector2(pl.global_position.x, pl.global_position.z)
				pts.append(pp)
				for k in ph.barrage_extra:
					pts.append(pp + Vector2.from_angle(randf() * TAU) * randf_range(1.2, 2.6))
			for k in pts.size():
				var c := pts[k]
				var dl := (0.9 + k * 0.18) * fast
				_tele.rpc(FX.Tele.CIRCLE, c, Vector2(2.6, 2.6), Vector2.RIGHT, dl, 0.0, 0.0)
				_lob.rpc(bp, c, dl)
				_after(dl, func():
					_boss_hit_circle(c, 1.3, 0.0)
					_impact.rpc(c, 1.3, 1))
			_boss_cd = 2.8 * fast
		"dash":
			var dir := (target - bp).normalized()
			if dir.length() < 0.1:
				dir = Vector2.RIGHT
			var len := 9.0
			var to := bp + dir * len
			to.x = clampf(to.x, -9.5, 9.5)
			to.y = clampf(to.y, -6.6, 6.6)
			len = bp.distance_to(to)
			_tele.rpc(FX.Tele.LINE, bp, Vector2(maxf(len, 1.0), 2.2), dir, 0.95 * fast, 0.0, 0.0)
			_after(0.95 * fast, func():
				_dash_from = horde.pos[_boss]
				_dash_to = to
				_dash_t = 0.35)
			_boss_cd = 2.4 * fast
		"fan":
			var dir2 := (target - bp).normalized()
			_tele.rpc(FX.Tele.CONE, bp, Vector2(12.0, 12.0), dir2, 1.0 * fast, 0.0, 0.62)
			_after(1.0 * fast, func():
				var p3: Vector2 = horde.pos[_boss]
				_boss_hit_cone(p3, dir2, 6.0, 0.62)
				_impact.rpc(p3 + dir2 * 3.2, 2.4, 2)
				_impact.rpc(p3 + dir2 * 5.0, 1.6, 2))
			_boss_cd = 2.6 * fast
		"ring":
			_tele.rpc(FX.Tele.DONUT, bp, Vector2(15.0, 15.0), Vector2.RIGHT, 1.4, 0.3, 0.0)
			_after(1.4, func():
				var p4: Vector2 = horde.pos[_boss]
				_boss_hit_circle(p4, 7.5, 2.25)
				for k in 8:
					_impact.rpc(p4 + Vector2.from_angle(k * TAU / 8.0 + 0.3) * 4.6, 1.8, 0))
			_boss_cd = 3.0 * fast
		"spiral":
			# Pháo Hoa Xoắn Ốc (phase cuối): bom anh đào rơi theo vòng xoắn từ boss lan ra
			var a0 := randf() * TAU
			for k in 14:
				var c2 := bp + Vector2.from_angle(a0 + k * 0.62) * (2.0 + k * 0.48)
				c2.x = clampf(c2.x, -9.5, 9.5)
				c2.y = clampf(c2.y, -6.6, 6.6)
				var dl2 := 0.9 + k * 0.13
				_tele.rpc(FX.Tele.CIRCLE, c2, Vector2(2.4, 2.4), Vector2.RIGHT, dl2, 0.0, 0.0)
				_lob.rpc(bp, c2, dl2)
				_after(dl2, func():
					_boss_hit_circle(c2, 1.2, 0.0)
					_impact.rpc(c2, 1.2, 2))
			_boss_cd = 3.6 * fast


func _after(t: float, f: Callable) -> void:
	get_tree().create_timer(t).timeout.connect(func():
		if _boss >= 0 and horde.state[_boss] == 1 and _stagger_t <= 0.0:
			f.call())


func _boss_target(bp: Vector2) -> Vector2:
	var best := bp + Vector2(0, 3)
	var bd := INF
	for pl in hg.call(&"_players"):
		if pl.get(&"dead"):
			continue
		var pp := Vector2(pl.global_position.x, pl.global_position.z)
		if pp.distance_to(bp) < bd:
			bd = pp.distance_to(bp)
			best = pp
	return best


func _boss_hurt_if(test: Callable) -> void:
	for pl in hg.call(&"_players"):
		if pl.get(&"dead"):
			continue
		var pp := Vector2(pl.global_position.x, pl.global_position.z)
		if test.call(pp):
			hg.call(&"_on_contact", pl, Vector3(horde.pos[_boss].x, 0, horde.pos[_boss].y))


func _boss_hit_circle(c: Vector2, r: float, inner: float) -> void:
	_boss_hurt_if(func(pp: Vector2) -> bool:
		var d := pp.distance_to(c)
		return d <= r and d >= inner)
	# đòn boss cũng nghiền nát lính của chính nó
	for i in horde.nearest_alive(c, 30, r, PackedInt32Array()):
		if i != _boss and horde.pos[i].distance_to(c) >= inner:
			horde.hit_one(i, 25.0)


func _boss_hit_line(a: Vector2, b: Vector2, half_w: float) -> void:
	_boss_hurt_if(func(pp: Vector2) -> bool:
		var ab := b - a
		var t := clampf((pp - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		return pp.distance_to(a + ab * t) <= half_w)
	_impact_line.rpc(a, b)


func _boss_hit_cone(o: Vector2, dir: Vector2, r: float, half: float) -> void:
	_boss_hurt_if(func(pp: Vector2) -> bool:
		var v := pp - o
		return v.length() <= r and absf(v.angle_to(dir)) <= half)


## Cảnh báo trên đất (mọi máy).
@rpc("authority", "call_local", "reliable")
func _tele(shape: int, at: Vector2, size: Vector2, dir: Vector2, dur: float, inner: float, half: float) -> void:
	FX.telegraph(hg, shape, Vector3(at.x, 0, at.y), size, dir, dur,
			inner if inner > 0.0 else 0.45, half if half > 0.0 else 0.6)


## Boss ném một quả anh đào bom bay vòng cung tới `to`, chạm đất sau `time` giây (mọi máy).
@rpc("authority", "call_local", "reliable")
func _lob(from: Vector2, to: Vector2, time: float) -> void:
	var b: LobbedBomb = LOB_SCENE.instantiate()
	hg.add_child(b)
	b.launch(Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y), time)


## Đòn trúng đất: nổ + nứt + đất đá văng, rồi tan biến dần. kind: 0 dậm, 1 bom, 2 pháo, 3 lao.
@rpc("authority", "call_local", "reliable")
func _impact(at: Vector2, r: float, kind: int) -> void:
	var p := Vector3(at.x, 0, at.y)
	var glow: Color = [Color(1.0, 0.42, 0.1), Color(1.0, 0.3, 0.35), Color(1.0, 0.75, 0.25), Color(1.0, 0.5, 0.15)][kind]
	if kind == 1 or kind == 2:
		# bom anh đào / pháo: nổ kiểu bom, khói bốc, đất nám
		FX.bomb(hg, p, r, Color(1.0, 0.9, 0.55), glow)
		GameState.shake(0.3)
	else:
		FX.ground_impact(hg, p, r, glow, 0.55)
	if kind == 0:
		GameState.hitstop(0.07, 0.1)


@rpc("authority", "call_local", "reliable")
func _impact_line(a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 1.6) + 1
	for k in n:
		var q := a.lerp(b, float(k) / maxf(n - 1, 1))
		FX.scorch(hg, Vector3(q.x, 0, q.y), 1.1, Color(1.0, 0.5, 0.15), 4.5 + k * 0.1)
		FX.debris(hg, Vector3(q.x, 0, q.y), 3, 1.2)
	GameState.shake(0.45)


## Boss xuất hiện (mọi máy): tên + vạch mốc phase trên thanh máu.
@rpc("authority", "call_local", "reliable")
func _boss_begin(bname: String, marks: PackedFloat32Array) -> void:
	_boss_name.text = bname.to_upper()
	_center_plaque.call_deferred()
	_boss_bar.marks = marks
	_boss_bar.set_value(1.0, true)
	_boss_poise.set_value(0.0, true)
	_show_banner("THE %s AWAKENS!" % bname.to_upper(), Color(1, 0.4, 0.3))


## Boss sang phase mới (mọi máy): chữ báo phase + câu thoại, rung màn hình, nổ quanh boss.
@rpc("authority", "call_local", "reliable")
func _boss_phase_fx(banner: String, line: String, col: Color, enrage: bool, at: Vector2) -> void:
	var txt := banner
	if line != "":
		txt += "\n\"" + line + "\""
	_show_banner(txt, col)
	GameState.shake(1.0)
	GameState.hitstop(0.12, 0.05)
	var p := Vector3(at.x, 0, at.y)
	FX.ground_impact(hg, p, 4.5, col, 0.0)
	FX.ground_impact(hg, p, 4.0, col, 0.6)
	_boss_bar.pulse = 1.0
	get_tree().create_timer(1.2).timeout.connect(func(): _boss_bar.pulse = 0.0)
	if enrage and _arena:
		_arena.enrage()
		if _env:
			_env.volumetric_fog_albedo = _arena.enraged_fog_albedo


## Boss gục (mọi máy). start = vừa gục: chữ lớn + rung; còn lại: sao choáng xoay trên đầu.
@rpc("authority", "call_local", "unreliable")
func _stagger_fx(at: Vector2, start: bool) -> void:
	var p := Vector3(at.x, 2.6, at.y)
	FX.sparks(hg, p, Color(1.0, 0.9, 0.35), 10, 2.2, 0.5)
	if start:
		_show_banner("STAGGERED!", Color(1.0, 0.85, 0.3))
		GameState.shake(0.7)
		GameState.hitstop(0.15, 0.05)
		FX.play(hg, "stagger_stars", Vector3(at.x, 0.0, at.y))
		FX.damage_number(hg, p, "STAGGERED!", Color(1.0, 0.85, 0.3), true)


## Sân boss: thêm scene sân boss của vùng (Bãi Pháo Tàn), đổi trời / sương / cỏ theo nhóm "Mood" của nó.
## Rời sân boss thì trả lại màu bình thường của vùng.
## Sân boss của vùng. Kiểm thử: --boss=squid dùng sân Abyssal Squid (scenes/run/boss_arena_<tên>.tscn).
func _arena_scene() -> PackedScene:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boss="):
			var ps := load("res://scenes/run/boss_arena_%s.tscn" % a.get_slice("=", 1)) as PackedScene
			if ps:
				return ps
	return region.boss_arena


func _boss_arena(on: bool) -> void:
	if _arena:
		hg.remove_child(_arena)
		_arena.queue_free()
		_arena = null
	if on and region.boss_arena:
		_arena = _arena_scene().instantiate()
		_arena.name = &"BossArena"   # cùng tên trên mọi máy (cơ chế boss gửi tin qua mạng theo đường dẫn node)
		hg.add_child(_arena)
	var a := _arena
	for nd in _hidden:
		if is_instance_valid(nd):
			nd.visible = true
	_hidden.clear()
	if a:
		for nm in a.hide_region_nodes:
			var nd := region.get_node_or_null(nm) as Node3D
			if nd and nd.visible:
				nd.visible = false
				_hidden.append(nd)
	var fl := hg.get_node_or_null("Floor") as MeshInstance3D
	if fl:
		fl.material_override = a.ground_material if a and a.ground_material else _ground_mat
		_flat_2d()
	var moon := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if moon and a:
		moon.light_energy = a.sun_energy
	if _sky_mat and _mood.has("top"):
		_sky_mat.sky_top_color = a.sky_top if a else _mood.top
		_sky_mat.sky_horizon_color = a.sky_horizon if a else _mood.horizon
	if _env:
		_env.volumetric_fog_density = a.fog_density if a else _mood.fog
		_env.volumetric_fog_albedo = a.fog_albedo if a else _mood.fog_albedo
	if _ground_mat and _mood.has("grass_a"):
		_ground_mat.set_shader_parameter("grass_a", a.grass_a if a else _mood.grass_a)
		_ground_mat.set_shader_parameter("grass_b", a.grass_b if a else _mood.grass_b)
		_ground_mat.set_shader_parameter("dirt_amount", a.dirt_amount if a else _mood.dirt_amount)
	if a:
		get_tree().create_timer(a.banner_delay).timeout.connect(func():
			if _arena == a:
				_show_banner(a.banner, a.banner_color))


func _room_cleared_host(idx: int) -> void:
	rooms[idx].cleared = true
	var t: String = rooms[idx].type
	var coins: int = {"hunt": 12, "elite": 30, "harvest": 20, "boss": 80}.get(t, 0)
	# đi chung thưởng chung: ai cũng nhận đủ, mỗi người thêm trong đội +25% cho cả đội
	coins = roundi(coins * (1.0 + 0.25 * (hg.call(&"party_size") - 1)))
	_on_cleared.rpc(idx, coins)


@rpc("authority", "call_local", "reliable")
func _on_cleared(idx: int, coins: int) -> void:
	rooms[idx].cleared = true
	var t: String = rooms[idx].type
	state = "cleared"
	if t in ["hunt", "elite", "harvest", "boss"]:
		rooms_cleared += 1
		GameState.quest_event("rooms")
		if not _hurt_in_room:
			GameState.quest_event("clean_room")
		if t == "boss":
			GameState.quest_event("boss")
	GameState.run_coins += coins
	if coins > 0:
		hg.call(&"room_clear_burst", coins)
	if "--perf-log" in OS.get_cmdline_user_args():
		print("ROOM cleared ", idx, " ", t, " coins=", GameState.run_coins)
	_update_coins()
	_set_doors_open(true, true)
	if t in ["hunt", "elite", "harvest"]:
		wave_cleared.emit()
	if zone >= 0:
		if zone == StoryData.LIME_BROOK and not StoryData.seen("0.4"):
			_memory_flash("0.4")
		PlateData.mark_cleared(zone)
	_minimap.queue_redraw()
	if multiplayer.is_server():
		_maybe_anomaly(t)
	if zone >= 0 and t != "boss":
		if PlateData.has_camp(zone):
			# lửa đã đặt lúc vào khu (t == "camp")
			GameState.heal(3)
			_show_banner("Campfire lit  ·  +3 hearts", ROOM_INFO.camp.color)
		else:
			_show_banner("Zone cleared!  +%d coins  ·  pick a path" % coins, Color(0.6, 1.0, 0.6))
		return
	match t:
		"camp":
			GameState.heal(3)
			_show_banner("Campfire: rested (+3 hearts)", ROOM_INFO.camp.color)
		"pantry":
			hg.set(&"_insp", float(hg.get(&"_insp_need")))  # một món miễn phí
			GameState.run_coins += 15
			_update_coins()
			_show_banner("Hidden Grove: a free dish + 15 coins", ROOM_INFO.pantry.color)
		"boss":
			state = "done"
			var lit := WorldData.light_waypoint(WorldData.cur())
			_raise_waypoint(Vector3(0, 0, -3.0), true)
			_show_banner("%s HUNTED!  +%d coins%s" % [region.region_name.to_upper(), coins,
					"  ·  WAYPOINT LIT" if lit else ""], Color(1, 0.85, 0.3))
			get_tree().create_timer(4.0).timeout.connect(func(): hg.call(&"end_run", true))
		"start":
			_raise_waypoint(Vector3(-3.5, 0, -2.5), false)
			_show_banner("%s  ·  find the Boss Clearing" % region.region_name, Color(0.9, 0.95, 1.0))
		_:
			if coins > 0:
				_show_banner("Room cleared!  +%d coins" % coins, Color(0.6, 1.0, 0.6))


## Hạt bay lơ lửng theo vùng: than hồng, bong bóng, tuyết, phấn sáng
const AMBIENT := [["ember", Color(1.0, 0.55, 0.35)], ["bubble", Color(0.5, 0.95, 1.0)], ["mote", Color(1.0, 0.95, 0.5)],
	["ember", Color(1.0, 0.45, 0.15)], ["snow", Color(0.95, 0.97, 1.0)], ["mote", Color(1.0, 0.7, 0.9)], ["mote", Color(1.0, 0.85, 0.4)]]

func _region_ambient() -> void:
	var a: Array = AMBIENT[clampi(WorldData.cur(), 0, AMBIENT.size() - 1)]
	var half: Vector2 = horde.arena_half
	FX.ambient(hg, a[0], a[1], half)


# =================================================================== ANOMALY
## Chủ phòng: sau khi dọn khu, có thể có một anomaly ẩn của vùng (tối đa 2 mỗi chuyến)
func _maybe_anomaly(t: String) -> void:
	var test := "--anomaly-test" in OS.get_cmdline_user_args()
	if not (t in ["hunt", "elite"] or (test and t == "start")):
		return
	var hid := WorldData.hidden_in(WorldData.cur())
	if hid.is_empty() or _anom_count >= 2 or (not test and randf() > 0.4):
		return
	var a: Dictionary = hid[randi() % hid.size()]
	var ang := randf() * TAU
	var p := Vector2.from_angle(ang) * (3.0 if test else randf_range(6.0, 9.0))
	_spawn_anomaly.rpc(String(a.id), p)


@rpc("authority", "call_local", "reliable")
func _spawn_anomaly(id: String, p: Vector2) -> void:
	if _anom:
		_anom.queue_free()
	_anom_count += 1
	_anom = Anomaly.new()
	_anom.id = id
	hg.add_child(_anom)
	_anom.global_position = Vector3(p.x, 0, p.y)
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(_anom) and _anom_active == "":
			_show_banner("Something strange hums nearby...", Color(0.75, 0.6, 1.0)))
	if "--anomaly-trigger" in OS.get_cmdline_user_args() and multiplayer.is_server():
		get_tree().create_timer(3.5).timeout.connect(func():
			if is_instance_valid(_anom):
				_anomaly_begin.rpc(id))


## Mọi máy: anomaly hiện rõ dần khi người chơi của máy này lại gần; chủ phòng kích hoạt khi chạm
func _anomaly_tick() -> void:
	if not is_instance_valid(_anom) or _anom_active != "":
		return
	var best := 99.0
	for pl in hg.call(&"_players"):
		var d := Vector2((pl as Node3D).global_position.x - _anom.global_position.x,
				(pl as Node3D).global_position.z - _anom.global_position.z).length()
		best = minf(best, d)
	_anom.reveal = lerpf(_anom.reveal, clampf(1.0 - (best - 1.5) / 7.0, 0.06, 1.0), 0.1)
	if multiplayer.is_server() and best < 1.4 and state == "cleared":
		_anomaly_begin.rpc(_anom.id)


@rpc("authority", "call_local", "reliable")
func _anomaly_begin(id: String) -> void:
	var a := WorldData.anomaly(id)
	_anom_active = id
	if is_instance_valid(_anom):
		_anom.burst()
	GameState.shake(0.6)
	Sfx.play(&"boom")
	_show_banner("ANOMALY: %s!  Survive the surge" % String(a.get("name", "?")).to_upper(), Color(0.75, 0.6, 1.0))
	_set_doors_open(false, true)
	state = "fighting"
	if multiplayer.is_server():
		var n := 24 + rooms_cleared * 3
		if a.get("kind", "") == "echo":
			_waves = [[n, 0.3, 1.0, 1.2], [3, 0.5, 1.8, 10.0], [n, 0.4, 1.0, 1.3]]
		else:
			_waves = [[n, 0.4, 1.0, 1.3], [n + 10, 0.5, 1.0, 1.4], [n + 20, 0.6, 1.1, 1.5]]
		_wave_t = 1.0
		_grace = 0.0
		if "--anomaly-win" in OS.get_cmdline_user_args():
			get_tree().create_timer(2.0).timeout.connect(func():
				_waves.clear()
				horde.clear_all())


@rpc("authority", "call_local", "reliable")
func _anomaly_done(id: String) -> void:
	_anom_active = ""
	_anom = null
	state = "cleared"
	_set_doors_open(true, true)
	var info := WorldData.claim(id)
	if not info.is_empty():
		UnlockReveal.show_reward(self, info)


## Cột mốc dịch chuyển (PixelLab): tháp đá có pha lê; rise = trồi lên từ đất (vừa hạ boss)
func _raise_waypoint(at: Vector3, rise: bool) -> void:
	var lit := WorldData.has_waypoint(WorldData.cur())
	var sp := GroundSprite.make(preload("res://assets/icons/px/world/waypoint.png"))
	sp.modulate = Color.WHITE if lit else Color(0.55, 0.6, 0.7)
	hg.add_child(sp)
	sp.global_position = Vector3(at.x, 0.0, at.z)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1, 0.82, 0.4)
	glow.omni_range = 4.0
	glow.light_energy = 1.4 if lit else 0.0
	sp.add_child(glow)
	glow.position = Vector3(0, 1.3, 0)
	# pha lê nhấp nháy
	var tw := sp.create_tween().set_loops()
	tw.tween_property(glow, "light_energy", 2.2 if lit else 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(glow, "light_energy", 1.0 if lit else 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	if rise:
		sp.global_position.y = -3.5
		var r := sp.create_tween()
		r.tween_property(sp, "global_position:y", 0.0, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		GameState.shake(0.4)
	# khu mới vào: xoá cột mốc cũ khi rời phòng
	sp.add_to_group(&"room_waypoint")


# =================================================================== CỬA
## Lối ra: khe trong vách đá, đá lấp khi bị chặn.
func _make_door(dir: int, t: String) -> RoomExit:
	var info: Dictionary = ROOM_INFO[t]
	var door: RoomExit = EXIT_SCENE.instantiate()
	hg.add_child(door)
	var g: Vector2 = GAP[dir]
	door.position = Vector3(g.x, 0, g.y)
	door.rotation.y = [0.0, -PI * 0.5, PI, PI * 0.5][dir]
	door.setup(Icons.room(t), info.name, info.color)
	return door


## Đĩa Thế Giới: chia các điểm kế (PlateData.next) vào 4 khe vách theo hướng của chúng trên trang nhật ký
## (y trang tăng = nam). Khe vừa bước vào dành cho khu vừa rời (nếu đi lại được). Lửa trại thêm khe về Làng.
func _plan_zone_exits(z: int, entry_d: int) -> void:
	_zone_exits = [-1, -1, -1, -1]
	var opts: Array[int] = PlateData.next(z)
	var prev: int = PlateData.route[-2] if PlateData.route.size() >= 2 else -1
	if entry_d >= 0:
		_zone_exits[entry_d] = prev if prev in opts else -3
		opts.erase(prev)
	if PlateData.has_camp(z):
		opts.push_front(-2)
	var here := PlateData.xy(z)
	var cand: Array = []   # [điểm hợp hướng, điểm kế, khe]
	for o in opts:
		var v := PlateData.xy(PlateData.VILLAGE if o == -2 else o) - here
		v = v.normalized() if v.length() > 0.01 else Vector2.DOWN
		for d in 4:
			cand.append([v.dot(Vector2(DIRS[d])) + (0.5 if o == -2 else 0.0), o, d])
	cand.sort_custom(func(a, b): return a[0] > b[0])
	var placed: Array[int] = []
	for c in cand:
		if _zone_exits[c[2]] == -1 and not c[1] in placed:
			_zone_exits[c[2]] = c[1]
			placed.append(c[1])


## Khe vách của Đĩa Thế Giới: biển ghi icon + tên điểm phía sau (giống chấm trên nhật ký).
func _make_zone_door(dir: int, tz: int) -> RoomExit:
	var door: RoomExit = EXIT_SCENE.instantiate()
	hg.add_child(door)
	var g: Vector2 = GAP[dir]
	door.position = Vector3(g.x, 0, g.y)
	door.rotation.y = [0.0, -PI * 0.5, PI, PI * 0.5][dir]
	if tz == -3:
		door.show_info = false
		door.setup(null, "", Color.WHITE)
	elif tz == -2:
		door.setup(Icons.room("start"), "Village", UISkin.CREAM)
	else:
		door.setup(PlateMap.zone_icon(tz), PlateData.zone_name(tz), DishDB.FLAVORS[PlateData.flavor(tz)].color)
	# biển đứng lùi vào trong sân một chút (+Z của khe = phía trong), không bị mép màn hình / HUD che
	(door.get_node("Label") as Node3D).position = Vector3(0, 1.5, 2.8)
	var ic := door.get_node("Icon") as Sprite3D
	ic.position = Vector3(0, 2.3, 2.8)
	if ic.texture:
		# icon nhật ký 16 px hoặc SVG lớn: cùng cỡ ~0.8 m trên biển
		ic.pixel_size = 0.8 / maxf(ic.texture.get_width(), 1.0)
		ic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return door


## Mở / chặn lối của khu. open = false: chặn hết (đang đánh). open = true: mở theo _exit_open.
func _set_doors_open(open: bool, animate := false) -> void:
	for d in 4:
		if _doors[d]:
			_doors[d].set_blocked(not (open and _exit_open(cur, d)), animate)


## Đi được qua lối này không: chỉ đi tới, không quay lại khu đã qua.
## Ngoại lệ: khu không còn lối nào tới khu mới (ngõ cụt) thì mở lại đường cũ.
func _exit_open(idx: int, d: int) -> bool:
	if idx < 0 or not rooms[idx].cleared:
		return false
	if zone >= 0:
		return _zone_exits[d] >= 0 or _zone_exits[d] == -2
	var n := _neighbor(idx, d)
	if n < 0:
		return false
	if not rooms[n].visited:
		return true
	for k in 4:
		var m := _neighbor(idx, k)
		if m >= 0 and not rooms[m].visited:
			return false
	return true


## Người chơi trên máy mình bước vào cửa đang mở -> xin chủ phòng chuyển phòng.
func _check_doors() -> void:
	var lp: Node3D = hg.local_player()
	if lp == null or _move_cd > 0.0:
		return
	var p := Vector2(lp.global_position.x, lp.global_position.z)
	for d in 4:
		if _doors[d] == null or not _exit_open(cur, d):
			continue
		var n := Vector2(DIRS[d])
		var g: Vector2 = GAP[d]
		if p.dot(n) > g.dot(n) - 2.1 and absf(p.dot(n.orthogonal())) < 1.8:
			_move_cd = 1.5
			if multiplayer.is_server():
				_go(d)
			else:
				_req_go.rpc_id(1, d)
			return


## Kiểm thử: --peek-exit=d[,k] đưa người chơi tới gần khe d sau khi dọn khu (chụp ảnh biển chỉ đường)
var _peeked := -1
func _peek_exit() -> void:
	if _peeked == zone:
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peek-exit="):
			_peeked = zone
			var lp: Node3D = hg.local_player()
			var pv := a.trim_prefix("--peek-exit=").split(",")   # d[,khoảng: 0.92 = bước vào khe để thử đi qua]
			var g: Vector2 = GAP[pv[0].to_int()] * (pv[1].to_float() if pv.size() > 1 else 0.55)
			if lp:
				lp.global_position = Vector3(g.x, 0, g.y)
				lp.set(&"net_pos", lp.global_position)


## Kiểm thử: --auto-doors tự đi sang phòng kề chưa đi (ưu tiên), để chạy thử cả tầng không cần người.
var _auto_t := 0.0
func _auto_door(delta: float) -> void:
	if not multiplayer.is_server() or not "--auto-doors" in OS.get_cmdline_user_args():
		return
	_auto_t += delta
	if _auto_t < 1.5:
		return
	_auto_t = 0.0
	if zone >= 0:
		# thử: đi khe tới điểm chưa dọn (không về làng), hết thì khe đầu tiên đi được
		var pick := -1
		for d in 4:
			var tz: int = _zone_exits[d]
			if tz >= 0 and (pick < 0 or (not PlateData.cleared(tz) and PlateData.cleared(_zone_exits[pick]))):
				pick = d
		if pick >= 0:
			_go(pick)
		return
	if "--boss-first" in OS.get_cmdline_user_args():
		for d in 4:
			var bn := _neighbor(cur, d)
			if bn >= 0 and rooms[bn].type == "boss" and not rooms[bn].cleared:
				_go(d)
				return
	# thử: luôn đi lên phía bắc nếu được (để vào khu mới từ cổng nam, phía camera)
	if "--go-north" in OS.get_cmdline_user_args() and _neighbor(cur, 0) >= 0:
		_go(0)
		return
	# đi theo đường ngắn nhất tới phòng chưa dọn gần nhất (BFS)
	var prev := {cur: -1}
	var q: Array[int] = [cur]
	var goal := -1
	while not q.is_empty() and goal < 0:
		var c: int = q.pop_front()
		for d in 4:
			var n := _neighbor(c, d)
			if n >= 0 and not prev.has(n):
				prev[n] = c
				if not rooms[n].cleared:
					goal = n
					break
				q.append(n)
	if goal < 0:
		return
	var step := goal
	while prev[step] != cur:
		step = prev[step]
	for d in 4:
		if _neighbor(cur, d) == step:
			_go(d)
			return


@rpc("any_peer", "call_remote", "reliable")
func _req_go(dir: int) -> void:
	if multiplayer.is_server() and state == "cleared" and _exit_open(cur, dir):
		_go(dir)


func _go(dir: int) -> void:
	if zone >= 0:
		if state != "cleared" or not _exit_open(cur, dir):
			return
		state = "moving"
		if _zone_exits[dir] == -2:
			state = "done"
			hg.call(&"end_run", true)
		else:
			_enter_zone.rpc(_zone_exits[dir], dir)
		return
	var n := _neighbor(cur, dir)
	if n < 0 or state != "cleared" or not _exit_open(cur, dir):
		return
	state = "moving"
	_enter_room.rpc(_map_data(), n, dir)


@rpc("authority", "call_local", "reliable")
func _wave_done() -> void:
	wave_cleared.emit()


# =================================================================== RPC hình ảnh
@rpc("authority", "call_local", "reliable")
func _say(text: String, col: Color) -> void:
	_show_banner(text, col)


@rpc("authority", "call_local", "unreliable")
func _boss_ui(show: bool, frac: float, poise: float, stagger: float, invuln: bool) -> void:
	_boss_box.visible = show
	_boss_bar.set_value(frac)
	_boss_bar.set_color(Color(0.75, 0.7, 0.62) if invuln else Color(0.95, 0.25, 0.15))
	if stagger > 0.0:
		# đang gục: thanh Thế cạn dần theo thời gian gục, nhấp nháy vàng
		_boss_poise.set_value(stagger, true)
		_boss_poise.pulse = 1.0
		_boss_poise.set_color(Color(1.0, 0.85, 0.3))
		_poise_label.text = "STAGGERED  +50% DMG"
	else:
		_boss_poise.set_value(poise, true)
		_boss_poise.pulse = 0.6 if poise > 0.8 else 0.0
		_boss_poise.set_color(Color(0.95, 0.7, 0.25).lerp(Color(1.0, 0.95, 0.6), clampf((poise - 0.6) * 2.5, 0.0, 1.0)))
		_poise_label.text = "INVULNERABLE" if invuln else "POISE"


## Thanh máu trên đầu quái tinh anh (mọi máy). Danh sách rỗng = xoá hết.
@rpc("authority", "call_local", "unreliable")
func _elite_ui(ids: PackedInt32Array, fracs: PackedFloat32Array) -> void:
	var keep := {}
	for k in ids.size():
		var i := ids[k]
		keep[i] = true
		var bar: TrailBar = _elite_bars.get(i)
		if bar == null:
			bar = TrailBar.new()
			bar.color = Color(0.85, 0.4, 1.0)
			bar.size = Vector2(84, 18)
			_elite_layer.add_child(bar)
			_elite_bars[i] = bar
		bar.set_value(fracs[k])
		if fracs[k] <= 0.0 and not bar.has_meta(&"dying"):
			bar.set_meta(&"dying", true)
			bar.create_tween().tween_property(bar, "modulate:a", 0.0, 0.6).set_delay(0.5)
	for i in _elite_bars.keys():
		var b: TrailBar = _elite_bars[i]
		if not keep.has(i) and (ids.is_empty() or b.has_meta(&"dying")):
			b.queue_free()
			_elite_bars.erase(i)


func _process(_delta: float) -> void:
	if not _carry_vis.is_empty():
		_carry_visuals(_delta)
	if zone >= 0 and _minimap and Engine.get_process_frames() % 6 == 0:
		_minimap.queue_redraw()
	if _elite_bars.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for i in _elite_bars.keys():
		var b: TrailBar = _elite_bars[i]
		var hp3 := Vector3(horde.pos[i].x, 2.2, horde.pos[i].y)
		b.visible = not cam.is_position_behind(hp3)
		b.position = (cam.unproject_position(hp3) - Vector2(42, 9)).round()


@rpc("authority", "call_local", "unreliable")
func _telegraph(at: Vector2, r: float) -> void:
	var ring := FX.telegraph_ring(hg, r)
	ring.global_position = Vector3(at.x, 0.05, at.y)
	get_tree().create_timer(0.9).timeout.connect(ring.queue_free)


func _spawn_points(ids: PackedInt32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in ids:
		if out.size() >= 40:
			break
		out.append(horde.pos[i])
	return out


## Đất tung lên tại chỗ từng con quái chui ra.
@rpc("authority", "call_local", "unreliable")
func _fx_spawn(pts: PackedVector2Array) -> void:
	GameState.shake(0.12)
	for p in pts:
		FX.sparks(hg, Vector3(p.x, 0.15, p.y), Color(0.5, 0.38, 0.25), 6, 2.5, 0.5, true)
		FX.sparks(hg, Vector3(p.x, 0.1, p.y), Color(0.45, 0.35, 0.22), 8, 3.5, 0.4)


# =================================================================== UI
func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 7
	add_child(_ui)
	# HUD v4 (docs/ui_mockup/v4.html): cột phải rộng 240, lề 28, mọi thứ căn giữa theo trục đĩa bản đồ:
	# bản đồ = đĩa sứ, tên khu (serif), xu, phiếu gọi món (Menu + số phòng)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	col.offset_left = -268
	col.offset_right = -28
	col.offset_top = 28
	col.add_theme_constant_override(&"separation", 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(col)
	_minimap = Control.new()
	_minimap.custom_minimum_size = Vector2(240, 240)
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.draw.connect(_draw_map)
	col.add_child(_minimap)
	_room_label = RichTextLabel.new()
	_room_label.bbcode_enabled = true
	_room_label.fit_content = true
	_room_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_room_label.scroll_active = false
	_room_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room_label.add_theme_font_override(&"normal_font", UISkin.serif())
	_room_label.add_theme_font_size_override(&"normal_font_size", 38)
	_room_label.add_theme_color_override(&"default_color", UISkin.CREAM)
	_room_label.add_theme_color_override(&"font_outline_color", UISkin.INK)
	_room_label.add_theme_constant_override(&"outline_size", 6)
	col.add_child(_room_label)
	var coin_row := HBoxContainer.new()
	coin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_row.add_theme_constant_override(&"separation", 6)
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(coin_row)
	var coin_ic := Icons.rect(Icons.ui("coin"), 16)
	coin_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_row.add_child(coin_ic)
	_coin_label = Label.new()
	_coin_label.add_theme_font_size_override(&"font_size", UISkin.fs(20))
	_coin_label.add_theme_color_override(&"font_color", UISkin.GOLD)
	_coin_label.add_theme_color_override(&"font_outline_color", UISkin.INK)
	_coin_label.add_theme_constant_override(&"outline_size", 4)
	coin_row.add_child(_coin_label)
	var pin_gap := Control.new()
	pin_gap.custom_minimum_size = Vector2(0, 4)   # chừa chỗ ghim đỏ nhô lên trên phiếu
	col.add_child(pin_gap)
	col.add_child(_build_ticket())
	_update_coins()
	_banner = _mk_label(34, Color.WHITE)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -500
	_banner.offset_right = 500
	_banner.offset_top = 205
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	_elite_layer = Control.new()
	_elite_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_elite_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_elite_layer)
	_ui.move_child(_elite_layer, 0)
	# khung boss: gỗ viền vàng, bảng tên đỏ, dao phay + muôi gỗ hai đầu, thanh máu + thanh Thế bên trong
	_boss_box = Control.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -390
	_boss_box.offset_right = 390
	_boss_box.offset_top = 84
	_boss_box.offset_bottom = 192
	_boss_box.visible = false
	_ui.add_child(_boss_box)
	var fr := Panel.new()
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_theme_stylebox_override(&"panel", UISkin.box("boss_frame", 6, Color.WHITE, 0))
	fr.position = Vector2.ZERO
	fr.size = Vector2(780, 108)
	_boss_box.add_child(fr)
	_boss_bar = TrailBar.new()
	_boss_bar.skin = "boss"
	_boss_bar.trail_color = Color(1.0, 0.72, 0.78)
	_boss_bar.position = Vector2(24, 27)
	_boss_bar.size = Vector2(732, 30)
	_boss_box.add_child(_boss_bar)
	_poise_label = _mk_label(10, Color(1.0, 0.85, 0.5))
	_ui.remove_child(_poise_label)
	_poise_label.text = "POISE"
	_poise_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_poise_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_poise_label.position = Vector2(24, 66)
	_poise_label.size = Vector2(228, 18)
	_boss_box.add_child(_poise_label)
	_boss_poise = TrailBar.new()
	_boss_poise.skin = "boss"
	_boss_poise.show_trail = false
	_boss_poise.color = Color(0.95, 0.7, 0.25)
	_boss_poise.position = Vector2(264, 66)
	_boss_poise.size = Vector2(492, 18)
	_boss_box.add_child(_boss_poise)
	for side in 2:
		var cap := TextureRect.new()
		cap.texture = load("res://assets/ui/px/boss_cap_%s.png" % ("l" if side == 0 else "r"))
		cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cap.size = Vector2(40, 80)   # 10x20 pixel, phóng x4
		cap.position = Vector2(-28.0 if side == 0 else 768.0, 14.0)
		_boss_box.add_child(cap)
	var plaque := PanelContainer.new()
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override(&"panel", UISkin.box("boss_plaque", 4, Color.WHITE, 0))
	_boss_box.add_child(plaque)
	_boss_name = _mk_label(20, Color(1.0, 0.9, 0.7))
	_ui.remove_child(_boss_name)
	_boss_name.text = "BOSS"
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pm := MarginContainer.new()
	pm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pm.add_theme_constant_override(&"margin_left", 24)
	pm.add_theme_constant_override(&"margin_right", 24)
	pm.add_theme_constant_override(&"margin_top", 3)
	pm.add_theme_constant_override(&"margin_bottom", 0)
	pm.add_child(_boss_name)
	plaque.add_child(pm)
	_boss_plaque = plaque
	_boss_name.resized.connect(func(): _center_plaque())
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)


## Bảng tên boss nằm giữa, đè lên mép trên khung.
func _center_plaque() -> void:
	_boss_plaque.reset_size()
	var w := _boss_plaque.get_combined_minimum_size().x
	_boss_plaque.position = Vector2(roundf((780.0 - w) / 6.0) * 3.0, -24.0)


func _mk_label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 8)
	_ui.add_child(l)
	return l


func _update_coins() -> void:
	if _coin_label:
		_coin_label.text = str(GameState.run_coins)
	_update_ticket()


## Phiếu gọi món ghim đỏ: giấy kem, mép dưới răng cưa, dòng đầu ORDER + Menu, dưới là số phòng đã dọn
func _build_ticket() -> Control:
	var pc := PanelContainer.new()
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = 17
	sb.content_margin_right = 17
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.draw.connect(func():   # thẻ tối viền thép, chỉ bạc trên đầu, hạt bạc hai góc
		var r := Rect2(Vector2.ZERO, pc.size)
		pc.draw_rect(r, Color(UISkin.INK, 0.82))
		pc.draw_rect(r, Color("5a6988"), false, 2.0)
		pc.draw_rect(Rect2(6, 6, r.size.x - 12, 1), Color("c0cbdc", 0.4))
		UISkin.draw_bead(pc, Vector2(0, 0))
		UISkin.draw_bead(pc, Vector2(r.size.x, 0)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 8)
	v.add_child(head)
	head.add_child(UISkin.svg_icon("book", 20))
	_ticket_menu = _ticket_label("", false)
	head.add_child(_ticket_menu)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	v.add_child(row)
	row.add_child(UISkin.svg_icon("compass", 20))
	_ticket_rooms_t = _ticket_label("", true)
	_ticket_rooms_t.visible = false
	row.add_child(_ticket_rooms_t)
	_ticket_rooms = _ticket_label("", false)
	row.add_child(_ticket_rooms)
	# phiếu của dân làng đang nhận (StoryData)
	var orow := HBoxContainer.new()
	orow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orow.add_theme_constant_override(&"separation", 8)
	v.add_child(orow)
	orow.add_child(UISkin.svg_icon("scroll", 20))
	_ticket_order = _ticket_label("", false)
	orow.add_child(_ticket_order)
	head.resized.connect(func():
		_ticket_dash_y = 14.0 + head.size.y + 6.0
		pc.queue_redraw())
	_ticket = pc
	# nhặt nguyên liệu trong chuyến -> số trên phiếu dân làng đổi theo
	var tm := Timer.new()
	tm.wait_time = 1.0
	tm.autostart = true
	tm.timeout.connect(_update_ticket)
	pc.add_child(tm)
	return pc


func _ticket_label(text: String, grow: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(17))
	l.add_theme_color_override(&"font_color", Color("e8ecf2"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if grow:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _update_ticket() -> void:
	if _ticket_menu == null:
		return
	_ticket_menu.text = "%d/%d" % [MenuBookData.found_count(), MenuBookData.total_recipes()]
	var done := 0
	for r in rooms:
		if r.cleared:
			done += 1
	_ticket_rooms.text = "%d/%d" % [done, rooms.size()] if zone < 0 else "%d" % PlateData.route.size()
	_ticket_order.text = StoryData.ticket_line()
	_ticket_order.get_parent().visible = _ticket_order.text != ""


func _show_banner(text: String, col: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override(&"font_color", col)
	var tw := _banner.create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.2)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.6)


func _fade_to(a: float, t: float) -> void:
	var tw := _fade.create_tween()
	tw.tween_property(_fade, "color:a", a, t)
	await tw.finished


## Bản đồ = đĩa sứ (HUD v4): vành kem, vòng chấm, lòng tối. Phòng = đĩa nhỏ kem (phòng hiện tại vàng),
## đường nối = vệt sốt đỏ chấm. Phòng kề chưa đi: đĩa mờ. Icon phòng vẽ cỡ 20 (svg).
func _draw_map() -> void:
	var mc := _minimap.size * 0.5
	var k := _minimap.size.x / 210.0
	if zone >= 0:
		_draw_radar(mc, k)   # user 2026-12-06: bản đồ cả đảo trong trận rối → radar tròn quanh người chơi
		return
	_minimap.draw_circle(mc, 102.0 * k, UISkin.INK)
	_minimap.draw_circle(mc, 98.0 * k, Color("5a6988"))
	_map_badge(mc, 102.0 * k)
	var dots := 72
	for i in dots:
		var a := TAU * i / dots
		_minimap.draw_circle(mc + Vector2.from_angle(a) * 89.0 * k, 1.2, Color("c0cbdc"))
	_minimap.draw_circle(mc, 80.0 * k, Color("c0cbdc"))
	_minimap.draw_circle(mc, 76.0 * k, Color(0.149, 0.169, 0.267))
	if rooms.is_empty() or cur < 0:
		return
	var cs := 37.0 * k
	var pr := 14.0 * k
	var origin: Vector2i = rooms[cur].cell
	var inner := 76.0 * k - pr
	var sauce := Color(0.894, 0.231, 0.267)
	var shown: Array = []
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		var known: bool = r.visited
		if not known:
			for d in DIRS:
				for j in rooms.size():
					if rooms[j].visited and rooms[j].cell == r.cell + d:
						known = true
		var rel: Vector2 = Vector2(r.cell - origin) * cs + mc
		if known and rel.distance_to(mc) <= inner:
			shown.append([i, rel])
	# vệt sốt trước, đĩa phòng đè lên
	for e in shown:
		var r: Dictionary = rooms[e[0]]
		for d in DIRS:
			for j in rooms.size():
				if rooms[j].cell == r.cell + d and (rooms[j].visited or r.visited):
					var a: Vector2 = e[1]
					var b: Vector2 = a + Vector2(d) * cs * 0.5
					var n := int(a.distance_to(b) / 8.0)
					for t in range(1, n + 1):
						_minimap.draw_circle(a.lerp(b, float(t) / n), 1.8, sauce)
	for e in shown:
		var i: int = e[0]
		var r: Dictionary = rooms[i]
		var rel: Vector2 = e[1]
		var fill := Color(0.996, 0.906, 0.38) if i == cur else UISkin.CREAM
		if not r.visited:
			fill = UISkin.CREAM.darkened(0.45)
		_minimap.draw_circle(rel, pr + 2.0, UISkin.INK)
		_minimap.draw_circle(rel, pr, fill)
		if i != cur:
			_minimap.draw_arc(rel, pr - 4.0, 0.0, TAU, 32, Color(UISkin.MIST, 0.8), 1.0, true)
		var ic := Icons.room(r.type)
		if ic:
			var isz := Vector2(20, 20)
			_minimap.draw_texture_rect(ic, Rect2((rel - isz * 0.5).round(), isz), false,
					Color(1, 1, 1, 1.0 if r.visited else 0.55))


static var _badge_tex: Texture2D


## Huy hiệu tròn giữa mép trên bản đồ: lòng mực, viền bạc, icon la bàn trắng đặc
func _map_badge(mc: Vector2, rim: float) -> void:
	if _badge_tex == null:
		var t: Texture2D = load("res://assets/ui/svg/clock/compass.svg")
		_badge_tex = ImageTexture.create_from_image(t.get_image())
	var c := (mc + Vector2(0, -rim)).round()
	_minimap.draw_circle(c, 15.0, UISkin.INK)
	_minimap.draw_circle(c, 13.0, Color("3a4466"))
	_minimap.draw_arc(c, 13.0, 0.0, TAU, 32, Color("c0cbdc"), 2.0, true)
	_minimap.draw_texture_rect(_badge_tex, Rect2(c - Vector2(9, 9), Vector2(18, 18)), false)


## Radar trong khu: vành sứ, tâm = người chơi, quái = chấm đỏ, trùm = chấm lớn. Bản đồ đảo xem ở Nhật Ký (B).
const RADAR_M := 24.0
func _draw_radar(mc: Vector2, k: float) -> void:
	var rr := 92.0 * k
	_minimap.draw_circle(mc, rr + 4.0, UISkin.INK)
	_minimap.draw_circle(mc, rr, Color(0.11, 0.13, 0.2, 0.82))
	_minimap.draw_arc(mc, rr * 0.5, 0.0, TAU, 48, Color(UISkin.MIST, 0.18), 1.0, true)
	_minimap.draw_arc(mc, rr - 2.0, 0.0, TAU, 64, Color("c0cbdc"), 2.0, true)
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0)
		_minimap.draw_line(mc + d * (rr - 10.0), mc + d * (rr - 3.0), Color("c0cbdc"), 2.0)
	_map_badge(mc, rr + 4.0)
	var lp: Node3D = hg.local_player() if hg else null
	if lp == null or horde == null:
		return
	var me := Vector2(lp.global_position.x, lp.global_position.z)
	var s := (rr - 6.0) / RADAR_M
	for i in horde.pos.size():
		if horde.state[i] != 1:
			continue
		var rel := (horde.pos[i] - me) * s
		if rel.length() > rr - 6.0:
			continue
		var boss := i == horde.boss_idx
		_minimap.draw_circle(mc + rel, 5.0 if boss else 2.2, Color(1.0, 0.33, 0.3) if boss else Color(0.93, 0.36, 0.33, 0.9))
	_minimap.draw_circle(mc, 5.0, UISkin.INK)
	_minimap.draw_circle(mc, 3.5, Color(0.996, 0.906, 0.38))


# =================================================================== CÂY NGUYÊN LIỆU
## Chủ phòng: tung xúc xắc xem khu này có cây nguyên liệu không.
## Khu 1 (sát lối vào) không có. Từ khu 2: 30%, mỗi khu sâu hơn +12% (tối đa 80%).
## Cây vàng (ra nguyên liệu Hoàng Kim) chỉ từ khu 4 trở đi, 20% mỗi cây. Khu Kho Bí Mật luôn có 1 cây.
func _roll_trees(r: Dictionary) -> void:
	if r.type in ["boss"] or (r.type == "start" and not "--trees" in OS.get_cmdline_user_args()):
		return
	var depth: int = r.depth
	var n := 0
	if r.type == "harvest":
		n = 3
	elif r.type == "pantry":
		n = 1
	elif depth >= 2:
		var chance := minf(0.3 + 0.12 * (depth - 2), 0.8)
		if randf() < chance:
			n = 2 if randf() < chance * 0.35 else 1
	if "--trees" in OS.get_cmdline_user_args():
		n = 2   # kiểm thử: khu nào cũng có cây
	if n == 0:
		return
	var data: Array = []
	var tries := 0
	while data.size() < n and tries < 60:
		tries += 1
		var p := Vector2(randf_range(-7.5, 7.5), randf_range(-4.5, 4.5))
		if p.length() < 2.5:
			continue
		var ok := true
		for pil in horde.pillars:
			if p.distance_to(Vector2(pil.x, pil.y)) < 2.4:
				ok = false
		for d in data:
			if p.distance_to(Vector2(d[0], d[1])) < 3.0:
				ok = false
		if not ok:
			continue
		var kind: String = region.ingredient_trees.keys().pick_random()   # bắp sấm trồng ở vườn làng, không mọc ngoài run
		var golden := (depth >= (3 if zone >= 0 else 4) and randf() < 0.2) or ("--trees" in OS.get_cmdline_user_args() and data.size() == 1)
		data.append([p.x, p.y, kind, golden])
	if not data.is_empty():
		_spawn_trees.rpc(data)


func _clear_trees() -> void:
	for tr in _trees:
		if is_instance_valid(tr.node):
			tr.node.queue_free()
	_trees.clear()


@rpc("authority", "call_local", "reliable")
func _spawn_trees(data: Array) -> void:
	_clear_trees()
	for d in data:
		var pos := Vector2(d[0], d[1])
		var node := _build_ingredient_tree(d[2], d[3])
		node.position = Vector3(pos.x, 0, pos.y)
		node.scale = Vector3(0.2, 0.2, 0.2)
		node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_QUAD).set_delay(0.3)
		_trees.append({"node": node, "pos": pos, "kind": d[2], "golden": d[3], "hp": node.max_hp(), "alive": true})
		if multiplayer.is_server():
			horde.pillars.append(Vector3(pos.x, pos.y, 0.55))
	if not data.is_empty():
		var any_gold := false
		for d in data:
			any_gold = any_gold or d[3]
		_show_banner("A GOLDEN ingredient tree!" if any_gold else "Ingredient tree spotted! Chop it!",
				Color(1, 0.85, 0.3) if any_gold else Color(0.7, 1.0, 0.6))


## Cây nguyên liệu lấy từ scene của vùng (region.ingredient_trees). Cây vàng: bật golden.
func _build_ingredient_tree(kind: String, golden: bool) -> IngredientTree:
	var ps: PackedScene = region.ingredient_trees[kind]
	var tr: IngredientTree = ps.instantiate()
	tr.golden = golden
	hg.add_child(tr)
	return tr


## Chủ phòng: đòn chém trúng cây nguyên liệu gần điểm đánh.
## Cơ chế boss đang gắn trong sân boss.
func _mechanics() -> Array[BossMechanic]:
	return _arena.mechanics() if _arena and _boss >= 0 else [] as Array[BossMechanic]


func hit_trees(origin: Vector2, radius: float) -> void:
	for m in _mechanics():
		m.on_player_hit(origin, radius)
	for i in _trees.size():
		var tr: Dictionary = _trees[i]
		if not tr.alive or tr.pos.distance_to(origin) > radius + 0.8:
			continue
		tr.hp -= 1
		# khu Hái: nhát đầu đánh thức cây, gọi đám nguyên liệu canh cây ra quanh gốc (không đứng chặt suông)
		if rooms[cur].type == "harvest" and not tr.get("woke", false):
			tr["woke"] = true
			var ids := horde.spawn_group(3 + int(rooms[cur].depth), 0.3, 1.0, 1.0)
			for id in ids:
				horde.pos[id] = tr.pos + Vector2.from_angle(randf() * TAU) * randf_range(1.6, 2.6)
			_fx_spawn.rpc(_spawn_points(ids))
		if tr.hp <= 0:
			tr.alive = false
			# quả nổ tung: gây sát thương bầy quái xung quanh
			if tr.kind == "firework":
				horde.apply_hit(tr.pos, Vector2.ZERO, 3.4, 45.0, 7.0, 10.0)
			else:
				for j in horde.nearest_alive(tr.pos, 8, 6.0, PackedInt32Array()):
					horde.apply_hit(horde.pos[j], Vector2.ZERO, 0.6, 35.0, 1.0)
			_tree_burst.rpc(i)
		else:
			_tree_hit.rpc(i, tr.hp)


## Cây rung lắc khi bị chặt, lá + quả rơi lả tả.
@rpc("authority", "call_local", "unreliable")
func _tree_hit(i: int, hp_left: int) -> void:
	if i >= _trees.size():
		return
	var tr: Dictionary = _trees[i]
	# mỗi nhát chặt cây nạp thanh Phục Vụ (cây là nguyên liệu: chặt cũng là nấu)
	hg.call(&"_menu_gain", TREE_INSP)
	var canopy: Node3D = tr.node.get_node("Canopy")
	var tw := canopy.create_tween()
	var side := 1.0 if randf() < 0.5 else -1.0
	tw.tween_property(canopy, "rotation:z", 0.16 * side, 0.06)
	tw.tween_property(canopy, "rotation:z", -0.1 * side, 0.1)
	tw.tween_property(canopy, "rotation:z", 0.04 * side, 0.1)
	tw.tween_property(canopy, "rotation:z", 0.0, 0.12)
	var base: Vector3 = tr.node.position
	FX.sparks(hg, base + Vector3.UP * 2.0, Color(0.5, 0.8, 0.3), 10, 3.0, 0.7)
	FX.damage_number(hg, base + Vector3.UP * 1.5, "CHOP! %d" % hp_left, Color(0.9, 1.0, 0.7))


## Cây nổ tung: pháo hoa (Cây Pháo Hoa) hoặc sét giáng (Bắp Sấm), còn lại gốc cây, nguyên liệu văng ra.
@rpc("authority", "call_local", "reliable")
func _tree_burst(i: int) -> void:
	if i >= _trees.size():
		return
	var tr: Dictionary = _trees[i]
	GameState.quest_event("trees")
	var base: Vector3 = tr.node.position
	var canopy: Node3D = tr.node.get_node("Canopy")
	var tw := canopy.create_tween()
	tw.tween_property(canopy, "scale", Vector3(1.3, 1.3, 1.3), 0.08)
	tw.tween_property(canopy, "scale", Vector3(0.01, 0.01, 0.01), 0.2)
	tw.tween_callback(canopy.queue_free)
	GameState.shake(0.5)
	if tr.kind == "firework":
		var cols := [Color(1, 0.3, 0.3), Color(1, 0.85, 0.3), Color(0.5, 0.8, 1.0), Color(1, 0.5, 0.9)]
		for k in 5:
			var off := Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
			FX.play(hg, "flavor_boom", base + off)
			FX.sparks(hg, base + off + Vector3.UP * (2.0 + k * 0.4), cols[k % 4], 24, 6.0, 0.8)
	else:
		for k in 4:
			var off := Vector3(randf_range(-2.0, 2.0), 0, randf_range(-2.0, 2.0))
			FX.lightning(hg, base + off + Vector3(0, 8, 0), base + off, 0.3, 1.2)
		FX.play(hg, "flavor_shock", base)
	var n := 7 if tr.golden else 5
	for k in n:
		_spawn_drop(base + Vector3.UP * 1.6, tr.kind, tr.golden)
	FX.damage_number(hg, base + Vector3.UP * 2.4, "HARVEST!" if not tr.golden else "GOLDEN HARVEST!",
			Color(1, 0.85, 0.3), true)


## Một nguyên liệu văng ra theo đường cong, rơi xuống nảy nhẹ, rồi bay về người chơi khi lại gần.
func _spawn_drop(from: Vector3, kind: String, golden: bool) -> void:
	# hình + văng / nảy / nhấp nhô nằm trong scenes/fx/ground_drop.tscn (hoạt ảnh "toss")
	var dr: GroundDrop = preload("res://scenes/fx/ground_drop.tscn").instantiate()
	hg.add_child(dr)
	dr.position = Vector3(from.x, 0.0, from.z)
	dr.setup(LarderData.drop_icon(String(ITEM_IDS[kind])), Color(1.6, 1.3, 0.5) if golden else Color.WHITE, true)
	var to := Vector3(from.x + randf_range(-2.2, 2.2), 0.0, from.z + randf_range(-2.2, 2.2))
	dr.create_tween().tween_property(dr, "position", to, 0.55)
	_drops.append({"node": dr, "kind": kind, "golden": golden, "t": 0.0})


func _update_drops(delta: float) -> void:
	if _drops.is_empty():
		return
	var lp: Node3D = hg.local_player()
	var keep: Array = []
	for d in _drops:
		var sp: GroundDrop = d.node
		if not is_instance_valid(sp):
			continue
		d.t += delta
		# HÀNG NGUY HIỂM: nguyên liệu nằm dưới đất không ngoan ngoãn
		if d.t > 0.85 and _drop_hazard(d, delta):
			sp.queue_free()
			continue
		if lp and d.t > 0.9:
			var to := Vector3(lp.global_position.x, 0.0, lp.global_position.z)
			var dist := sp.position.distance_to(to)
			# lại gần là tự bay vào người
			if dist < 2.8 or d.get("pull", false):
				if not d.get("pull", false):
					sp.pull()
				d.pull = true
				var spd: float = 6.0 + (2.8 - minf(dist, 2.8)) * 9.0
				sp.position = sp.position.move_toward(to, spd * delta)
			if dist < 0.55:
				_collect(d)
				sp.queue_free()
				continue
		keep.append(d)
	_drops = keep


## Trả về true nếu nguyên liệu tự huỷ (nổ / xì điện hết).
## Anh Đào: ngòi cháy 3 giây (vàng 4 giây) rồi nổ, đau cả quái lẫn người đứng gần.
## Bắp Sấm: cứ 1 giây phóng điện vào quái gần nhất, 8 giây thì xì hết điện, mất luôn.
func _drop_hazard(d: Dictionary, delta: float) -> bool:
	var sp: Sprite3D = (d.node as GroundDrop).art
	var p := (d.node as Node3D).position
	var p2 := Vector2(p.x, p.z)
	if d.kind == "firework":
		var fuse: float = (4.0 if d.golden else 3.0) - (d.t - 0.85)
		# nhấp nháy đỏ nhanh dần + tia lửa ở ngòi
		var rate := lerpf(3.0, 16.0, clampf(1.0 - fuse / 3.0, 0.0, 1.0))
		var blink := sin(d.t * rate * TAU) > 0.0
		var base := Color(1.6, 1.3, 0.5) if d.golden else Color.WHITE
		sp.modulate = Color(2.6, 0.5, 0.3) if blink and fuse < 1.0 else (Color(2.2, 0.6, 0.4) if blink else base)
		d["spark"] = float(d.get("spark", 0.0)) - delta
		if d.spark <= 0.0:
			d.spark = 0.12
			FX.sparks(hg, p + Vector3(0.05, 0.25, 0), Color(1.0, 0.75, 0.3), 3, 1.5, 0.25)
		if fuse <= 0.0:
			var r := 2.0 if d.golden else 1.6
			FX.explosion(hg, p, r)
			FX.ground_impact(hg, p, r, Color(1.0, 0.5, 0.15), 0.35)
			FX.damage_number(hg, p + Vector3.UP, "BOOM!", Color(1.0, 0.6, 0.3), true)
			if multiplayer.is_server():
				horde.apply_hit(p2, Vector2.ZERO, r + 0.4, 40.0, 6.0)
			var lp: Node3D = hg.local_player()
			if lp and Vector2(lp.global_position.x, lp.global_position.z).distance_to(p2) < r:
				lp.call(&"take_damage", 1, p)
			return true
	elif d.kind == "thunder":
		d["zap"] = float(d.get("zap", 0.6)) - delta
		sp.modulate = (Color(1.6, 1.3, 0.5) if d.golden else Color.WHITE).lerp(Color(1.2, 1.8, 2.4), 0.5 + 0.5 * sin(d.t * 20.0))
		if d.zap <= 0.0:
			d.zap = 1.0
			var near := horde.nearest_alive(p2, 1, 4.5, PackedInt32Array())
			if near.size() > 0:
				var e := horde.pos[near[0]]
				FX.lightning(hg, p, Vector3(e.x, 0.6, e.y), 0.2, 0.7)
				if multiplayer.is_server():
					horde.hit_one(near[0], 14.0)
			else:
				FX.sparks(hg, p, Color(0.6, 0.9, 1.0), 6, 3.0, 0.2)
		if d.t > 8.85:
			FX.sparks(hg, p, Color(0.6, 0.9, 1.0), 14, 3.5, 0.35)
			FX.damage_number(hg, p + Vector3.UP * 0.6, "fizzled…", Color(0.6, 0.85, 1.0))
			return true
	return false


func _collect(d: Dictionary) -> void:
	GameState.add_item(ITEM_IDS[d.kind], 2 if d.golden else 1)
	var iid := String(ITEM_IDS[d.kind])
	GameState.loot(LarderData.icon(iid), LarderData.ing_name(iid), 2 if d.golden else 1,
			DishDB.FLAVORS[LarderData.flavor(iid)].color)
	hg.set(&"_insp", float(hg.get(&"_insp")) + (5.0 if d.golden else 2.0))
	GameState.run_coins += 4 if d.golden else 1
	_update_coins()
	FX.sparks(hg, (d.node as Node3D).position, Color(1, 0.9, 0.5), 8, 2.0, 0.3)
	FX.sparkle(hg, (d.node as Node3D).position + Vector3.UP * 0.3, Color(1, 0.9, 0.5), 10 if d.golden else 5, 0.35)
	Sfx.play(&"coin", -8.0, 1.0, 0.08, 0.6)
	if d.golden:
		Sfx.play(&"sparkle", -8.0, 1.0, 0.05, 1.0)
	if d.kind == "firework":
		FX.damage_number(hg, (d.node as Node3D).position + Vector3.UP * 0.6, "DEFUSED!", Color(0.7, 1.0, 0.6))


## Giãn phòng theo ROOM_SCALE: tường, rừng/bụi bao quanh, vùng quái, giới hạn camera. Bỏ thảm cỏ.
func _widen_room() -> void:
	var k := ROOM_SCALE
	horde.set_arena_half(horde.arena_half * k)
	var walls := hg.get_node_or_null("Walls")
	if walls:
		for body in walls.get_children():
			var b := body as Node3D
			b.position = Vector3(b.position.x * k, b.position.y, b.position.z * k)
			var along_x := absf(b.position.z) > absf(b.position.x)
			for c in b.get_children():
				var n3 := c as Node3D
				if along_x:
					n3.position.x *= k
				else:
					n3.position.z *= k
				var cs := c as CollisionShape3D
				if cs and cs.shape is BoxShape3D:
					var sh := cs.shape.duplicate() as BoxShape3D
					if along_x:
						sh.size.x *= k
					else:
						sh.size.z *= k
					cs.shape = sh
	for n in ["Forest", "Bushes"]:
		var nd := region.get_node_or_null(n)
		if nd:
			for c in nd.get_children():
				var n3 := c as Node3D
				n3.position = Vector3(n3.position.x * k, n3.position.y, n3.position.z * k)
	var grass := region.get_node_or_null("Grass")
	if grass:
		grass.queue_free()
	if cam_rig_bounds_ok():
		var rig := hg.get(&"cam_rig") as Node3D
		var r: Rect2 = rig.get(&"bounds")
		rig.set(&"bounds", Rect2(r.position * k, r.size * k))


func cam_rig_bounds_ok() -> bool:
	var rig = hg.get(&"cam_rig")
	return rig != null and (rig as Object).get(&"bounds") != null


# =================================================================== ĐĨA THẾ GIỚI
## Chủ phòng: dọn xong khu -> mở Đĩa Thế Giới chọn khu kề (lửa trại: có thể về làng).
func _open_plate() -> void:
	if state == "done" or not is_inside_tree():
		return
	if _plate == null:
		_plate = PlateMap.new()
		add_child(_plate)
		_plate.picked.connect(func(z: int):
			if state == "cleared":
				_enter_zone.rpc(z, -1))
		_plate.home.connect(func(): hg.call(&"end_run", true))
	_plate.open(zone, PlateData.has_camp(zone))


## Sơ chế (GDD v3): sau băng tên khu, một dòng ngắn cho biết loài nào cần cách nào
const SPECIES := ["Cherry", "Corn", "Chili", "Shroom"]
func _prep_hint() -> void:
	if rooms.is_empty() or not rooms[cur].type in ["hunt", "elite", "harvest"]:
		return
	var parts: Array[String] = []
	var seen := {}
	for k in horde.kind_pool:
		var pr: String = HordeManager.TYPES[k].get("prep", "")
		if k < SPECIES.size() and pr != "" and not seen.has(k):
			seen[k] = true
			parts.append("%s: %s" % [SPECIES[k], PrepData.SHORT[pr]])
	if parts.is_empty():
		return
	var line := "  ·  ".join(parts)
	get_tree().create_timer(2.6).timeout.connect(func(): GameState.say(line, Color(0.9, 0.95, 1.0)))


## Phím B: xem Nhật Ký (đường đã đi), chỉ để xem; đi tiếp bằng khe vách.
func _unhandled_input(event: InputEvent) -> void:
	if zone < 0 or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if (event as InputEventKey).physical_keycode != KEY_B:
		return
	if _plate == null:
		_plate = PlateMap.new()
		add_child(_plate)
	if _plate.visible:
		_plate.close()
	else:
		_plate.open(zone, false, true)
	get_viewport().set_input_as_handled()


# =================================================================== CỐT TRUYỆN
## Ký ức chớp (Cảnh 0.4): màn loé trắng rồi một câu ký ức.
func _memory_flash(id: String) -> void:
	StoryData.mark(id)
	var fl := ColorRect.new()
	fl.color = Color(1, 1, 1, 0.0)
	fl.set_anchors_preset(Control.PRESET_FULL_RECT)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cl := CanvasLayer.new()
	cl.layer = 39
	cl.add_child(fl)
	add_child(cl)
	var tw := fl.create_tween()
	tw.tween_property(fl, "color:a", 0.9, 0.15)
	tw.tween_property(fl, "color:a", 0.0, 1.0)
	tw.tween_callback(cl.queue_free)
	DialogueBox.play(self, StoryData.lines(id), 4.0)


## Đường Ghép (bản đồ bước 4, Cảnh 1.2): sang vùng kề -> cặp vị đó +1 bậc tới hết chuyến (tối đa 3 lần).
func _pair_step(a: int, b: int) -> void:
	var fa := PlateData.flavor(a)
	var fb := PlateData.flavor(b)
	RunBuild.route_pair(fa, fb)
	var bd = hg.get(&"build")
	if bd is RunBuild:
		bd.recompute()
	var name_a: String = DishDB.FLAVORS[fa].name
	var name_b: String = DishDB.FLAVORS[fb].name
	# sau băng tên khu
	get_tree().create_timer(3.2).timeout.connect(func():
		_show_banner("Flavor Pair: %s · %s" % [name_a, name_b], UISkin.GOLD)
		Sfx.play(&"reward", -4.0))
	if not StoryData.seen("1.2"):
		StoryData.mark("1.2")
