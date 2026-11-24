class_name FloorRun
extends Node
## Một chuyến săn ngoài trời: một vùng đất gồm nhiều khu vực nối nhau bằng cổng gỗ (không phải hầm ngục).
## - Vào phòng: cửa khoá, quái ra theo từng đợt (số lượng hữu hạn).
## - Dọn sạch phòng: cửa mở, thấy loại phòng phía sau mỗi cửa, tự chọn đường đi.
## - Khu cuối là Boss. Hạ boss = săn xong vùng, về làng với số xu kiếm được.
## - Từ khu thứ 2 trở đi có tỉ lệ gặp cây nguyên liệu (khu càng sâu càng hay gặp, cây vàng từ khu 4).
## Chủ phòng quyết định mọi thứ, máy khách nhận qua RPC.

const ROOM_INFO := {
	"start": {"name": "Trailhead", "icon": "🚩", "color": Color(0.85, 0.85, 0.8)},
	"hunt": {"name": "Hunting Meadow", "icon": "⚔", "color": Color(1.0, 0.6, 0.4)},
	"elite": {"name": "Elite Nest", "icon": "💀", "color": Color(0.85, 0.5, 1.0)},
	"camp": {"name": "Campfire", "icon": "🔥", "color": Color(1.0, 0.8, 0.35)},
	"pantry": {"name": "Hidden Grove", "icon": "🎁", "color": Color(0.5, 1.0, 0.6)},
	"boss": {"name": "Boss Clearing", "icon": "👑", "color": Color(1.0, 0.3, 0.25)},
}
## Bắc, Đông, Nam, Tây (trên bản đồ: y âm = Bắc = phía xa camera)
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DOOR_POS := [Vector2(0, -7.0), Vector2(10.0, 0), Vector2(0, 7.0), Vector2(-10.0, 0)]
## Bố cục cột đá cho mỗi phòng (mỗi cột: x, z)
const LAYOUTS := [
	[Vector2(-5.5, -3.0), Vector2(5.5, -3.0), Vector2(-5.5, 3.5), Vector2(5.5, 3.5)],
	[Vector2(-3.0, -2.5), Vector2(3.0, -2.5), Vector2(-3.0, 2.5), Vector2(3.0, 2.5)],
	[Vector2(-7.0, 0.0), Vector2(7.0, 0.0), Vector2(0.0, -4.0), Vector2(0.0, 4.2)],
	[Vector2(-6.5, -4.5), Vector2(6.5, 4.5), Vector2(-2.0, 1.5), Vector2(2.5, -1.5)],
]
const ROOM_COUNT := 10
const REGION_NAME := "Firework Grove"
const GRASS := preload("res://shaders/grass_ground.gdshader")
const ICONS := {"firework": preload("res://assets/sprites/icon_blast_cherry.png"),
		"thunder": preload("res://assets/sprites/icon_lightning_corn.png")}
const ITEM_IDS := {"firework": &"blast_cherry", "thunder": &"lightning_corn"}
var _ground_mat: ShaderMaterial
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
var _boss_phase := 1
var _boss_cd := 2.0
var _boss_last := ""
var _dash_t := -1.0            # đang lao: thời gian còn lại
var _dash_from := Vector2.ZERO
var _dash_to := Vector2.ZERO
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _arena: Node3D
var _move_cd := 0.0
# hình ảnh
var _doors: Array = [null, null, null, null]
var _ui: CanvasLayer
var _minimap: Control
var _banner: Label
var _room_label: Label
var _coin_label: Label
var _fade: ColorRect
var _boss_bar: ProgressBar
var _boss_name: Label


func _ready() -> void:
	name = "FloorRun"
	_build_ui()
	_outdoor_setup.call_deferred()


# =================================================================== CẢNH NGOÀI TRỜI
## Biến sân đá thành một khoảng rừng ngoài trời: nền cỏ, rừng cây bao quanh, cỏ lắc theo gió, phấn hoa.
func _outdoor_setup() -> void:
	var fl := hg.get_node_or_null("Floor") as MeshInstance3D
	if fl:
		_ground_mat = ShaderMaterial.new()
		_ground_mat.shader = GRASS
		fl.material_override = _ground_mat
	for n in ["Torches", "EmberMotes"]:
		var nd := hg.get_node_or_null(n)
		if nd:
			nd.queue_free()
	var we := hg.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		var env: Environment = we.environment.duplicate()
		var sky := Sky.new()
		var psm := ProceduralSkyMaterial.new()
		psm.sky_top_color = Color(0.35, 0.55, 0.85)
		psm.sky_horizon_color = Color(1.0, 0.8, 0.6)
		psm.ground_horizon_color = Color(0.5, 0.45, 0.35)
		sky.sky_material = psm
		_sky_mat = psm
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.4
		env.volumetric_fog_density = 0.006
		env.volumetric_fog_albedo = Color(1.0, 0.9, 0.75)
		env.tonemap_exposure = 0.85
		# glow của hầm tối quá mạnh ngoài trời: chỉ giữ cho lửa / phép thật sáng
		env.glow_intensity = 0.3
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.8
		env.adjustment_saturation = 1.05
		we.environment = env
		_env = env
	var sun := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if sun:
		sun.rotation_degrees = Vector3(-40, -32, 0)
	# rừng bao quanh khu vực (ngoài tường đá)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var placed := 0
	while placed < 70:
		var p := Vector2(rng.randf_range(-17, 17), rng.randf_range(-13, 12))
		if absf(p.x) < 11.6 and absf(p.y) < 8.8:
			continue
		if p.y > 8.8 and absf(p.x) < 14.0:
			continue   # phía sát camera: không đặt cây (che màn hình)
		Nature.tree(hg, Vector3(p.x, 0, p.y), rng.randf_range(0.9, 1.5))
		placed += 1
	for k in 18:
		var a := rng.randf() * TAU
		Nature.bush(hg, Vector3(cos(a) * 10.4, 0, sin(a) * 7.3), rng.randf_range(0.8, 1.3))
	Nature.grass_field(hg, Rect2(-10.5, -7.6, 21, 15.2), 420)
	Nature.motes(hg, Vector3(11, 2.0, 8), Color(1.0, 0.95, 0.6), 50, 2.0)
	# cột đá giữa sân: giữ làm đá đứng, thêm bụi cây quanh chân (cây cao sẽ che mất cảnh đánh)
	var pil_root: Node = hg.get_node_or_null("Pillars")
	if pil_root:
		for pil in pil_root.get_children():
			Nature.bush(pil, Vector3(0.55, 0, 0.35), 0.9)
			Nature.bush(pil, Vector3(-0.5, 0, -0.3), 0.7)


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
	generate(randi())
	_enter_room.rpc(_map_data(), 0, -1)


# =================================================================== VÀO PHÒNG
@rpc("authority", "call_local", "reliable")
func _enter_room(map: Array, idx: int, from_dir: int) -> void:
	_load_map(map)
	state = "moving"
	await _fade_to(1.0, 0.25)
	cur = idx
	rooms[idx].visited = true
	var t: String = rooms[idx].type
	var info: Dictionary = ROOM_INFO[t]
	_dress_room(idx, t)
	# đặt người chơi của máy mình ở cửa vừa bước vào (phía đối diện)
	var lp: Node3D = hg.local_player()
	if lp:
		var at := Vector3.ZERO
		if from_dir >= 0:
			var entry: Vector2 = DOOR_POS[(from_dir + 2) % 4]
			at = Vector3(entry.x, 0, entry.y) * 0.78
		lp.global_position = at
		lp.set(&"net_pos", at)
		lp.set(&"velocity", Vector3.ZERO)
	_room_label.text = "%s  %s" % [info.icon, info.name]
	if "--perf-log" in OS.get_cmdline_user_args():
		print("ROOM enter ", idx, " ", t, " cleared=", rooms[idx].cleared)
	_minimap.queue_redraw()
	if multiplayer.is_server():
		_start_room(idx)
	await _fade_to(0.0, 0.3)
	_show_banner(info.icon + "  " + info.name, info.color)


## Đổi bố cục cột đá + màu ánh sáng theo loại phòng; dựng cửa.
func _dress_room(idx: int, t: String) -> void:
	var layout: Array = LAYOUTS[(rooms[idx].cell.x * 7 + rooms[idx].cell.y * 13 + 100) % LAYOUTS.size()]
	var pil_root: Node = hg.get_node_or_null("Pillars")
	var pils: Array[Vector3] = []
	if pil_root:
		for k in pil_root.get_child_count():
			var p := pil_root.get_child(k) as Node3D
			var v: Vector2 = layout[k % layout.size()]
			p.position = Vector3(v.x, 0, v.y)
			pils.append(Vector3(v.x, v.y, 0.75))
	horde.pillars = pils
	var moon := hg.get_node_or_null("MoonLight") as DirectionalLight3D
	if moon:
		moon.light_color = {"boss": Color(1.0, 0.74, 0.58), "elite": Color(0.85, 0.7, 1.0),
				"camp": Color(1.0, 0.75, 0.45), "pantry": Color(0.85, 1.0, 0.8)}.get(t, Color(1.0, 0.88, 0.7))
		moon.light_energy = 0.85 if t in ["boss", "elite"] else 0.95
	if _ground_mat:
		_ground_mat.set_shader_parameter("seed", float(rooms[idx].cell.x * 37 + rooms[idx].cell.y * 91))
	_clear_trees()
	_boss_arena(t == "boss")
	for d in 4:
		if _doors[d]:
			_doors[d].queue_free()
			_doors[d] = null
		var n := _neighbor(idx, d)
		if n >= 0:
			_doors[d] = _make_door(d, rooms[n].type)
	_set_doors_open(rooms[idx].cleared)


## Chủ phòng: quái theo loại phòng.
func _start_room(idx: int) -> void:
	horde.clear_all()
	hg.call(&"clear_room_fx")
	_boss = -1
	_waves.clear()
	var r: Dictionary = rooms[idx]
	var depth: int = r.depth
	if not r.cleared or r.type == "pantry":
		_roll_trees(r)
	if r.cleared:
		state = "cleared"
		return
	match r.type:
		"hunt":
			var n := 34 + depth * 6
			_waves = [[n, 0.25, 1.0, 1.0], [n + 10, 0.35, 1.0, 1.0], [n + 20, 0.45, 1.0, 1.1]]
		"elite":
			_waves = [[30 + depth * 5, 0.3, 1.0, 1.0], [4, 0.5, 1.7, 9.0], [36 + depth * 5, 0.4, 1.0, 1.2]]
		"boss":
			_waves = [[1, 0.0, 3.2, 55.0]]
			_boss_phase = 1
			_boss_cd = 2.5
			_boss_last = ""
			_dash_t = -1.0
		"start", "camp", "pantry":
			_room_cleared_host(idx)
			return
	state = "fighting"
	_wave_t = 1.2
	_grace = 0.0


func _physics_process(delta: float) -> void:
	_move_cd -= delta
	if cur < 0:
		return
	if multiplayer.is_server() and state == "fighting":
		_host_fight(delta)
	_update_drops(delta)
	if multiplayer.is_server() and "--chop-test" in OS.get_cmdline_user_args():
		_chop_test_t -= delta
		if _chop_test_t <= 0.0:
			_chop_test_t = 0.4
			for tr in _trees:
				if tr.alive:
					hit_trees(tr.pos, 0.1)
					break
	if state == "cleared":
		_check_doors()
		_auto_door(delta)


func _host_fight(delta: float) -> void:
	_wave_t -= delta
	_grace -= delta
	# đợt tiếp theo: khi bầy hiện tại còn ít, hoặc hết giờ chờ
	if not _waves.is_empty() and (_wave_t <= 0.0 or (horde.alive_count < 8 and _grace <= 0.0)):
		var w: Array = _waves.pop_front()
		var ids := horde.spawn_group(w[0], w[1], w[2], w[3])
		if rooms[cur].type == "boss" and _boss < 0 and ids.size() > 0:
			_boss = ids[0]
			_boss_max = horde.hp[_boss]
			_boss_ui.rpc(true, 1.0)
			_say.rpc("👑 THE MOLTEN BLAST CHERRY AWAKENS!", Color(1, 0.4, 0.3))
		_wave_t = 14.0
		_grace = 1.0
		_fx_spawn.rpc(_spawn_points(ids))
	if rooms[cur].type == "boss" and _boss >= 0:
		_boss_ai(delta)
		return
	if _waves.is_empty() and horde.alive_count == 0 and _grace <= 0.0:
		_room_cleared_host(cur)


## Boss: cứ 3.5 giây đập xuống (báo trước bằng vòng đỏ), cứ 7 giây gọi thêm lính.
func _boss_ai(delta: float) -> void:
	if horde.state[_boss] != 1:
		# boss gục: quét sạch lính còn lại
		for i in horde.high:
			if horde.state[i] == 1:
				horde.hit_one(i, 99999.0)
		_boss_ui.rpc(false, 0.0)
		_boss = -1
		_room_cleared_host(cur)
		return
	_boss_sync -= delta
	if _boss_sync <= 0.0:
		_boss_sync = 0.2
		_boss_ui.rpc(true, horde.hp[_boss] / _boss_max)
	_minion_t += delta
	# giai đoạn 2: dưới 50% máu thì nổi giận
	if _boss_phase == 1 and horde.hp[_boss] < _boss_max * 0.5:
		_boss_phase = 2
		_boss_enrage.rpc()
	if _dash_t >= 0.0:
		_dash_t -= delta
		var k := clampf(1.0 - _dash_t / 0.35, 0.0, 1.0)
		horde.pos[_boss] = _dash_from.lerp(_dash_to, k)
		if _dash_t < 0.0:
			_boss_hit_line(_dash_from, _dash_to, 1.1)
			_impact.rpc(_dash_to, 2.0, 3)
	else:
		_boss_cd -= delta
		if _boss_cd <= 0.0:
			_boss_cast()
	if _minion_t >= (9.0 if _boss_phase == 1 else 7.0):
		_minion_t = 0.0
		_fx_spawn.rpc(_spawn_points(horde.spawn_group(12 if _boss_phase == 1 else 16, 0.3, 1.0, 1.0)))


## Chọn và tung một chiêu (chủ phòng). Mỗi chiêu: cảnh báo trên đất -> trúng đòn -> phá mặt đất.
func _boss_cast() -> void:
	var bp: Vector2 = horde.pos[_boss]
	var target := _boss_target(bp)
	var skills := ["slam", "barrage", "dash", "fan"]
	if _boss_phase == 2:
		skills.append("ring")
		skills.append("ring")
	skills.erase(_boss_last)
	var sk: String = skills.pick_random()
	if "--boss-skill" in OS.get_cmdline_user_args():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--skill="):
				sk = a.substr(8)
	_boss_last = sk
	var fast := 0.8 if _boss_phase == 2 else 1.0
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
				for k in (2 if _boss_phase == 1 else 3):
					pts.append(pp + Vector2.from_angle(randf() * TAU) * randf_range(1.2, 2.6))
			for k in pts.size():
				var c := pts[k]
				var dl := (0.9 + k * 0.18) * fast
				_tele.rpc(FX.Tele.CIRCLE, c, Vector2(2.6, 2.6), Vector2.RIGHT, dl, 0.0, 0.0)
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
			_boss_cd = 3.0


func _after(t: float, f: Callable) -> void:
	get_tree().create_timer(t).timeout.connect(func():
		if _boss >= 0 and horde.state[_boss] == 1:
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


## Đòn trúng đất: nổ + nứt + đất đá văng, rồi tan biến dần. kind: 0 dậm, 1 bom, 2 pháo, 3 lao.
@rpc("authority", "call_local", "reliable")
func _impact(at: Vector2, r: float, kind: int) -> void:
	var p := Vector3(at.x, 0, at.y)
	var glow: Color = [Color(1.0, 0.42, 0.1), Color(1.0, 0.3, 0.35), Color(1.0, 0.75, 0.25), Color(1.0, 0.5, 0.15)][kind]
	FX.explosion(hg, p, r, Color(1.0, 0.9, 0.55), glow)
	FX.ground_impact(hg, p, r, glow, 0.25 if kind == 1 else 0.55)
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


@rpc("authority", "call_local", "reliable")
func _boss_enrage() -> void:
	_show_banner("🔥 MOLTEN BLAST CHERRY IS ENRAGED!", Color(1.0, 0.4, 0.25))
	GameState.shake(0.8)
	if _arena and _arena.has_meta(&"crack"):
		var m: ShaderMaterial = _arena.get_meta(&"crack")
		m.set_shader_parameter("glow", Color(1.0, 0.25, 0.08))
	if _env:
		_env.volumetric_fog_albedo = Color(1.0, 0.62, 0.48)


## Bản đồ boss "Bãi Pháo Tàn": sạp hội cháy dở, vết nứt dung nham thở theo nhịp, trời đỏ, tàn lửa bay.
func _boss_arena(on: bool) -> void:
	if _arena:
		_arena.queue_free()
		_arena = null
	if _sky_mat:
		_sky_mat.sky_top_color = Color(0.28, 0.2, 0.26) if on else Color(0.35, 0.55, 0.85)
		_sky_mat.sky_horizon_color = Color(1.0, 0.6, 0.4) if on else Color(1.0, 0.8, 0.6)
	if _env:
		_env.volumetric_fog_density = 0.009 if on else 0.006
		_env.volumetric_fog_albedo = Color(1.0, 0.78, 0.62) if on else Color(1.0, 0.9, 0.75)
	if _ground_mat:
		_ground_mat.set_shader_parameter("grass_a", Color(0.4, 0.44, 0.24) if on else Color(0.38, 0.55, 0.24))
		_ground_mat.set_shader_parameter("grass_b", Color(0.22, 0.24, 0.14) if on else Color(0.22, 0.38, 0.15))
		_ground_mat.set_shader_parameter("dirt_amount", 0.6 if on else 0.35)
	if not on:
		return
	_arena = Node3D.new()
	_arena.name = "BossArena"
	hg.add_child(_arena)
	# vết nứt dung nham lớn giữa sân, sáng lên tối đi theo nhịp thở
	var crack := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9, 9)
	crack.mesh = pm
	var cm := ShaderMaterial.new()
	cm.shader = FX.SCORCH_SHADER
	cm.set_shader_parameter("glow", Color(1.0, 0.4, 0.1))
	cm.set_shader_parameter("seed", 3.0)
	cm.set_shader_parameter("cracks", 11.0)
	cm.set_shader_parameter("radius_m", 4.5)
	crack.material_override = cm
	crack.position = Vector3(0, 0.015, 0)
	crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arena.add_child(crack)
	_arena.set_meta(&"crack", cm)
	var tw := crack.create_tween().set_loops()
	tw.tween_method(func(v: float): cm.set_shader_parameter("heat", v), 0.35, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float): cm.set_shader_parameter("heat", v), 1.0, 0.35, 1.1).set_trans(Tween.TRANS_SINE)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.4, 0.15)
	glow.light_energy = 2.0
	glow.omni_range = 7.0
	glow.position = Vector3(0, 0.8, 0)
	_arena.add_child(glow)
	# sạp hội pháo hoa cháy dở viền quanh sân
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.16, 0.11, 0.08)
	wood.roughness = 1.0
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.55, 0.12, 0.1)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1.0, 0.55, 0.2)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.45, 0.15)
	lamp.emission_energy_multiplier = 2.5
	for k in 10:
		var a := TAU * k / 10.0 + 0.2
		var pos := Vector3(cos(a) * 11.2, 0, sin(a) * 8.2)
		if pos.z > 7.0:
			continue   # phía camera: bỏ trống để không che cảnh đánh
		if (absf(pos.z) < 3.0 and absf(pos.x) > 8.0) or (absf(pos.x) < 3.0 and pos.z < -6.0):
			continue   # chừa chỗ cho cổng gỗ
		var stall := Node3D.new()
		stall.position = pos
		stall.rotation.y = -a + PI * 0.5
		stall.rotation.z = randf_range(-0.12, 0.12)   # nghiêng như sắp sập
		_arena.add_child(stall)
		for sx in [-0.8, 0.8]:
			var post := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 2.0, 0.14)
			post.mesh = bm
			post.material_override = wood
			post.position = Vector3(sx, 1.0, 0)
			stall.add_child(post)
		var roof := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(2.0, 0.06, 1.1)
		roof.mesh = rm
		roof.material_override = cloth
		roof.position = Vector3(0, 2.0, 0.2)
		roof.rotation.x = 0.35
		stall.add_child(roof)
		var lan := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.3
		lan.mesh = sm
		lan.material_override = lamp
		lan.position = Vector3(randf_range(-0.6, 0.6), 1.65, 0.45)
		stall.add_child(lan)
		var lt := lan.create_tween().set_loops()
		lt.tween_property(lan, "rotation:z", 0.25, 1.0 + randf()).set_trans(Tween.TRANS_SINE)
		lt.tween_property(lan, "rotation:z", -0.25, 1.0 + randf()).set_trans(Tween.TRANS_SINE)
		Nature.smoke(stall, Vector3(0, 2.1, 0.2), 0.7)
	Nature.motes(_arena, Vector3(11, 2.5, 8), Color(1.0, 0.5, 0.2), 70, 3.5)
	# thẻ tên boss
	get_tree().create_timer(1.8).timeout.connect(func():
		if _arena:
			_show_banner("👑 MOLTEN BLAST CHERRY\nswallowed the page: Firework Festival", Color(1.0, 0.45, 0.3)))


func _room_cleared_host(idx: int) -> void:
	rooms[idx].cleared = true
	var t: String = rooms[idx].type
	var coins: int = {"hunt": 12, "elite": 30, "boss": 80}.get(t, 0)
	_on_cleared.rpc(idx, coins)


@rpc("authority", "call_local", "reliable")
func _on_cleared(idx: int, coins: int) -> void:
	rooms[idx].cleared = true
	var t: String = rooms[idx].type
	state = "cleared"
	if t in ["hunt", "elite", "boss"]:
		rooms_cleared += 1
	GameState.run_coins += coins
	if "--perf-log" in OS.get_cmdline_user_args():
		print("ROOM cleared ", idx, " ", t, " coins=", GameState.run_coins)
	_update_coins()
	_set_doors_open(true, true)
	_minimap.queue_redraw()
	match t:
		"camp":
			GameState.heal(3)
			_show_banner("🔥 Campfire: rested (+3 hearts)  ·  edit your Cooking Chain [Tab]", ROOM_INFO.camp.color)
		"pantry":
			hg.set(&"_insp", float(hg.get(&"_insp_need")))  # một món miễn phí
			GameState.run_coins += 15
			_update_coins()
			_show_banner("🎁 Hidden Grove: a free dish + 15 coins", ROOM_INFO.pantry.color)
		"boss":
			state = "done"
			_show_banner("🏆 %s HUNTED!  +%d coins" % [REGION_NAME.to_upper(), coins], Color(1, 0.85, 0.3))
			get_tree().create_timer(4.0).timeout.connect(func(): hg.call(&"end_run", true))
		"start":
			_show_banner("%s  ·  find the Boss Clearing 👑" % REGION_NAME, Color(0.9, 0.95, 1.0))
		_:
			if coins > 0:
				_show_banner("Room cleared!  +%d coins" % coins, Color(0.6, 1.0, 0.6))


# =================================================================== CỬA
## Cổng gỗ có dây leo ở mép khu. Khoá: hai cánh đóng + màn gai đỏ. Mở: hai cánh bật ra ngoài.
func _make_door(dir: int, t: String) -> Node3D:
	var info: Dictionary = ROOM_INFO[t]
	var door := Node3D.new()
	hg.add_child(door)
	var dp: Vector2 = DOOR_POS[dir]
	door.position = Vector3(dp.x, 0, dp.y)
	# trục -Z của cổng luôn hướng ra ngoài khu (cánh cổng bật ra phía đó)
	door.rotation.y = [0.0, -PI * 0.5, PI, PI * 0.5][dir]
	# cổng phía camera (nam) nằm giữa camera và nhân vật -> làm hàng rào thấp để không che người
	var low := dir == 2
	var hs := 0.42 if low else 1.0
	var bark := Nature.bark_mat()
	for sx in [-1.25, 1.25]:
		var post := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.18
		cy.bottom_radius = 0.24
		cy.height = 2.7 * hs
		post.mesh = cy
		post.material_override = bark
		post.position = Vector3(sx, 1.35 * hs, 0)
		door.add_child(post)
	if low:
		# đèn lồng nhỏ trên đầu cột thay cho xà ngang
		for sx in [-1.25, 1.25]:
			var cap := MeshInstance3D.new()
			var cs := SphereMesh.new()
			cs.radius = 0.2
			cs.height = 0.32
			cap.mesh = cs
			cap.material_override = Nature.leaf_mat(Color(0.5, 0.75, 0.3), Color(0.2, 0.38, 0.15), 0.6, 0.06)
			cap.position = Vector3(sx, 2.7 * hs + 0.1, 0)
			door.add_child(cap)
	var top := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(3.2, 0.3, 0.36)
	top.mesh = tb
	top.material_override = bark
	top.position = Vector3(0, 2.7, 0)
	top.visible = not low
	door.add_child(top)
	# dây leo trên xà (lắc theo gió)
	var vine := Nature.leaf_mat(Color(0.5, 0.75, 0.3), Color(0.2, 0.38, 0.15), 0.6, 0.06)
	for k in 5:
		var lv := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.3
		sm.height = 0.45
		sm.radial_segments = 8
		sm.rings = 4
		lv.mesh = sm
		lv.material_override = vine
		lv.position = Vector3(-1.4 + k * 0.7, 2.85, randf_range(-0.1, 0.1))
		lv.visible = not low
		door.add_child(lv)
	# hai cánh cổng quay quanh bản lề ở hai cột
	var plank := StandardMaterial3D.new()
	plank.albedo_color = Color(0.5, 0.34, 0.2)
	plank.roughness = 0.9
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "HingeL" if side < 0 else "HingeR"
		hinge.position = Vector3(side * 1.08, 0, 0)
		door.add_child(hinge)
		var leaf := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(1.05, 1.9 * hs, 0.1)
		leaf.mesh = lb
		leaf.material_override = plank
		leaf.position = Vector3(-side * 0.54, 1.0 * hs, 0)
		hinge.add_child(leaf)
		for yy in ([0.3, 0.65] if low else [0.45, 1.55]):
			var bar := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(1.1, 0.12, 0.14)
			bar.mesh = bb
			bar.material_override = bark
			bar.position = Vector3(-side * 0.54, yy, 0.02)
			hinge.add_child(bar)
	# màn gai khi khoá
	var veil := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.2, 2.3 * hs)
	veil.mesh = qm
	var vm := StandardMaterial3D.new()
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	vm.albedo_color = Color(1.0, 0.15, 0.1, 0.35)
	veil.material_override = vm
	veil.position = Vector3(0, 1.15 * hs, 0.12)
	veil.name = "Veil"
	door.add_child(veil)
	var light := OmniLight3D.new()
	light.omni_range = 3.5
	light.light_energy = 1.4
	light.position = Vector3(0, 1.4, 0.7)
	light.name = "Light"
	door.add_child(light)
	var lab := Label3D.new()
	lab.text = "%s\n%s" % [info.icon, info.name]
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font_size = 40
	lab.pixel_size = 0.01
	lab.outline_size = 10
	lab.modulate = info.color
	# cổng nam: chữ nằm thấp ở phía ngoài (dưới màn hình), không đè lên nhân vật
	lab.position = Vector3(-2.9, 1.0, 0) if low else Vector3(0, 3.6, 0)
	if low:
		lab.font_size = 32
	lab.no_depth_test = true
	lab.name = "Label"
	door.add_child(lab)
	door.set_meta(&"color", info.color)
	return door


## Mở / đóng cổng. animate = true: hai cánh bật ra có nảy, bụi + lấp lánh, nhãn nhún lên.
func _set_doors_open(open: bool, animate := false) -> void:
	for d in _doors:
		if d == null:
			continue
		var col: Color = d.get_meta(&"color")
		var hl: Node3D = d.get_node("HingeL")
		var hr: Node3D = d.get_node("HingeR")
		var veil: MeshInstance3D = d.get_node("Veil")
		var vm: StandardMaterial3D = veil.material_override
		var light: OmniLight3D = d.get_node("Light")
		light.light_color = col if open else Color(1.0, 0.25, 0.15)
		var ang := deg_to_rad(105.0) if open else 0.0
		if animate and open:
			var tw: Tween = d.create_tween().set_parallel(true)
			tw.tween_property(hl, "rotation:y", ang, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(hr, "rotation:y", -ang, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
			tw.tween_property(vm, "albedo_color:a", 0.0, 0.4)
			var lab: Label3D = d.get_node("Label")
			var ly := lab.position.y
			tw.tween_property(lab, "position:y", ly + 0.35, 0.25).set_trans(Tween.TRANS_QUAD)
			tw.chain().tween_property(lab, "position:y", ly, 0.3).set_trans(Tween.TRANS_BOUNCE)
			FX.sparks(hg, d.position + Vector3.UP * 0.2, Color(0.6, 0.5, 0.35), 18, 2.5, 0.7, true)
			FX.sparks(hg, d.position + Vector3.UP * 1.5, col, 20, 3.0, 0.6)
		else:
			hl.rotation.y = ang
			hr.rotation.y = -ang
			vm.albedo_color.a = 0.0 if open else 0.35
		veil.visible = true


## Người chơi trên máy mình bước vào cửa đang mở -> xin chủ phòng chuyển phòng.
func _check_doors() -> void:
	var lp: Node3D = hg.local_player()
	if lp == null or _move_cd > 0.0:
		return
	var p := Vector2(lp.global_position.x, lp.global_position.z)
	for d in 4:
		if _doors[d] == null:
			continue
		var dp: Vector2 = DOOR_POS[d]
		if p.distance_to(dp) < 1.3:
			_move_cd = 1.5
			if multiplayer.is_server():
				_go(d)
			else:
				_req_go.rpc_id(1, d)
			return


## Kiểm thử: --auto-doors tự đi sang phòng kề chưa đi (ưu tiên), để chạy thử cả tầng không cần người.
var _auto_t := 0.0
func _auto_door(delta: float) -> void:
	if not multiplayer.is_server() or not "--auto-doors" in OS.get_cmdline_user_args():
		return
	_auto_t += delta
	if _auto_t < 1.5:
		return
	_auto_t = 0.0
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
	if multiplayer.is_server() and state == "cleared":
		_go(dir)


func _go(dir: int) -> void:
	var n := _neighbor(cur, dir)
	if n < 0 or state != "cleared":
		return
	state = "moving"
	_enter_room.rpc(_map_data(), n, dir)


# =================================================================== RPC hình ảnh
@rpc("authority", "call_local", "reliable")
func _say(text: String, col: Color) -> void:
	_show_banner(text, col)


@rpc("authority", "call_local", "unreliable")
func _boss_ui(show: bool, frac: float) -> void:
	_boss_bar.visible = show
	_boss_name.visible = show
	_boss_bar.value = frac * 100.0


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
	# bản đồ nhỏ góc trên phải
	_minimap = Control.new()
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.offset_left = -230
	_minimap.offset_top = 70
	_minimap.offset_right = -20
	_minimap.offset_bottom = 250
	_minimap.draw.connect(_draw_map)
	_ui.add_child(_minimap)
	_room_label = _mk_label(18, Color(1, 0.9, 0.7))
	_room_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_room_label.offset_left = -330
	_room_label.offset_top = 252
	_room_label.offset_right = -20
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coin_label = _mk_label(20, Color(1, 0.85, 0.3))
	_coin_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_coin_label.offset_left = -330
	_coin_label.offset_top = 278
	_coin_label.offset_right = -20
	_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_update_coins()
	_banner = _mk_label(34, Color.WHITE)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -500
	_banner.offset_right = 500
	_banner.offset_top = 110
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	_boss_name = _mk_label(20, Color(1, 0.5, 0.4))
	_boss_name.text = "👑 Molten Blast Cherry"
	_boss_name.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_name.offset_left = -300
	_boss_name.offset_right = 300
	_boss_name.offset_top = 62
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.visible = false
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.offset_left = -300
	_boss_bar.offset_right = 300
	_boss_bar.offset_top = 90
	_boss_bar.offset_bottom = 104
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.25, 0.15)
	fill.set_corner_radius_all(4)
	_boss_bar.add_theme_stylebox_override(&"fill", fill)
	_boss_bar.visible = false
	_ui.add_child(_boss_bar)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)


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
		_coin_label.text = "%d coins this run" % GameState.run_coins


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


## Vẽ bản đồ nhỏ: phòng đã đi (sáng), phòng kề cạnh (mờ, thấy loại phòng), phòng hiện tại (viền trắng).
func _draw_map() -> void:
	if rooms.is_empty() or cur < 0:
		return
	var font := ThemeDB.fallback_font
	var cs := 30.0
	var center := _minimap.size * 0.5
	var origin: Vector2i = rooms[cur].cell
	_minimap.draw_rect(Rect2(Vector2.ZERO, _minimap.size), Color(0, 0, 0, 0.35))
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		var known: bool = r.visited
		if not known:
			for d in DIRS:
				for j in rooms.size():
					if rooms[j].visited and rooms[j].cell == r.cell + d:
						known = true
		if not known:
			continue
		var rel: Vector2 = Vector2(r.cell - origin) * cs + center
		if rel.x < 0 or rel.y < 0 or rel.x > _minimap.size.x or rel.y > _minimap.size.y:
			continue
		# đường nối tới các phòng kề đã đi
		for d in DIRS:
			for j in rooms.size():
				if rooms[j].cell == r.cell + d and (rooms[j].visited or r.visited):
					_minimap.draw_line(rel, rel + Vector2(d) * cs * 0.5, Color(0.6, 0.55, 0.5, 0.8), 2.0)
		var info: Dictionary = ROOM_INFO[r.type]
		var col: Color = info.color
		if not r.visited:
			col = col.darkened(0.6)
		elif r.cleared:
			col = col.lerp(Color(0.4, 0.4, 0.4), 0.35)
		var box := Rect2(rel - Vector2(cs, cs) * 0.38, Vector2(cs, cs) * 0.76)
		_minimap.draw_rect(box, col)
		if i == cur:
			_minimap.draw_rect(box.grow(2.0), Color.WHITE, false, 2.0)
		_minimap.draw_string(font, rel + Vector2(-7, 6), info.icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)


# =================================================================== CÂY NGUYÊN LIỆU
## Chủ phòng: tung xúc xắc xem khu này có cây nguyên liệu không.
## Khu 1 (sát lối vào) không có. Từ khu 2: 30%, mỗi khu sâu hơn +12% (tối đa 80%).
## Cây vàng (ra nguyên liệu Hoàng Kim) chỉ từ khu 4 trở đi, 20% mỗi cây. Khu Kho Bí Mật luôn có 1 cây.
func _roll_trees(r: Dictionary) -> void:
	if r.type in ["boss"] or (r.type == "start" and not "--trees" in OS.get_cmdline_user_args()):
		return
	var depth: int = r.depth
	var n := 0
	if r.type == "pantry":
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
		var kind := "firework" if randf() < 0.6 else "thunder"
		var golden := (depth >= 4 and randf() < 0.2) or ("--trees" in OS.get_cmdline_user_args() and data.size() == 1)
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
		node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_delay(0.3)
		_trees.append({"node": node, "pos": pos, "kind": d[2], "golden": d[3], "hp": 6 if d[3] else 4, "alive": true})
		if multiplayer.is_server():
			horde.pillars.append(Vector3(pos.x, pos.y, 0.55))
	if not data.is_empty():
		var any_gold := false
		for d in data:
			any_gold = any_gold or d[3]
		_show_banner("✨ A GOLDEN ingredient tree!" if any_gold else "🌳 Ingredient tree spotted! Chop it!",
				Color(1, 0.85, 0.3) if any_gold else Color(0.7, 1.0, 0.6))


## Cây Pháo Hoa (anh đào nổ) / Ruộng Bắp Sấm. Cây vàng: quả vàng, phát sáng, có lấp lánh.
func _build_ingredient_tree(kind: String, golden: bool) -> Node3D:
	var root := Node3D.new()
	hg.add_child(root)
	var fruit := StandardMaterial3D.new()
	var fcol := Color(1.0, 0.8, 0.2) if golden else (Color(1.0, 0.2, 0.15) if kind == "firework" else Color(1.0, 0.85, 0.25))
	fruit.albedo_color = fcol
	fruit.emission_enabled = true
	fruit.emission = fcol
	fruit.emission_energy_multiplier = 2.5 if golden else 1.2
	var canopy := Node3D.new()
	canopy.name = "Canopy"
	root.add_child(canopy)
	if kind == "firework":
		var trunk := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.13
		cy.bottom_radius = 0.24
		cy.height = 1.5
		trunk.mesh = cy
		trunk.material_override = Nature.bark_mat()
		trunk.position.y = 0.75
		root.add_child(trunk)
		var leaves := Nature.leaf_mat(Color(1.0, 0.72, 0.8) if not golden else Color(1.0, 0.9, 0.55),
				Color(0.55, 0.3, 0.35) if not golden else Color(0.7, 0.5, 0.2), 3.4, 0.14, 0.15 if golden else 0.0)
		for k in 3:
			var sp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.9 - k * 0.12
			sm.height = sm.radius * 1.6
			sm.radial_segments = 10
			sm.rings = 6
			sp.mesh = sm
			sp.material_override = leaves
			sp.position = Vector3(randf_range(-0.3, 0.3), 1.8 + k * 0.38, randf_range(-0.3, 0.3))
			canopy.add_child(sp)
		for k in 9:
			var c := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 0.11
			cm.height = 0.22
			cm.radial_segments = 6
			cm.rings = 4
			c.mesh = cm
			c.material_override = fruit
			var a := k * TAU / 9.0
			c.position = Vector3(cos(a) * 0.85, 1.6 + (k % 3) * 0.35, sin(a) * 0.85)
			canopy.add_child(c)
	else:
		var stalk := Nature.leaf_mat(Color(0.55, 0.8, 0.3), Color(0.2, 0.4, 0.15), 2.4, 0.2)
		for k in 6:
			var a := k * TAU / 6.0 + randf() * 0.4
			var st := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.03
			cy.bottom_radius = 0.07
			cy.height = 2.4
			st.mesh = cy
			st.material_override = stalk
			st.position = Vector3(cos(a) * 0.45, 1.2, sin(a) * 0.45)
			canopy.add_child(st)
			var cob := MeshInstance3D.new()
			var cb := CapsuleMesh.new()
			cb.radius = 0.09
			cb.height = 0.42
			cob.mesh = cb
			cob.material_override = fruit
			cob.position = Vector3(cos(a) * 0.5, 1.5 + (k % 2) * 0.3, sin(a) * 0.5)
			canopy.add_child(cob)
	var l := OmniLight3D.new()
	l.light_color = fcol
	l.light_energy = 1.6 if golden else 0.8
	l.omni_range = 3.0
	l.position.y = 1.8
	root.add_child(l)
	if golden:
		var tw := l.create_tween().set_loops()
		tw.tween_property(l, "light_energy", 2.4, 0.6)
		tw.tween_property(l, "light_energy", 1.2, 0.6)
		Nature.motes(root, Vector3(1.0, 1.2, 1.0), Color(1.0, 0.85, 0.3), 16, 3.0).position.y = 1.8
	var lab := Label3D.new()
	lab.text = ("✨ Golden " if golden else "") + ("Firework Tree" if kind == "firework" else "Thunder Corn")
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.font_size = 32
	lab.pixel_size = 0.01
	lab.outline_size = 8
	lab.modulate = Color(1, 0.85, 0.35) if golden else Color(0.9, 1.0, 0.8)
	lab.position.y = 3.6
	root.add_child(lab)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.4
	sh.height = 2.0
	cs.shape = sh
	cs.position.y = 1.0
	sb.add_child(cs)
	root.add_child(sb)
	return root


## Chủ phòng: đòn chém trúng cây nguyên liệu gần điểm đánh.
func hit_trees(origin: Vector2, radius: float) -> void:
	for i in _trees.size():
		var tr: Dictionary = _trees[i]
		if not tr.alive or tr.pos.distance_to(origin) > radius + 0.8:
			continue
		tr.hp -= 1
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
			FX.explosion(hg, base + off, 1.3, cols[k % 4], cols[(k + 1) % 4])
			FX.sparks(hg, base + off + Vector3.UP * (2.0 + k * 0.4), cols[k % 4], 24, 6.0, 0.8)
	else:
		for k in 4:
			var off := Vector3(randf_range(-2.0, 2.0), 0, randf_range(-2.0, 2.0))
			FX.lightning(hg, base + off + Vector3(0, 8, 0), base + off, 0.3, 1.2)
		FX.explosion(hg, base, 2.0, Color(0.8, 0.95, 1.0), Color(0.4, 0.7, 1.0))
	var n := 7 if tr.golden else 5
	for k in n:
		_spawn_drop(base + Vector3.UP * 1.6, tr.kind, tr.golden)
	FX.damage_number(hg, base + Vector3.UP * 2.4, "HARVEST!" if not tr.golden else "GOLDEN HARVEST!",
			Color(1, 0.85, 0.3), true)


## Một nguyên liệu văng ra theo đường cong, rơi xuống nảy nhẹ, rồi bay về người chơi khi lại gần.
func _spawn_drop(from: Vector3, kind: String, golden: bool) -> void:
	var sp := Sprite3D.new()
	sp.texture = ICONS[kind]
	sp.pixel_size = 0.03
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = false
	if golden:
		sp.modulate = Color(1.6, 1.3, 0.5)
	hg.add_child(sp)
	sp.position = from
	var to := from + Vector3(randf_range(-2.2, 2.2), 0, randf_range(-2.2, 2.2))
	to.y = 0.35
	var h := randf_range(1.2, 2.0)
	var tw := sp.create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(to, k)
		p.y = lerpf(from.y, to.y, k) + sin(k * PI) * h
		sp.position = p, 0.0, 1.0, 0.55)
	tw.tween_property(sp, "position:y", 0.6, 0.12)
	tw.tween_property(sp, "position:y", 0.35, 0.15).set_trans(Tween.TRANS_BOUNCE)
	_drops.append({"node": sp, "kind": kind, "golden": golden, "t": 0.0})


func _update_drops(delta: float) -> void:
	if _drops.is_empty():
		return
	var lp: Node3D = hg.local_player()
	var keep: Array = []
	for d in _drops:
		var sp: Sprite3D = d.node
		if not is_instance_valid(sp):
			continue
		d.t += delta
		# lơ lửng nhấp nhô
		if d.t > 0.85:
			sp.position.y = 0.35 + sin(d.t * 4.0) * 0.08
		# HÀNG NGUY HIỂM: nguyên liệu nằm dưới đất không ngoan ngoãn
		if d.t > 0.85 and _drop_hazard(d, delta):
			sp.queue_free()
			continue
		if lp and d.t > 0.9:
			var to := lp.global_position + Vector3.UP * 0.7
			var dist := sp.position.distance_to(to)
			# phải tự chạy tới nhặt (hút nhẹ khi đã sát bên)
			if dist < 2.2:
				var spd: float = 6.0 + (2.2 - dist) * 8.0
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
	var sp: Sprite3D = d.node
	var p := sp.position
	var p2 := Vector2(p.x, p.z)
	if d.kind == "firework":
		var fuse: float = (4.0 if d.golden else 3.0) - (d.t - 0.85)
		# nhấp nháy đỏ nhanh dần + tia lửa ở ngòi
		var rate := lerpf(3.0, 16.0, clampf(1.0 - fuse / 3.0, 0.0, 1.0))
		var blink := sin(d.t * rate * TAU) > 0.0
		var base := Color(1.6, 1.3, 0.5) if d.golden else Color.WHITE
		sp.modulate = Color(2.2, 0.6, 0.4) if blink else base
		sp.scale = Vector3.ONE * (1.0 + (0.25 if blink and fuse < 1.0 else 0.0))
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
	hg.set(&"_insp", float(hg.get(&"_insp")) + (5.0 if d.golden else 2.0))
	GameState.run_coins += 4 if d.golden else 1
	_update_coins()
	FX.sparks(hg, (d.node as Node3D).position, Color(1, 0.9, 0.5), 8, 2.0, 0.3)
	if d.kind == "firework":
		FX.damage_number(hg, (d.node as Node3D).position + Vector3.UP * 0.6, "DEFUSED!", Color(0.7, 1.0, 0.6))
