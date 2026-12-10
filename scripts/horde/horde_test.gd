extends Node3D
## Scene thử nghiệm Giai đoạn 1: tối đa 4 người chơi qua mạng + hàng trăm quái.
## Chủ phòng (host) tính toàn bộ quái và gửi ảnh chụp vị trí 15 lần/giây.
## Mỗi máy tự điều khiển nhân vật của mình; nhát chém gửi về chủ phòng để tính sát thương.
##
## Chạy nhanh bằng tham số dòng lệnh (sau dấu --):
##   --host                 mở phòng
##   --join=127.0.0.1       vào phòng
##   --solo                 chơi một mình
##   --horde=500            số quái
##   --perf-log             in số đo hiệu năng ra console mỗi giây
##   --lag=75               giả lập mạng chậm: trễ 75 ms mỗi chiều (≈150 ms đi-về)
##   --loss=5               giả lập mất 5% ảnh chụp vị trí quái

const PORT := 24680
const MAX_PLAYERS := 4
const SNAP_RATE := 15.0
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

@onready var horde: HordeManager = $Horde
@onready var players_root: Node3D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var cam_rig: Node3D = $CameraRig

var role := ""
var _overlay: Label
var _lobby: Control
var _ip_edit: LineEdit
var _snap_acc := 0.0
var _bytes := 0
var _kbps := 0.0
var _perf_acc := 0.0
var _perf_log := false
var _sim_ms := 0.0
var _lag_ms := 0.0
var _loss := 0.0
var _raw_bytes := 0

# ---- build của người chơi trên máy này (Cloche Reveal)
const BASE_SPEED := 5.2
const BASE_CRIT := 5.0
## Anh đào lăn: dài vạch báo trước = HordeManager.ROLL_SPEED * ROLL_TIME
const ROLL_LEN := 6.0
var build := RunBuild.new()
## Chảo Lửa (GDD v3 mục 4): build duy nhất trong chuyến; chảo sống trong scene chuyến nên về làng / chết là xoá
var menu: ChefMenu
var _menu_ui: MenuUI
var _cloche: CanvasLayer
## Hạt thưởng bay vào người (pha lê Cảm Hứng, xu, hạt giống)
var _orbs: OrbField
var _splats: SplatField
var _orb_frame := -1
var _orb_n := 0
var _build_hud: CanvasLayer
var _insp := 0.0
var _insp_need := 12.0
var _chef_level := 1
var _last_kills := 0
var _heal_acc := 0.0
## peer -> [số nhát liên tiếp, ms lần cuối] cho trường phái umami_stack
var _umami := {}
var _ring_t := 0.0
## chủ phòng: peer -> bộ đếm kill của fusion Sweet & Sour / Sugar Rush
var _ss_pot := {}
## Tẩm: peer -> số nhát trúng
var _inf_n := {}
var _rush := {}
var _aura_t := 0.0
var _primes := {}         # id -> nguyên liệu quý nằm dưới đất
var _prime_seq := 0
var _prime_bag: CanvasLayer
var _cook: CanvasLayer      # bảng nấu trong ván (phím C)
var _selfburn_t := 0.0
## Số sát thương + bộ đếm tổng (chỉ máy chủ phòng / chơi đơn có dữ liệu đòn trúng)
var _dmg_ui: DmgNumbers

# ---- món cơ chế (DishDB): trạng thái trên máy người chơi
var _savory := 0          # Savory Broth: số tầng
var _static := 0.0        # Static Popcorn: số tầng điện tích
var _static_acc := 0.0
var _step_n := 0          # đếm bước nấu (mỗi bước thứ 3)
var _espresso_n := 0      # Magma Espresso: số bước còn được tăng sức
var _esp_t := 0.0
var _sleep_t := 0.0
var _mb_t := 0.0          # Magma Beef Meatball
var _mb_charge := 1.0
var _last_hp := -1
var _hurt_ms := -100000
var _dodge_ms := -100000
var _shield := 0          # Stinger Honey: khiên mật ong
# chủ phòng: peer -> trạng thái
var _cap := {}            # Capacitor Spring Rolls: điện tích
var _fuse_of := {}        # Sticky Fuse Salad: con đang gắn ngòi
var _lull_boss := {}      # Lullaby Shroom: ms lần chí mạng boss gần nhất
var _dish_log := false
var _storm_t := 0.0

# ---- Khoảnh khắc dụng cụ
## Khoảnh khắc riêng của từng vũ khí (máy người chơi): Xiên gom quái, Muôi múc nước dùng, Sushi chuỗi đúng nhịp
var _skewer_stack := 0
var _broth := 0
var _sushi_streak := 0
const SKEWER_NEED := 3
const BROTH_NEED := 8
const SUSHI_NEED := 3
## Đồ rơi: trong bán kính này thì tự bay vào người (không cần chạm)
const GROUND_DROP := preload("res://scenes/fx/ground_drop.tscn")
const PICKUP_MAGNET := 2.6
## Hứng Bếp mỗi nguyên liệu nhặt được
const ING_INSP := 3.0

# ---- vũ khí: vũng rượu trên đất (chủ phòng quản lý, mọi máy vẽ)
const PUDDLE_SHADER := preload("res://shaders/puddle.gdshader")
var _puddles: Array[Dictionary] = []     # chủ phòng: {id, pos, r, t, burning, tick}
var _puddle_nodes: Dictionary = {}       # mọi máy: id -> MeshInstance3D
var _puddle_id := 0
var _weapon_label: RichTextLabel
var _heat_bar: ProgressBar
## Xiên Nướng: chủ phòng giữ danh sách quái đang bị xâu của từng người chơi (peer -> Array id)
var _skewers: Dictionary = {}
var _shabu_cd := 0.0
var _broth_heal := 0.0
## Chế độ thám hiểm: tầng nhiều phòng (mặc định khi vào từ làng). Không có thì là sân quái vô tận.
var _juice_ms := 0
var run_mode := false
var floor_run: FloorRun
## phím 1-6: đổi dụng cụ đang cầm (để thử)
const WEAPON_ORDER := ["cleaver", "pan", "spear", "ladle", "sushi", "shaker",
		"rolling_pin", "whisk", "blowtorch", "pepper_mill"]
## Phới Lồng - lốc kem đứng yên (chủ phòng): {pos, t, tick}
var _vortices: Array = []


func _ready() -> void:
	if "--cook-test" in OS.get_cmdline_user_args():
		# thử nấu: túi có sẵn nguyên liệu, rải vài viên quanh người rồi mở bếp
		get_tree().create_timer(3.0).timeout.connect(func():
			GameState.pantry = {"boom": 7, "shock": 3, "spicy": 2, "star": 1}
			GameState.pantry_changed.emit()
			var lp := local_player() as Node3D
			if lp:
				for k in 4:
					_host_spawn_prime("ing:" + DishDB.WHEEL[k], lp.global_position + Vector3(1.5 + k * 0.6, 0, 1.0), 0)
			if "--cook-open" in OS.get_cmdline_user_args():
				_cook.call(&"open"))
	if "--spear-test" in OS.get_cmdline_user_args():
		# thử ném xiên: cứ 1.5s ném sang phải về phía tường
		var tm := Timer.new()
		tm.wait_time = 1.5
		tm.autostart = true
		tm.timeout.connect(func():
			var lp := local_player() as Node3D
			if lp:
				var o0 := Vector2(lp.global_position.x, lp.global_position.z)
				var f0 := Vector2(1, 0)
				for ci in _cuts:   # thử: nhắm vào điểm yếu đầu tiên (ưu tiên trùm)
					if not _cuts[ci].is_empty() and (ci == horde.boss_idx or f0 == Vector2(1, 0)):
						f0 = (_cut_point(ci, _cuts[ci][0]) - o0).normalized()
				_spear_throw(multiplayer.get_unique_id(), o0, f0, 1.0))
		add_child(tm)
	GameState.net_mode = true
	add_to_group(&"horde_game")
	spawner.spawn_function = _spawn_player
	players_root.child_entered_tree.connect(_on_player_added)
	horde.player_contact.connect(_on_contact)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): _set_role("CLIENT"))
	multiplayer.connection_failed.connect(func(): _overlay.text = "Connection failed")
	multiplayer.server_disconnected.connect(func(): _overlay.text = "Host left the game")
	_build_ui()
	if "--iso" in OS.get_cmdline_user_args():
		IsoRoom.apply(self)
	elif IsoRoom.enabled():
		IsoRoom.apply_camera(self)
	_orbs = OrbField.new()
	add_child(_orbs)
	_splats = SplatField.new()
	add_child(_splats)
	add_child(LootFeed.new())   # dòng "Got N <món>" bên trái
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fx="):   # thử: phát hiệu ứng cạnh người chơi mỗi 2.5 s
			var fxn := a.trim_prefix("--fx=")
			var tm := Timer.new()
			tm.wait_time = 2.5
			tm.autostart = true
			add_child(tm)
			tm.timeout.connect(func():
				var lp := local_player()
				if lp:
					FX.play(self, fxn, (lp as Node3D).global_position + Vector3(2.5, 0.05, 0)))
	_cloche = CanvasLayer.new()
	_cloche.set_script(load("res://scripts/build/cloche_ui.gd"))
	add_child(_cloche)
	_cloche.picked.connect(_on_dish_picked)
	_build_hud = CanvasLayer.new()
	_build_hud.set_script(load("res://scripts/build/build_hud.gd"))
	add_child(_build_hud)
	build.changed.connect(_on_build_changed)
	_build_hud.refresh(build)
	_prime_bag = CanvasLayer.new()
	_prime_bag.set_script(load("res://scripts/ui/prime_bag.gd"))
	add_child(_prime_bag)
	_prime_bag.dropped.connect(_on_prime_dropped)
	_prime_bag.dragging.connect(func(on: bool):
		var lp := local_player()
		if lp:
			lp.set(&"input_locked", on))
	_cook = (load("res://scenes/ui/cook_panel.tscn") as PackedScene).instantiate()
	_cook.set(&"build", build)
	add_child(_cook)
	_cook.cooked.connect(_on_cooked)
	_dmg_ui = DmgNumbers.new()
	add_child(_dmg_ui)
	var auto := ""
	run_mode = GameState.run_active or "--run" in OS.get_cmdline_user_args()
	if run_mode:
		if not GameState.run_active:
			GameState.begin_run()
		horde.endless = false
		floor_run = FloorRun.new()
		floor_run.hg = self
		floor_run.horde = horde
		add_child(floor_run)
		auto = "--solo"
		call_deferred(&"_menu_setup")   # Chảo Lửa thay khay món + nắp chuông cũ
		# Kho Lương: Cảm Hứng đầy nhanh hơn
		_insp_need *= 1.0 - 0.12 * GameState.building_level("pantry")
		GameState.hp_changed.emit(GameState.hp, GameState.max_hp)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--horde="):
			horde.target_count = clampi(a.trim_prefix("--horde=").to_int(), 1, HordeManager.MAX)
		elif a == "--drop-test":
			# thử đồ rơi: rải 6 nguyên liệu quanh người chơi sau 2 giây (nảy, viền trắng, hút vào)
			get_tree().create_timer(2.0).timeout.connect(func():
				var lp := local_player()
				if lp:
					for k in 6:
						var at := Vector2(lp.global_position.x, lp.global_position.z) + Vector2.from_angle(k * TAU / 6.0) * (3.2 + k * 0.3)
						# chẵn = tươi, lẻ = dập (so sánh hai loại cạnh nhau)
						_host_spawn_prime("ing:" + String(LarderData.ING.keys()[(k / 2) * 3]) + ("|fresh" if k % 2 == 0 else "|bruised"), Vector3(at.x, 0, at.y), 0)
					var sc := Vector2(lp.global_position.x, lp.global_position.z) + Vector2(0, 2.0)
					_host_spawn_prime("ing:spore_cap", Vector3(sc.x, 0, sc.y), 0))
		elif a == "--wolves":
			horde.kind_pool = PackedInt32Array([HordeManager.WOLF])   # thử: cả sân chỉ có Sói Lửa
		elif a == "--no-hud":
			# chụp cảnh sạch (làm mockup UI): ẩn mọi CanvasLayer
			get_tree().create_timer(1.0).timeout.connect(func():
				for cl in find_children("*", "CanvasLayer", true, false):
					cl.visible = false)
		elif a == "--perf-log":
			_perf_log = true
		elif a.begins_with("--lag="):
			_lag_ms = a.trim_prefix("--lag=").to_float()
		elif a.begins_with("--dishes="):
			# thử nghiệm: ăn sẵn các món (đĩa gỗ)
			for id in a.trim_prefix("--dishes=").split(","):
				var dd := DishDB.get_dish(id)
				if not dd.is_empty() and build.can_offer(dd):
					build.eat(dd, 0)
		elif a.begins_with("--hp-mult="):
			horde.test_hp_mult = a.trim_prefix("--hp-mult=").to_float()
		elif a.begins_with("--tip-test=dish:"):
			# thử nghiệm: ghim tooltip một món trên khay
			var tid := a.trim_prefix("--tip-test=dish:")
			get_tree().create_timer(4.0).timeout.connect(func():
				if build.tray.has(tid):
					var anchor := Control.new()
					anchor.position = Vector2(760, 260)
					_build_hud.add_child(anchor)
					RichTip.get_inst().pin = anchor.position
					RichTip.get_inst().show_tip(anchor, Tips.dish_tip(build, tid)))
		elif a == "--dish-log":
			_dish_log = true
		elif a == "--no-cloche":
			_insp_need = 999999.0
		elif a == "--cloche":
			_insp = 999.0  # thử nghiệm: mở nắp chuông ngay
		elif a == "--god":
			get_tree().create_timer(1.5).timeout.connect(func():
				var lp := local_player()
				if lp:
					lp.set(&"_invuln", 9999.0))
		elif a.begins_with("--loss="):
			_loss = a.trim_prefix("--loss=").to_float() / 100.0
		elif a == "--host" or a == "--solo" or a.begins_with("--join="):
			auto = a
	if auto == "--host":
		host()
	elif auto == "--solo":
		solo()
	elif auto.begins_with("--join="):
		join(auto.trim_prefix("--join="))


# ------------------------------------------------------------------ phòng chơi
func solo() -> void:
	_set_role("SOLO")
	_start_host()


func host() -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		_overlay.text = "Could not open port %d (error %d)" % [PORT, err]
		return
	multiplayer.multiplayer_peer = peer
	_set_role("HOST")
	_start_host()


func join(ip: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		_overlay.text = "Could not connect (error %d)" % err
		return
	multiplayer.multiplayer_peer = peer
	horde.is_host = false
	_lobby.visible = false
	role = "JOINING"


func _start_host() -> void:
	_lobby.visible = false
	horde.is_host = true
	if run_mode:
		spawner.spawn(1)
		get_tree().create_timer(0.4).timeout.connect(floor_run.begin)
		_overlay.visible = _perf_log
	else:
		horde.start()
		spawner.spawn(1)


func _set_role(r: String) -> void:
	role = r
	_lobby.visible = false


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		spawner.spawn(id)
		GameState.say("Player %d joined" % _players().size(), Color(0.6, 1, 0.6))


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server():
		var p := players_root.get_node_or_null(str(id))
		if p:
			p.queue_free()


func _spawn_player(id: int) -> Node:
	var p: Node3D = PLAYER_SCENE.instantiate()
	p.name = str(id)
	p.set(&"peer_id", id)
	var ws: Array[String] = ["pan", "shaker"]
	if run_mode:
		ws.assign(GameState.meta.loadout)
	p.set(&"weapons", ws)
	p.position = Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.0, 1.0))
	return p


func _on_player_added(node: Node) -> void:
	if node.name == str(multiplayer.get_unique_id()):
		node.connect(&"weapon_changed", func(): build.recompute(); _apply_style(node))
		node.ready.connect(func(): build.recompute(); _apply_style(node), CONNECT_ONE_SHOT)
		cam_rig.call(&"set_target", node)


func _players() -> Array[Node]:
	var out: Array[Node] = []
	for c in players_root.get_children():
		if c is Player:
			out.append(c)
	return out


## F: nhấc / ném bom (floor_run.lift_press trên chủ phòng).
func _lift_input() -> void:
	if floor_run == null or not Input.is_action_just_pressed(&"lift"):
		return
	var lp := local_player() as Node3D
	if lp == null or lp.get(&"dead"):
		return
	var tgt: Vector3 = lp.global_position + lp.call(&"aim_dir", Vector3.ZERO) * 5.0
	if Time.get_ticks_msec() * 0.001 - float(lp.get(&"_mouse_used_t")) < 4.0:
		tgt = lp.call(&"mouse_ground")
	var at := Vector2(lp.global_position.x, lp.global_position.z)
	var to := Vector2(tgt.x, tgt.z)
	if multiplayer.is_server():
		floor_run.lift_press(1, at, to)
	else:
		floor_run._req_lift.rpc_id(1, at, to)


func local_player() -> Node:
	return players_root.get_node_or_null(str(multiplayer.get_unique_id()))


# ------------------------------------------------------------------ vòng lặp
func _physics_process(delta: float) -> void:
	if role == "":
		return
	horde.players = _players()
	_auto_swing(delta)
	var t0 := Time.get_ticks_usec()
	if multiplayer.is_server():
		horde.simulate(delta)
		_tick_fuses()
		_tick_skewers()
		_tick_puddles(delta)
		_tick_vortices(delta)
		_horde_fx_events()
		_enemy_attacks()
		_tick_spores(delta)
		_shabu_cd -= delta
		_snap_acc += delta
		var peers := multiplayer.get_peers().size()
		if _snap_acc >= 1.0 / SNAP_RATE and peers > 0:
			_snap_acc = 0.0
			# chia thành từng đoạn quái để mỗi gói vừa 1 gói mạng (không bị cắt nhỏ, ít rớt hơn)
			var st := 0
			while true:
				var raw := horde.make_snapshot(st, HordeManager.SNAP_CHUNK)
				# nén zstd: vị trí quái thay đổi ít giữa các ảnh nên nén khá tốt
				var data := raw.compress(FileAccess.COMPRESSION_ZSTD)
				_bytes += data.size() * peers
				_raw_bytes += raw.size() * peers
				if randf() >= _loss:
					var n := raw.size()
					_send_later(func(): _snap.rpc(data, n))
				st += HordeManager.SNAP_CHUNK
				if st >= horde.high:
					break
	else:
		horde.client_update(delta)
	horde.render()
	_sim_ms = lerpf(_sim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.1)


func _process(delta: float) -> void:
	_drain_hit_events()
	if horde and horde.is_host:
		_chill_tick()
	if horde:
		_update_cuts()
	_tick_whirls(delta)
	if role != "" and role != "JOINING":
		_lift_input()
		_update_build(delta)
		_update_weapon_hud()
		_local_broth(delta)
	_perf_acc += delta
	if _perf_acc >= 1.0:
		_kbps = _bytes / 1024.0 / _perf_acc
		var raw_kbps := _raw_bytes / 1024.0 / _perf_acc
		_bytes = 0
		_raw_bytes = 0
		var line := "%s | FPS %d | frame %.1f ms | horde sim+draw %.2f ms | enemies %d | kills %d | players %d | net %.1f KB/s (raw %.1f) | lag %d ms" % [
			role, Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1),
			_sim_ms, horde.alive_count, horde.kills, _players().size(), _kbps, raw_kbps, int(_lag_ms * 2.0)]
		_overlay.text = line
		if _perf_log:
			if "--leak-debug" in OS.get_cmdline_user_args():
				var cnt := {}
				for c in get_children():
					var key := c.get_class() + ":" + str(c.get_script().resource_path.get_file() if c.get_script() else "")
					cnt[key] = cnt.get(key, 0) + 1
				var lp_d := local_player()
				if lp_d:
					cnt["(player children)"] = lp_d.get_child_count()
				print("LEAK ", cnt)
			print("PERF ", line, " | nodes %d objs %d res %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
					Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
		_perf_acc = 0.0


# ------------------------------------------------------------------ RPC
## Chủ phòng → mọi máy khách: ảnh chụp vị trí đàn quái (không cần chắc chắn tới, mất thì bỏ qua).
@rpc("authority", "call_remote", "unreliable_ordered")
func _snap(data: PackedByteArray, raw_size: int) -> void:
	_bytes += data.size()
	_raw_bytes += raw_size
	if role == "JOINING":
		role = "CLIENT"
	horde.apply_snapshot(data.decompress(raw_size, FileAccess.COMPRESSION_ZSTD))


## Giả lập độ trễ mạng: hoãn việc gửi lại _lag_ms mili giây.
func _send_later(f: Callable) -> void:
	if _lag_ms <= 0.0:
		f.call()
	else:
		get_tree().create_timer(_lag_ms / 1000.0, true, true, true).timeout.connect(f)


## Nhân vật gọi khi chém. Chủ phòng tính luôn, máy khách gửi lên chủ phòng.
func request_hit(origin: Vector2, facing: Vector2, radius: float, damage: float, knock: float, step: int) -> void:
	# áp chỉ số build của người chơi trên máy này rồi mới gửi
	radius *= 1.0 + build.stat("radius") / 100.0
	damage *= 1.0 + build.stat("power") / 100.0
	var crit := randf() * 100.0 < BASE_CRIT + build.stat("crit")
	if crit:
		damage *= 2.0
	var mods := _mods(step)
	mods.crit = crit
	damage *= _umami_mult(multiplayer.get_unique_id(), mods)
	if crit:
		# chí mạng: sao lấp lánh vàng + tia sao lớn trước mặt, khựng hình lâu hơn
		var cp := Vector3(origin.x + facing.x * radius * 0.6, 0.7, origin.y + facing.y * radius * 0.6)
		FX.sparkle(self, cp, Color(1, 0.88, 0.45), 10, 0.5)
		FX.impact_star(self, cp, Color(1, 0.85, 0.4), 2.2, 0.18)
		FX.flip(self, "crit", cp, 2.4)
		Sfx.play(&"crit", -2.0, 1.0, 0.06, 0.6)
		GameState.hitstop_frames(GameState.HITSTOP_FINISH)
	# tính chất vũ khí đang cầm: Chảo chậm nặng hất xa, Dao Sushi nhanh nhẹ, Xiên tầm dài...
	var wf := {"reach": 1.0, "dmg": 1.0, "knock": 1.0, "finisher": true}
	var lpw := local_player()
	if lpw:
		wf = lpw.call(&"step_feel", String(lpw.call(&"weapon")), step)
	radius *= float(wf.reach)
	damage *= float(wf.dmg)
	knock *= float(wf.knock)
	# Nhát thường của combo vũ khí: đòn của riêng vũ khí, không nhảy bước Chuỗi Nấu.
	# Chỉ nhát KẾT combo mới ra chiêu nấu tiếp theo -> 1 chiêu mỗi combo, không spam được.
	var lp0 := lpw
	var cleaver := lp0 != null and String(lp0.call(&"weapon")) == "cleaver"
	if cleaver:
		# Dao Phay: mọi nhát đều là nhát băm để lại dấu thái; bước Chuỗi Nấu đến từ lúc THÁI HẠT LỰU
		mods.dice = true
		mods.peer = multiplayer.get_unique_id()
	var moment := cleaver or _weapon_moment(lp0, origin, facing, radius, wf)
	if moment and not cleaver and "--mech-log" in OS.get_cmdline_user_args():
		print("MOMENT ", lp0.call(&"weapon") if lp0 else "?")
	if lp0:
		var cur: String = lp0.call(&"weapon")
		lp0.call(&"play_weapon_swing", cur, step, false, false)
		Sfx.play(&"swing", -6.0)
		if multiplayer.is_server():
			_apply_hit(origin, facing, radius, damage, knock, mods)
		else:
			horde.predict_hit(origin, facing, radius)
			_send_later(func(): _req_hit.rpc_id(1, origin, facing, radius, damage, knock, mods))
		return
	_chain_strike(origin, facing, radius, damage, step, mods, wf)


## Trường phái umami_stack: nhát chém liên tục (cách nhau < 1s) cộng dồn +3%/nhát, tối đa +30% (T3: +45%).
func _umami_mult(peer: int, mods: Dictionary) -> float:
	if mods.get("sig", "") != "umami_stack":
		return 1.0
	var now := Time.get_ticks_msec()
	var st: Array = _umami.get(peer, [0, 0])
	st = [mini(st[0] + 1, 15 if mods.get("m3", false) else 10) if now - int(st[1]) < 1000 else 1, now]
	_umami[peer] = st
	return 1.0 + 0.03 * st[0]


## Một bước Chuỗi Nấu ra chiêu tại origin (nhát kết combo, hoặc lúc Dao Phay thái hạt lựu).
func _chain_strike(origin: Vector2, facing: Vector2, radius: float, damage: float, step: int,
		mods: Dictionary, wf: Dictionary) -> void:
	var lp := local_player()
	# chiêu riêng của dụng cụ đang cầm (Chuỗi Nấu đã bỏ)
	var info := _tool_info(String(lp.call(&"weapon")) if lp else "cleaver")
	# hiệu ứng ngay trên máy mình: hạt lửa theo kỹ thuật + tia lửa tại quái bị trúng
	# chỉ đòn lửa mới có vệt / hạt lửa: kỹ thuật lửa, vị Cay, hoặc dụng cụ lửa
	var fire := 0.0
	if info.tech in ["sear", "flambe"] or info.flavor == "spicy" or String(info.get("performer", "")) in ["pan", "blowtorch", "spear"]:
		fire = 1.0
	if lp and lp.get(&"slash_fx"):
		lp.slash_fx.set_fire(fire)
	# chỉ quái bị lưỡi dao trúng mới tóe tia lửa + hạt lửa (chém hụt thì không)
	var tech_dmg: float = 12.0 * ChainCook.TECH[info.tech].dmg * info.mult
	tech_dmg *= damage / 10.0 * (1.0 if step < 3 else 0.8)  # giữ ảnh hưởng chỉ số + chí mạng
	tech_dmg *= _dish_mods(mods)
	mods.rad = float(mods.get("rad", 1.0)) * float(wf.reach)
	# --- dụng cụ nào đánh bước này? (Kỹ Thuật Gốc của dụng cụ phụ thì tự đổi tay)
	var performer := performer_for(info.tech)
	info.performer = performer
	info.native = info.tech in NATIVES.get(performer, [])
	if lp == null:
		return
	_step_feel(info, lp)
	if performer == "sushi" and lp.get(&"sushi_perfect") and lp.call(&"weapon") == "sushi":
		# đúng nhịp: chí mạng chắc chắn (x2.2) và lộ thớ thịt
		tech_dmg *= 2.2
		info.perfect = true
		lp.set(&"sushi_perfect", false)
	if performer == "shaker":
		# Bình Lắc: bước nấu bay thành chai, nổ ra tại chỗ chai vỡ
		info.level = 2
		var f3 := Vector3(facing.x, 0, facing.y)
		lp.call(&"quick_throw", 2, func(pos: Vector3):
			_send_tech(Vector2(pos.x, pos.z), Vector2(f3.x, f3.z), tech_dmg, info, mods, 1.6))
		return
	if performer == "pan":
		var heat: float = lp.get(&"pan_heat")
		info.slam = heat >= 100.0
		if info.slam:
			lp.set(&"pan_heat", 0.0)
		else:
			var n := horde.enemies_in_arc(origin, facing, 2.1, 20).size()
			lp.set(&"pan_heat", minf(heat + 8.0 + n * 6.0, 100.0))
	lp.call(&"play_weapon_swing", performer, step, info.get("slam", false), info.native)
	Sfx.play(&"swing", -2.0, 0.9 if step == 3 else 1.0)
	_send_tech(origin, facing, tech_dmg, info, mods, radius)


## Màu theo nhóm kỹ thuật: Sơ chế xanh thép · Nấu cam lửa · Nêm vàng · Bày đĩa hồng trắng
const CAT_COLOR := {"prep": Color(0.7, 0.95, 1.0), "cook": Color(1.0, 0.6, 0.25),
	"season": Color(1.0, 0.9, 0.4), "plate": Color(1.0, 0.75, 0.9)}


## Máy người chơi: cảm giác "ra chiêu" cho mỗi bước Chuỗi Nấu, khác hẳn nhát băm thường:
## tên chiêu bật lên trên đầu, tiếng riêng, khựng hình + rung theo độ nặng, vài chiêu có lướt người.
func _step_feel(info: Dictionary, lp: Node) -> void:
	if lp == null:
		return
	var t: Dictionary = ChainCook.TECH[info.tech]
	var col: Color = CAT_COLOR.get(t.cat, Color.WHITE)
	var p: Vector3 = lp.global_position + Vector3.UP * 1.1
	var label := String(t.name).to_upper() if int(info.index) < 0 else "%d  %s" % [int(info.index) + 1, String(t.name).to_upper()]
	if info.get("native", false):
		label += "!"
	FX.damage_number(self, p, label, col if info.mult >= 1.0 else Color(0.75, 0.7, 0.7), info.tech == "plate")
	var f: Vector3 = lp.get(&"facing")
	match info.tech:
		"chop":
			# 3 nhát băm nhanh: 3 tiếng chặt nối nhau
			for k in 3:
				get_tree().create_timer(0.07 * k).timeout.connect(func(): Sfx.play(&"tech_chop", -2.0, 1.0 + 0.08 * k, 0.03, 0.35))
			GameState.hitstop_frames(GameState.HITSTOP_HIT)
			GameState.shake_level(GameState.Shake.LIGHT)
		"slice":
			Sfx.play(&"tech_slice", 0.0, 0.9)
			GameState.hitstop_frames(GameState.HITSTOP_HIT)
			GameState.shake_level(GameState.Shake.LIGHT)
		"skewer":
			Sfx.play(&"tech_skewer", 0.0, 1.0, 0.06, 0.6)
			lp.set(&"velocity", f * 9.0)  # lao người theo que xiên
			GameState.hitstop_frames(GameState.HITSTOP_HIT)
			GameState.shake_level(GameState.Shake.LIGHT)
		"sear", "toss", "simmer":
			Sfx.play(&"tech_pan", -2.0, 1.0, 0.06, 0.8)
			if info.tech != "toss":
				Sfx.play(&"tech_sizzle", -4.0 if info.tech == "sear" else -8.0, 1.0, 0.05, 0.9)
			GameState.hitstop_frames(GameState.HITSTOP_HIT)
			GameState.shake_level(GameState.Shake.MEDIUM)
		"flambe":
			Sfx.play(&"tech_fire", 0.0, 1.0, 0.05, 1.2)
			FX.flip(self, "flambe", p - Vector3.UP * 0.4 + f * 1.4, 2.8)
			Sfx.play(&"pop", -6.0)
			GameState.hitstop_frames(GameState.HITSTOP_FINISH)
			GameState.shake_level(GameState.Shake.MEDIUM)
		"season":
			Sfx.play(&"tech_season", 0.0, 1.0, 0.06, 0.6)
		"plate":
			Sfx.play(&"tech_plate", 2.0, 1.0, 0.06, 0.8)
			GameState.hitstop_frames(GameState.HITSTOP_FINISH)
			GameState.shake_level(GameState.Shake.HEAVY)


func _send_tech(origin: Vector2, facing: Vector2, dmg: float, info: Dictionary, mods: Dictionary, radius: float) -> void:
	if multiplayer.is_server():
		_tech_hit(1, origin, facing, dmg, info, mods)
	else:
		horde.predict_hit(origin, facing, radius)  # nháy trắng ngay trên máy mình
		_send_later(func(): _req_tech.rpc_id(1, origin, facing, dmg, info, mods))


## Kỹ Thuật Gốc của từng dụng cụ (mục 3C.1 trong tài liệu thiết kế)
const NATIVES := {
	"cleaver": ["chop", "slice"],
	"pan": ["sear", "toss"],
	"shaker": ["season", "flambe"],
	"spear": ["skewer", "flambe"],
	"ladle": ["simmer", "season"],
	"sushi": ["slice", "plate"],
	"rolling_pin": ["chop", "toss"],
	"whisk": ["toss", "season"],
	"blowtorch": ["sear", "flambe"],
	"pepper_mill": ["season", "slice"],
}


## Dụng cụ sẽ đánh kỹ thuật này: dụng cụ phụ nếu đó là Kỹ Thuật Gốc của nó (còn dụng cụ đang cầm
## thì không), ngược lại là dụng cụ đang cầm.
func performer_for(tech: String) -> String:
	var lp := local_player()
	if lp == null or lp.get(&"weapons") == null:
		return "cleaver"
	var cur: String = lp.weapons[lp.weapon_idx]
	var other: String = lp.weapons[1 - lp.weapon_idx]
	if tech in NATIVES.get(other, []) and not tech in NATIVES.get(cur, []):
		return other
	return cur


## Đòn riêng của dụng cụ (kỹ thuật gốc đầu tiên), không còn bước Chuỗi Nấu
func _tool_info(perf: String) -> Dictionary:
	var nat: Array = NATIVES.get(perf, ["slice"])
	return {"tech": nat[0] if not nat.is_empty() else "slice", "flavor": "", "mult": 1.0, "note": "",
		"index": -1, "first": false, "complete": false, "performer": perf}


## Bình Lắc là dụng cụ đang cầm: mỗi chai ném ra (lắc rồi thả) là một bước nấu, nổ tại chỗ chai vỡ.
func request_throw(pos: Vector3, facing: Vector3, level: int) -> void:
	var info := _tool_info("shaker")
	info.native = info.tech in NATIVES["shaker"]
	info.level = level
	_step_feel(info, local_player())
	var dmg: float = 12.0 * ChainCook.TECH[info.tech].dmg * info.mult * (0.8 + 0.25 * level)
	dmg *= 1.0 + build.stat("power") / 100.0
	var mods := _mods(1)
	mods.crit = randf() * 100.0 < BASE_CRIT + build.stat("crit")
	if mods.crit:
		dmg *= 2.0
	dmg *= _dish_mods(mods)
	_send_tech(Vector2(pos.x, pos.z), Vector2(facing.x, facing.z), dmg, info, mods, 1.4 + 0.4 * level)


## 4 dụng cụ giữ-chuột: thả chuột (hoặc đủ 8 hạt tiêu) = một bước Chuỗi Nấu do chính dụng cụ đó đánh.
func request_custom(perf: String, pos: Vector3, facing: Vector3, power: float, radius: float) -> void:
	var info := _tool_info(perf)
	info.native = info.tech in NATIVES[perf]
	_step_feel(info, local_player())
	var dmg: float = 12.0 * ChainCook.TECH[info.tech].dmg * info.mult * power
	dmg *= 1.0 + build.stat("power") / 100.0
	var mods := _mods(1)
	mods.crit = randf() * 100.0 < BASE_CRIT + build.stat("crit")
	if mods.crit:
		dmg *= 2.0
	dmg *= _dish_mods(mods)
	_send_tech(Vector2(pos.x, pos.z), Vector2(facing.x, facing.z), dmg, info, mods, radius)


## Máy người chơi: hệ số cục bộ của món cho chiêu dụng cụ này. Trả về hệ số sát thương.
func _dish_mods(mods: Dictionary) -> float:
	var m := 1.0
	var dm: Dictionary = mods.dm
	# --- hệ số cục bộ của món (máy người chơi biết máu / chí mạng / di chuyển)
	_step_n += 1
	mods.third = _step_n % 3 == 0
	mods.rad = 1.0 + build.stat("radius") / 100.0
	if dm.has("rock_candy") and GameState.hp >= GameState.max_hp and Time.get_ticks_msec() - _hurt_ms > 6000:
		m *= 1.0 + float(dm.rock_candy[0]) / 100.0
	if dm.has("chili_jelly") and GameState.hp <= 3:
		m *= 1.0 + float(dm.chili_jelly[0]) / 100.0
	if dm.has("savory_broth"):
		_savory = mini(_savory + 1, 5) if mods.get("crit", false) else maxi(_savory - 1, 0)
		m *= 1.0 + float(dm.savory_broth[0]) * _savory / 100.0
	if _espresso_n > 0:
		_espresso_n -= 1
		m *= 1.6
	if build.mech.has("static_popcorn") and _static >= 1.0:
		mods.static_n = int(_static)
		_static = 0.0
	# Át vị Umami: đòn không chí mạng yếu đi
	var pen := build.stat("noncrit_pen")
	if pen > 0.0 and not mods.get("crit", false):
		m *= 1.0 - pen / 100.0
	return m


@rpc("any_peer", "call_remote", "reliable")
func _req_tech(origin: Vector2, facing: Vector2, dmg: float, info: Dictionary, mods: Dictionary) -> void:
	if multiplayer.is_server():
		_tech_hit(multiplayer.get_remote_sender_id(), origin, facing, dmg, info, mods)


## Chủ phòng: đánh một bước nấu. Hình dạng đòn tuỳ kỹ thuật, vị nguyên liệu thêm hiệu ứng.
## Vị -> chỉ số màu trong horde_sprite.gdshader (thứ tự bánh vị; 0 = không vị)
const FLV_IDX := {"boom": 1, "spicy": 2, "sweet": 3, "sour": 4, "umami": 5, "shock": 6}
## Vị mặc định của dụng cụ khi đòn không mang vị món
const TOOL_FLV := {"pan": 2, "blowtorch": 2, "pepper_mill": 2, "spear": 6, "shaker": 6,
		"ladle": 1, "rolling_pin": 1, "whisk": 3}


func _hit_flavor(flavor: String, tool: String) -> int:
	return int(FLV_IDX.get(flavor, TOOL_FLV.get(tool, 0)))


func _tech_hit(peer: int, origin: Vector2, facing: Vector2, dmg: float, info: Dictionary, mods: Dictionary) -> void:
	horde.dmg_owner = peer
	horde.hit_crit = mods.get("crit", false)
	horde.hit_prep = PrepData.of_tool(String(info.get("performer", "")))
	horde.hit_flavor = _hit_flavor(String(info.get("flavor", "")), String(info.get("performer", "")))
	# Thế boss: bước Plate (cuối chuỗi) / Đập Chảo / chí mạng dồn nhiều hơn
	horde.boss_poise_k = (2.5 if info.tech == "plate" else 1.8 if info.get("slam", false) else 1.2) * (1.6 if mods.get("crit", false) else 1.0)
	if info.get("native", false):
		dmg *= 1.25
	dmg *= _umami_mult(peer, mods)
	var burn: float = mods.get("burn", 0.0)
	var slow: float = mods.get("slow", 0.0)
	match info.flavor:
		"spicy": burn += 10.0
		"sour": slow = maxf(slow, 0.4)
		"umami": dmg *= 1.3
	var dm0: Dictionary = mods.get("dm", {})
	if dm0.has("weeping_onion"):
		slow = maxf(slow, 0.3)
	if dm0.has("brine_pickles"):
		slow = maxf(slow, 0.15)
	var rm: float = mods.get("rad", 1.0)
	horde.fresh_hits.clear()
	horde.hot_hits.clear()
	# --- Ghép Vị (fusion trên Bánh Xe Vị)
	var fus: Dictionary = mods.get("fus", {})
	if OS.is_debug_build() and "--sig-log" in OS.get_cmdline_user_args():
		print("FUS %s dom=%s" % [fus, mods.get("dom", "")])
	if fus.has("caramel_chili") and burn > 0.0:
		slow = maxf(slow, RunBuild.fusion_value("caramel_chili", fus.caramel_chili) / 100.0)
	if fus.has("ceviche") and mods.get("crit", false) and slow > 0.0:
		dmg *= RunBuild.fusion_value("ceviche", fus.ceviche) / 200.0
	# Array thường là kiểu tham chiếu nên lambda gom kết quả được (Packed*Array sẽ bị sao chép)
	var hits_acc: Array = []
	var kills_acc: Array = []
	var col := func():
		hits_acc.append_array(Array(horde.last_hits))
		kills_acc.append_array(Array(horde.last_kills))
	match info.tech:
		"chop":
			horde.apply_hit(origin + facing * 0.4, facing, 1.5 * rm, dmg, 2.0, burn, slow); col.call()
		"slice":
			horde.apply_hit(origin, facing, 2.4 * rm, dmg, 4.0, burn, slow); col.call()
		"skewer":
			horde.apply_line(origin, facing, 5.5 * rm, 0.45, dmg, burn); col.call()
		"sear":
			horde.apply_hit(origin + facing * 1.3, Vector2.ZERO, 1.9 * rm, dmg, 3.0, burn + 10.0, slow); col.call()
		"simmer":
			horde.apply_hit(origin, Vector2.ZERO, 2.6 * rm, dmg, 1.0, burn, maxf(slow, 0.5)); col.call()
		"flambe":
			for k in 5:
				var dir := facing.rotated(deg_to_rad(-24.0 + k * 12.0))
				horde.apply_line(origin, dir, 4.2 * rm, 0.4, dmg * 0.5, burn + 12.0); col.call()
		"toss":
			horde.apply_hit(origin, Vector2.ZERO, 2.8 * rm, dmg, -7.0, burn, slow); col.call()
		"season":
			horde.apply_hit(origin, Vector2.ZERO, 2.4 * rm, dmg, 0.0, burn, slow); col.call()
		"plate":
			horde.apply_hit(origin, Vector2.ZERO, 2.4 * rm, dmg, 6.0, burn, slow); col.call()
	_fx.rpc(StringName(info.tech), origin, facing)
	var hit_ids := PackedInt32Array(hits_acc)
	var kills := PackedVector2Array(kills_acc)
	var perf: String = info.get("performer", "cleaver")
	# Món Chớp Nhoáng: dụng cụ này kích nổ trạng thái do dụng cụ khác để lại (trước khi để lại trạng thái của mình)
	var flash_n := _react(perf, hit_ids, origin, facing, peer)
	_share_skewer(hit_ids, dmg)
	if hit_ids.size() > 0:
		# chỗ trúng: chớp sao + tia lửa kéo dài theo hướng chém (một lần mỗi nhát)
		var hp0: Vector2 = horde.pos[hit_ids[0]]
		_fx.rpc(&"t_hit", hp0, facing)
		if perf == "cleaver":
			_fx.rpc(&"t_cleaver", hp0, facing)
	match perf:
		"pan":
			# Chảo Gang: mọi con trúng bị Dần Mềm; đầy nhiệt thì kèm Đập Chảo
			for i in hit_ids:
				horde.tender_t[i] = 1.0
			if info.get("slam", false):
				horde.apply_hit(origin + facing * 0.8, Vector2.ZERO, 3.3, dmg * 1.6, 9.0, 10.0, 0.0)
				var slam_ids := horde.last_hits.duplicate()
				kills.append_array(horde.last_kills)
				flash_n += _react("pan", slam_ids, origin, facing, peer)
				for i in slam_ids:
					horde.tender_t[i] = 1.0
				hit_ids.append_array(slam_ids)
				_ignite_near(origin + facing * 0.8, 3.3)
		"shaker":
			# Bình Lắc: mọi con trúng bị Ướp Rượu, để lại vũng rượu
			for i in hit_ids:
				horde.marin_t[i] = 7.0
			var lv: int = info.get("level", 2)
			_add_puddle(origin, 1.2 + 0.4 * lv)
			_fx.rpc(&"splash", origin, Vector2(1.2 + 0.4 * lv, 0))
		"spear":
			# Xiên Nướng: quái trúng bị xâu vào que (tối đa 8 con)
			_skewer_add(peer, hit_ids, 8)
		"ladle":
			# Muôi Lẩu: Ngấm Nước Dùng + tạt một vũng nước dùng trước mặt
			for i in hit_ids:
				horde.soak_t[i] = 6.0
			_add_puddle(origin + facing * 1.3, 1.6, 1)
		"rolling_pin":
			# Cán Bột: quái trúng bị Cán Dẹt
			for i in hit_ids:
				horde.flat_t[i] = 5.0
		"whisk":
			# Phới Lồng: quái trúng bị Đánh Bông, bay lơ lửng
			for i in hit_ids:
				horde.whip_t[i] = 2.0
		"blowtorch":
			# Đèn Khò: quái trúng bị Cháy Cạnh (vỏ đường giòn)
			for i in hit_ids:
				horde.car_t[i] = 6.0
		"pepper_mill":
			# Cối Xay Tiêu: +1 tầng Rắc Tiêu
			for i in hit_ids:
				horde.add_pepper(i)
		"sushi":
			# Dao Sushi: Đánh Dấu Thớ; đúng nhịp thì lộ thớ cả vùng
			for i in hit_ids:
				horde.mark_t[i] = 6.0
			if info.get("perfect", false):
				_fx.rpc(&"fresh", origin + facing, Vector2.ZERO)
		_:
			# Dao Phay: mỗi nhát +1 tầng Thái Lát
			for i in hit_ids:
				horde.add_slice(i)
	if info.tech in ["sear", "flambe"] or info.flavor == "spicy":
		_ignite_near(origin + facing * 1.5, 2.5)
	# chặt cây nguyên liệu (khu ngoài trời)
	if floor_run:
		floor_run.hit_trees(origin + facing * 0.8, 1.6)
	# vị Điện: sét lan (Dashi Spark: tia sét chí mạng nhảy tiếp)
	var chain_n: int = mods.get("shock_chain", 0) + (2 if info.flavor == "shock" else 0)
	if chain_n > 0 and hit_ids.size() > 0:
		var zap_dmg: float = 8.0 * (1.0 + mods.get("shock_power", 0.0) / 100.0)
		for j in horde.nearest_alive(origin, chain_n, 5.0, hit_ids):
			var tp: Vector2 = horde.pos[j]
			var zc: bool = fus.has("dashi_spark") and randf() * 100.0 < float(mods.get("critc", 0.0))
			horde.apply_hit(tp, Vector2.ZERO, 0.4, zap_dmg * (2.0 if zc else 1.0), 0.0)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"zap", origin, tp)
			if zc:
				for j2 in horde.nearest_alive(tp, RunBuild.fusion_value("dashi_spark", fus.dashi_spark), 4.0, hit_ids):
					var tp2: Vector2 = horde.pos[j2]
					horde.apply_hit(tp2, Vector2.ZERO, 0.4, zap_dmg, 0.0)
					kills.append_array(horde.last_kills)
					_fx.rpc(&"zap", tp, tp2)
	kills = _dish_fx(peer, mods, origin, facing, dmg, hit_ids, kills)
	# vị Nổ: xác quái phát nổ
	kills = _signature(mods, origin, facing, kills)
	kills = _fusion_kills(peer, mods, fus, origin, hit_ids, kills, slow)
	var boom: float = mods.get("boom_chance", 0.0) + (35.0 if info.flavor == "boom" else 0.0)
	var bopts := {"burn": float(RunBuild.fusion_value("firecracker", fus.firecracker)) if fus.has("firecracker") else 0.0,
		"zaps": RunBuild.fusion_value("popcorn_storm", fus.popcorn_storm) if fus.has("popcorn_storm") else 0,
		"sp": float(mods.get("shock_power", 0.0))}
	if fus.has("pickle_bomb") and slow > 0.0:
		# Tương Phản Nổ/Chua: quái chết vì đòn làm chậm luôn nổ (1 lớp)
		_booms(kills, 100.0, float(mods.get("boom_power", 0.0)) + RunBuild.fusion_value("pickle_bomb", fus.pickle_bomb), 2, bopts)
	else:
		_booms(kills, boom, mods.get("boom_power", 0.0), 0, bopts)


@rpc("authority", "call_local", "reliable")
func _say_all(text: String, color: Color) -> void:
	# tên chiêu nổ ra liên tục ("FLAMBÉ BURST x5!") không hiện chữ giữa màn nữa: hiệu ứng đã đủ nói
	if not text.contains(" x") or not text.ends_with("!"):
		GameState.say(text, color)
	var now := Time.get_ticks_msec()
	if now - _juice_ms > 250:
		_juice_ms = now
		GameState.hitstop(0.05, 0.08)
		GameState.shake(0.3)
	if _perf_log:
		print("SAY ", text)


@rpc("authority", "call_local", "reliable")
func _heal_all(n: int) -> void:
	GameState.heal(n)
	_emote("happy", 1.0)


## Đổi mắt chef local (nhặt đồ, hồi máu, lên cấp menu).
func _emote(face: String, hold: float) -> void:
	var p := local_player()
	if p and p.has_method(&"emote"):
		p.call(&"emote", face, hold)


func _cur_weapon() -> String:
	var lp := local_player()
	return String(lp.call(&"weapon")) if lp else ""


func _cur_infuse() -> String:
	var f := GameState.infuse_of(_cur_weapon())
	return f if GameState.INFUSE.has(f) else ""


func _mods(step: int) -> Dictionary:
	return {
		"burn": build.stat("burn_dps"), "slow": build.stat("slow_on_hit") / 100.0,
		"boom_chance": build.stat("boom_chance"), "boom_power": build.stat("boom_power"),
		"shock_chain": int(build.stat("shock_chain")), "shock_power": build.stat("shock_power"),
		"sig": String(build.style.get("sig", "")),
		"m3": bool(build.style.get("mastered", false)),
		"inf": _cur_infuse(), "inf_kind": GameState.infuse_kind(_cur_weapon()), "peer": multiplayer.get_unique_id(),
		"weapon": _cur_weapon(),
		"fus": build.fusions(), "dom": build.dominant(), "critc": BASE_CRIT + build.stat("crit"),
		"dm": build.mech.duplicate(true),
	}


@rpc("any_peer", "call_remote", "reliable")
func _req_hit(origin: Vector2, facing: Vector2, radius: float, damage: float, knock: float, mods: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_hit(origin, facing, radius, damage, knock, mods)


## Chủ phòng: tính nhát chém + mọi hiệu ứng món ăn kèm theo.
func _apply_hit(origin: Vector2, facing: Vector2, radius: float, damage: float, knock: float, mods: Dictionary) -> void:
	horde.hit_crit = mods.get("crit", false)
	horde.hit_prep = PrepData.of_tool(String(mods.get("weapon", "")))
	horde.boss_poise_k = (1.6 if mods.get("crit", false) else 1.0) * (1.4 if mods.get("third", false) else 1.0)
	horde.hit_flavor = _hit_flavor(String(mods.get("inf", "")), String(mods.get("weapon", "")))
	var _hp0 := {}
	if "--dmg-log" in OS.get_cmdline_user_args():
		for j in horde.nearest_alive(origin, 4, radius + 1.0, PackedInt32Array()):
			_hp0[j] = horde.hp[j]
	horde.apply_hit(origin, facing, radius, damage, knock, mods.get("burn", 0.0), mods.get("slow", 0.0))
	var hit_ids := horde.last_hits.duplicate()
	if mods.get("golden", false):
		# Hoàng Kim: nhát thứ 3 nổ vàng to trước mặt (đổi đòn đánh)
		horde.apply_hit(origin + facing * 1.6, Vector2.ZERO, 3.4, damage * 2.5, 7.0, mods.get("burn", 0.0) + 8.0, mods.get("slow", 0.0))
		for j in horde.last_hits:
			if not j in hit_ids:
				hit_ids.append(j)
	if "--dmg-log" in OS.get_cmdline_user_args():
		for j in _hp0:
			print("DMG hit=%.1f crit=%s hp %.0f -> %.0f elite=%s" % [damage, mods.get("crit", false), _hp0[j], horde.hp[j] if horde.state[j] == 1 else 0.0, floor_run != null and floor_run._elites.has(j)])
	var kills := horde.last_kills.duplicate()
	if mods.get("dice", false):
		kills.append_array(_cleaver_marks(hit_ids, damage, int(mods.get("peer", 1))))
	# sét lan
	var chain: int = mods.get("shock_chain", 0)
	if chain > 0 and hit_ids.size() > 0:
		var zap_dmg: float = 8.0 * (1.0 + mods.get("shock_power", 0.0) / 100.0)
		for j in horde.nearest_alive(origin, chain, 5.0, hit_ids):
			var tp: Vector2 = horde.pos[j]
			horde.apply_hit(tp, Vector2.ZERO, 0.4, zap_dmg, 0.0)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"zap", origin, tp)
	# dao bay ở nhát thứ 3
	var blades: int = mods.get("blades", 0)
	for b in blades:
		var ang := facing.angle() + (b - (blades - 1) / 2.0) * (TAU / maxf(blades, 1) * 0.6)
		var dir := Vector2.from_angle(ang)
		horde.apply_line(origin, dir, 5.5, 0.35, damage * 0.6)
		kills.append_array(horde.last_kills)
		_fx.rpc(&"blade", origin, origin + dir * 5.5)
	kills = _dish_fx(1, mods, origin, facing, damage, hit_ids, kills)
	kills = _signature(mods, origin, facing, kills)
	if hit_ids.size() > 0:
		kills = _infuse(mods, origin, facing, radius, damage, hit_ids, kills)
		# đòn đang cháy chạm vũng dầu/rượu thì bắt lửa
		if float(mods.get("burn", 0.0)) > 0.0:
			_ignite_near(origin + facing * radius * 0.5, radius * 0.6)
	# xác quái phát nổ (nổ dây chuyền tối đa 3 lớp)
	_booms(kills, mods.get("boom_chance", 0.0), mods.get("boom_power", 0.0), 0)


## Tẩm (GameState.INFUSE): mỗi N nhát trúng ra hiệu ứng vị theo kiểu dụng cụ. Chủ phòng gọi.
func _infuse(mods: Dictionary, origin: Vector2, facing: Vector2, radius: float, damage: float,
		hit_ids: PackedInt32Array, kills: PackedVector2Array) -> PackedVector2Array:
	var fl: String = mods.get("inf", "")
	if fl == "":
		return kills
	var kind: String = mods.get("inf_kind", "blade")
	var peer: int = mods.get("peer", 1)
	var n: int = int(_inf_n.get(peer, 0)) + 1
	_inf_n[peer] = n
	if n % int(GameState.INFUSE[fl][kind].every) != 0:
		return kills
	if "--inf-log" in OS.get_cmdline_user_args():
		print("INFUSE ", fl, " ", kind)
	_fx.rpc(StringName("flv_" + fl), horde.pos[hit_ids[0]], Vector2.ZERO)
	var tgt: Vector2 = horde.pos[hit_ids[0]]
	var tip := origin + facing * radius
	match fl:
		"boom":
			match kind:
				"heavy":
					for k in mini(hit_ids.size(), 3):
						var bp: Vector2 = horde.pos[hit_ids[k]]
						horde.apply_hit(bp, Vector2.ZERO, 1.8, damage * 0.8, 5.0)
						kills.append_array(horde.last_kills)
						_fx.rpc(&"blast", bp, Vector2.ZERO)
						_ignite_near(bp, 1.8)
				"pierce":
					_fx.rpc(&"ember", tip, Vector2.ZERO)
					get_tree().create_timer(1.0).timeout.connect(func():
						horde.apply_hit(tip, Vector2.ZERO, 2.4, damage * 1.5, 7.0)
						_fx.rpc(&"blast", tip, Vector2.ZERO)
						_ignite_near(tip, 2.4))
				_:
					horde.apply_hit(tgt, Vector2.ZERO, 2.0, damage * 1.2, 6.0)
					kills.append_array(horde.last_kills)
					_fx.rpc(&"blast", tgt, Vector2.ZERO)
					_ignite_near(tgt, 2.0)
		"spicy", "sour":
			var pk := 2 if fl == "spicy" else 1
			match kind:
				"heavy":
					if pk == 2:
						for k in 3:
							_add_puddle(origin + Vector2.from_angle(facing.angle() + (k - 1) * 0.9) * radius * 0.8, 1.3, 2)
					else:
						_add_puddle(origin + facing * radius * 0.5, 2.2, 1)
				"pierce":
					_add_puddle(tip, 1.6, pk)
				_:
					_add_puddle(tgt, 1.3, pk)
		"shock":
			var cnt := 4 if kind == "heavy" else (3 if kind == "pierce" else 2)
			var from := tip if kind == "pierce" else origin
			for j in horde.nearest_alive(from, cnt, 6.0, PackedInt32Array()):
				var tp: Vector2 = horde.pos[j]
				horde.apply_hit(tp, Vector2.ZERO, 0.6, damage * 0.7, 1.0)
				kills.append_array(horde.last_kills)
				_fx.rpc(&"zap", from, tp)
	return kills


## Sét đánh trúng vũng nước (nước dùng / nước chanh): giật cả vũng và lan sang các vũng nước chạm nhau.
func _electrify(p: Vector2) -> void:
	var now := Time.get_ticks_msec()
	var queue: Array = []
	for pd in _puddles:
		if pd.kind == 1 and (pd.pos as Vector2).distance_to(p) <= float(pd.r) + 0.6:
			queue.append(pd)
	while not queue.is_empty():
		var pd: Dictionary = queue.pop_back()
		if now - int(pd.get("zap_ms", -1000)) < 600:
			continue
		pd.zap_ms = now
		if "--inf-log" in OS.get_cmdline_user_args():
			print("ELECTRIFY puddle ", pd.id)
		horde.apply_hit(pd.pos, Vector2.ZERO, pd.r, 16.0, 0.0, 0.0, 0.3)
		_fx.rpc(&"storm", pd.pos, Vector2.ZERO)
		for q in _puddles:
			if q.kind == 1 and q != pd and (q.pos as Vector2).distance_to(pd.pos) <= float(q.r) + float(pd.r):
				queue.append(q)


## Cơ chế riêng của trường phái dụng cụ đang cầm (GameState.STYLES[..].sig). Chủ phòng gọi.
func _signature(mods: Dictionary, origin: Vector2, facing: Vector2, kills: PackedVector2Array) -> PackedVector2Array:
	var n0 := kills.size()
	var m3: bool = mods.get("m3", false)
	if OS.is_debug_build() and "--sig-log" in OS.get_cmdline_user_args() and mods.get("sig", "") != "":
		print("SIG %s m3=%s crit=%s kills=%d" % [mods.sig, m3, mods.get("crit", false), n0])
	match String(mods.get("sig", "")):
		"crit_blast":
			if mods.get("crit", false):
				var bp := origin + facing * 1.3
				horde.apply_hit(bp, Vector2.ZERO, 2.8 if m3 else 2.0,
						(45.0 if m3 else 25.0) * (1.0 + mods.get("boom_power", 0.0) / 100.0), 6.0)
				kills.append_array(horde.last_kills)
				_fx.rpc(&"boom", bp, Vector2.ZERO)
		"kill_zap":
			for k in mini(n0, 6 if m3 else 4):
				for j in horde.nearest_alive(kills[k], 2 if m3 else 1, 4.0, PackedInt32Array()):
					var tp: Vector2 = horde.pos[j]
					horde.apply_hit(tp, Vector2.ZERO, 0.4, 12.0 * (1.0 + mods.get("shock_power", 0.0) / 100.0), 0.0)
					kills.append_array(horde.last_kills)
					_fx.rpc(&"zap", kills[k], tp)
		"kill_burn":
			for k in mini(n0, 4 if m3 else 2):
				horde.apply_hit(kills[k], Vector2.ZERO, 2.2 if m3 else 1.6, 3.0, 0.5,
						(8.0 + mods.get("burn", 0.0) * 0.5) * (1.5 if m3 else 1.0))
				_fx.rpc(&"ember", kills[k], Vector2.ZERO)
				_ignite_near(kills[k], 1.6)
		"kill_brine":
			for k in mini(n0, 4 if m3 else 2):
				horde.apply_hit(kills[k], Vector2.ZERO, 2.4 if m3 else 1.8, 4.0, 2.0, 0.0, 0.7 if m3 else 0.5)
				_fx.rpc(&"splash", kills[k], Vector2(1.4, 0))
	return kills


## opts: burn (Firecracker: nổ để lại cháy), zaps (Popcorn Storm: mỗi vụ nổ phóng N tia sét), sp (sức sét)
func _booms(kills: PackedVector2Array, chance: float, power: float, depth: int, opts := {}) -> void:
	if chance <= 0.0 or depth > 2:
		return
	var next := PackedVector2Array()
	var zn: int = opts.get("zaps", 0)
	for kp in kills:
		if randf() * 100.0 < chance:
			horde.apply_hit(kp, Vector2.ZERO, 1.7, 20.0 * (1.0 + power / 100.0), 5.0, float(opts.get("burn", 0.0)))
			next.append_array(horde.last_kills)
			_fx.rpc(&"boom", kp, Vector2.ZERO)
			_ignite_near(kp, 1.7)
			if zn > 0:
				for j in horde.nearest_alive(kp, zn, 5.0, PackedInt32Array()):
					var tp: Vector2 = horde.pos[j]
					horde.apply_hit(tp, Vector2.ZERO, 0.4, 10.0 * (1.0 + float(opts.get("sp", 0.0)) / 100.0), 0.0)
					next.append_array(horde.last_kills)
					_fx.rpc(&"zap", kp, tp)
	if next.size() > 0:
		_booms(next, chance, power, depth + 1, opts)


func _dlog(msg: String) -> void:
	if _dish_log:
		print("DISH ", msg)


## Đánh thêm một con (chỉ khi còn sống). Trả về kill (nếu có) qua kills.
func _bonus(i: int, d: float, kills: PackedVector2Array) -> void:
	if horde.state[i] == 1 and d > 0.0:
		horde.hit_one(i, d)
		kills.append_array(horde.last_kills)


## Chủ phòng: cơ chế của từng món (DishDB) sau một bước nấu. mods.dm: stat -> [giá trị, cấp].
## Lõi Băng (host): horde._damage tích lớp băng / đóng băng / ghi con vừa vỡ băng; ở đây nổ mảnh băng.
## Mỗi con vỡ bắn 3 mảnh sang con gần (sát thương + Chill); mảnh trúng con đang đóng băng thì con đó vỡ
## ở khung sau -> nổ lốp bốp dây chuyền.
func _chill_tick() -> void:
	for i in horde.froze:
		_fx.rpc(&"freeze", horde.pos[i], Vector2.ZERO)
	horde.froze.clear()
	var list := horde.shattered.duplicate()
	horde.shattered.clear()
	for e in list:
		var i: int = e[0]
		var d: float = e[1]
		var ip: Vector2 = horde.pos[i]
		_fx.rpc(&"freeze_pop", ip, Vector2.ZERO)
		for j in horde.nearest_alive(ip, 3, 3.5, PackedInt32Array([i])):
			_fx.rpc(&"ice_shard", ip, horde.pos[j])
			horde.apply_hit(horde.pos[j], Vector2.ZERO, 0.4, d * 0.35, 1.5, 0.0, 0.4)
	if not list.is_empty():
		_dlog("chill SHATTER x%d" % list.size())


func _dish_fx(peer: int, mods: Dictionary, origin: Vector2, facing: Vector2, dmg: float,
		hit_ids: PackedInt32Array, kills: PackedVector2Array) -> PackedVector2Array:
	var dm: Dictionary = mods.get("dm", {})
	if dm.is_empty():
		return kills
	var sp := 1.0 + float(mods.get("shock_power", 0.0)) / 100.0
	var bp := 1.0 + float(mods.get("boom_power", 0.0)) / 100.0
	var alive := PackedInt32Array()
	for i in hit_ids:
		if horde.state[i] == 1 and not alive.has(i):
			alive.append(i)
	# --- Shaking Beef: chỉ trúng 1-2 con
	if dm.has("shaking_beef") and hit_ids.size() >= 1 and hit_ids.size() <= 2:
		for i in alive:
			_bonus(i, dmg * float(dm.shaking_beef[0]) / 100.0, kills)
	# --- Wok-Fired Chili: con đang cháy sẵn
	if dm.has("wok_chili"):
		var n := 0
		for i in horde.hot_hits:
			if alive.has(i):
				_bonus(i, dmg * float(dm.wok_chili[0]) / 100.0, kills)
				n += 1
		if n > 0:
			_dlog("wok hot=%d" % n)
	# --- Weeping Onion: bị chậm liên tục >= 3s
	if dm.has("weeping_onion"):
		var n2 := 0
		for i in alive:
			if horde.slow_age[i] >= 3.0:
				_bonus(i, dmg * float(dm.weeping_onion[0]) / 100.0, kills)
				n2 += 1
		if n2 > 0:
			_dlog("onion soaked=%d" % n2)
	# --- Lullaby Shroom: đòn đầu lên con chưa bị đánh luôn chí mạng; boss: mỗi N giây
	if dm.has("lullaby_shroom"):
		var lv: int = dm.lullaby_shroom[1]
		var cm := (1.0 if mods.get("crit", false) else 2.0) + float(dm.lullaby_shroom[0]) / 100.0 - 1.0
		for i in horde.fresh_hits:
			if alive.has(i) and i != horde.boss_idx:
				_bonus(i, dmg * cm, kills)
		var now := Time.get_ticks_msec()
		var gap: float = DishDB.get_dish("lullaby_shroom").g[lv] * 1000.0
		if horde.boss_idx >= 0 and alive.has(horde.boss_idx) and now - int(_lull_boss.get(peer, -999999)) >= gap:
			_lull_boss[peer] = now
			_bonus(horde.boss_idx, dmg * cm, kills)
			_dlog("lullaby boss crit")
	# --- Dragon Chili: tầng lửa, đủ 5 thì bùng
	if dm.has("dragon_chili"):
		var fv: float = dm.dragon_chili[0]
		for i in alive:
			if horde.state[i] != 1:
				continue
			horde.fire_n[i] = mini(horde.fire_n[i] + 1, 5)
			horde.burn_t[i] = 3.0
			horde.burn_dps[i] = maxf(horde.burn_dps[i], fv * horde.fire_n[i])
			if horde.fire_n[i] >= 5:
				horde.fire_n[i] = 0
				var fp: Vector2 = horde.pos[i]
				horde.apply_hit(fp, Vector2.ZERO, 2.6, fv * 4.0, 3.0, fv * 2.0)
				kills.append_array(horde.last_kills)
				for j in horde.last_hits:
					if horde.state[j] == 1:
						horde.fire_n[j] = maxi(horde.fire_n[j], 2)
				_fx.rpc(&"ember", fp, Vector2.ZERO)
				_fx.rpc(&"boom", fp, Vector2.ZERO)
				_dlog("chili FLARE at %s hit=%d" % [fp, horde.last_hits.size()])
	# --- Frost Cream: 3 đòn thì đóng băng, đánh con đang đóng băng thì vỡ băng
	if dm.has("frost_cream"):
		var shards := int(dm.frost_cream[0])
		for i in alive:
			if horde.state[i] != 1:
				continue
			if horde.frozen_t[i] > 0.0 and horde.asleep[i] == 0:
				horde.frozen_t[i] = 0.0
				horde.frost_n[i] = 0
				var ip: Vector2 = horde.pos[i]
				_bonus(i, dmg * 0.5, kills)
				for j in horde.nearest_alive(ip, shards, 4.0, PackedInt32Array([i])):
					var tp: Vector2 = horde.pos[j]
					horde.apply_hit(tp, Vector2.ZERO, 0.5, dmg * 0.4, 2.0, 0.0, 0.4)
					kills.append_array(horde.last_kills)
					_fx.rpc(&"ice_shard", ip, tp)
				_dlog("frost SHATTER shards=%d" % shards)
			else:
				horde.frost_n[i] += 1
				if horde.frost_n[i] >= 3:
					horde.frost_n[i] = 0
					horde.frozen_t[i] = 1.5
					_fx.rpc(&"freeze", horde.pos[i], Vector2.ZERO)
	# --- Swordfish Flakes: kết liễu con dưới ngưỡng máu
	if dm.has("swordfish_flakes"):
		for i in alive:
			if horde.state[i] != 1:
				continue
			var thr: float = float(dm.swordfish_flakes[0]) / 100.0 * (1.0 / 3.0 if i == horde.boss_idx else 1.0)
			if horde.hp[i] < horde.max_hp_of(i) * thr:
				_bonus(i, horde.hp[i] + 1.0, kills)
				_fx.rpc(&"blade", horde.pos[i] + Vector2(-0.6, -0.6), horde.pos[i] + Vector2(0.6, 0.6))
	# --- Sticky Fuse Salad: gắn ngòi lên một con (mỗi người một ngòi)
	if dm.has("fuse_salad") and alive.size() > 0:
		var cur: int = _fuse_of.get(peer, -1)
		if cur < 0 or horde.state[cur] != 1 or horde.fuse_t[cur] <= 0.0:
			var t := alive[0]
			if horde.state[t] == 1:
				horde.fuse_t[t] = 2.0
				horde.fuse_dmg[t] = float(dm.fuse_salad[0]) * bp
				horde.fuse_hits[t] = 0
				_fuse_of[peer] = t
				_fx.rpc(&"ember", horde.pos[t], Vector2.ZERO)
	# --- Lightning Corn: sét nhảy; không còn ai để nhảy thì tiếp đất dồn vào mục tiêu
	if dm.has("lightning_corn") and hit_ids.size() > 0:
		var jumps := int(dm.lightning_corn[0])
		var clv: int = dm.lightning_corn[1]
		var src := hit_ids[0]
		for i in hit_ids:
			if horde.state[i] == 1:
				src = i
				break
		var bolt := maxf(10.0, dmg * 0.5) * sp
		var visited := PackedInt32Array(hit_ids)
		var cur_p: Vector2 = horde.pos[src]
		var d := bolt
		var done := 0
		for k in jumps:
			var nx := horde.nearest_alive(cur_p, 1, 4.5, visited)
			if nx.is_empty():
				break
			var j := nx[0]
			var tp: Vector2 = horde.pos[j]
			horde.hit_one(j, d)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"zap", cur_p, tp)
			visited.append(j)
			cur_p = tp
			d *= 0.7
			done += 1
		if done == 0 and horde.state[src] == 1:
			var gm: float = DishDB.get_dish("lightning_corn").g[clv]
			horde.hit_one(src, bolt * gm)
			kills.append_array(horde.last_kills)
			if clv >= 2 and horde.state[src] == 1:
				horde.frozen_t[src] = maxf(horde.frozen_t[src], 0.3)
			_fx.rpc(&"storm", horde.pos[src], Vector2.ZERO)
			_dlog("corn GROUND x%.1f dmg=%.1f lv=%d" % [gm, bolt * gm, clv])
		elif done > 0:
			_dlog("corn CHAIN jumps=%d/%d first=%.1f" % [done, jumps, bolt])
	# --- Capacitor Spring Rolls: đòn không giết tích điện, kill thì xả
	if dm.has("capacitor_rolls"):
		var c: int = int(_cap.get(peer, 0)) + alive.size()
		c = mini(c, int(dm.capacitor_rolls[0]))
		if kills.size() > 0 and c > 0:
			var tg := horde.nearest_alive(origin, 4, 6.0, PackedInt32Array())
			if tg.size() > 0:
				var each := c * 5.0 * sp / tg.size()
				for j in tg:
					var tp2: Vector2 = horde.pos[j]
					horde.hit_one(j, each)
					kills.append_array(horde.last_kills)
					_fx.rpc(&"zap", origin, tp2)
				_dlog("capacitor dump charge=%d" % c)
				c = 0
		_cap[peer] = c
	# --- Static Popcorn: điện tích tích khi di chuyển
	var stn: int = mods.get("static_n", 0)
	if stn > 0:
		for j in horde.nearest_alive(origin, stn, 6.0, PackedInt32Array()):
			var tp3: Vector2 = horde.pos[j]
			horde.hit_one(j, 12.0 * sp)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"zap", origin, tp3)
	# --- Abyss Tentacle Salad: mỗi bước thứ 3 kéo quái về mục tiêu + làm chậm
	if dm.has("tentacle_salad") and mods.get("third", false) and hit_ids.size() > 0:
		var tc: Vector2 = horde.pos[hit_ids[0]]
		horde.pull_toward(tc, 4.0, 9.0)
		horde.apply_hit(tc, Vector2.ZERO, 4.0, 1.0, 0.0, 0.0, float(dm.tentacle_salad[0]) / 100.0)
		kills.append_array(horde.last_kills)
		_fx.rpc(&"splash", tc, Vector2(4.0, 0))
	# --- Seared Swordfish: mỗi bước thứ 3 phóng dao bay xuyên
	if dm.has("blades") and mods.get("third", false):
		var nb := int(dm.blades[0])
		for b in nb:
			var ang := facing.angle() + (b - (nb - 1) / 2.0) * (TAU / maxf(nb, 1) * 0.6)
			var dir := Vector2.from_angle(ang)
			horde.apply_line(origin, dir, 5.5, 0.35, dmg * 0.6)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"blade", origin, origin + dir * 5.5)
	# --- Tentacle Kebab: quất con xa nhất trong tầm và kéo về
	if dm.has("tentacle_kebab"):
		var far := horde.nearest_alive(origin, 40, minf(float(dm.tentacle_kebab[0]), 10.0), hit_ids)
		if far.size() > 0:
			var fj := far[far.size() - 1]
			var fp2: Vector2 = horde.pos[fj]
			if fp2.distance_to(origin) > 2.5:
				_bonus(fj, dmg * 0.6, kills)
				if horde.state[fj] == 1:
					horde.vel[fj] = (origin - fp2).normalized() * 14.0
				_fx.rpc(&"zap", origin, fp2)
	# --- Brine Pickles: con bị chậm mà chết thì vỡ nước muối
	if dm.has("brine_pickles"):
		var nbp := 0
		for i in hit_ids:
			if horde.state[i] == 2 and horde.slow_t[i] > 0.0 and nbp < 4:
				nbp += 1
				var bp2: Vector2 = horde.pos[i]
				horde.apply_hit(bp2, Vector2.ZERO, 2.5, 1.0, 1.0, 0.0, float(dm.brine_pickles[0]) / 100.0)
				kills.append_array(horde.last_kills)
				_fx.rpc(&"splash", bp2, Vector2(2.5, 0))
	# --- Blast Cherry Bombs: xác nổ to theo số quái xung quanh; đứng một mình thì xịt
	if dm.has("blast_cherry") and kills.size() > 0:
		var per: float = float(dm.blast_cherry[0]) / 100.0
		var src_k := kills.duplicate()
		for k in mini(src_k.size(), 8):
			var kp: Vector2 = src_k[k]
			var nn := horde.nearest_alive(kp, 8, 2.5, PackedInt32Array()).size()
			var mult := 0.3 if nn == 0 else 1.0 + per * nn
			var r := 1.3 + 0.18 * nn
			horde.apply_hit(kp, Vector2.ZERO, r, 14.0 * bp * mult, 5.0)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"boom", kp, Vector2.ZERO)
			_dlog("cherry near=%d mult=%.2f r=%.1f" % [nn, mult, r])
	return kills


## Chủ phòng: ngòi nổ hết giờ (hoặc con mang ngòi chết) -> nổ
func _tick_fuses() -> void:
	for f in horde.fuse_pops:
		var fp: Vector2 = f[0]
		horde.apply_hit(fp, Vector2.ZERO, 2.2, float(f[1]), 6.0)
		_fx.rpc(&"boom", fp, Vector2.ZERO)
		_dlog("fuse POP dmg=%.1f" % float(f[1]))
	horde.fuse_pops.clear()


## Chủ phòng: fusion dựa trên kill/chí mạng (Sweet & Sour, Maillard Crust, Sugar Rush). Trả về kills đã cộng thêm.
func _fusion_kills(peer: int, mods: Dictionary, fus: Dictionary, origin: Vector2, hit_ids: PackedInt32Array,
		kills: PackedVector2Array, slow: float) -> PackedVector2Array:
	if fus.has("sweet_sour") and slow > 0.0 and kills.size() > 0:
		var c: int = int(_ss_pot.get(peer, 0)) + kills.size()
		var need := RunBuild.fusion_value("sweet_sour", fus.sweet_sour)
		if c >= need:
			c -= need
			_heal_all.rpc(1)
			_fx.rpc(&"plate", origin, Vector2(1.5, 0))
		_ss_pot[peer] = c
	if fus.has("maillard") and mods.get("crit", false) and hit_ids.size() > 0:
		var tp: Vector2 = horde.pos[hit_ids[0]]
		horde.apply_hit(tp, Vector2.ZERO, 2.0, float(RunBuild.fusion_value("maillard", fus.maillard)), 3.0, 14.0)
		kills.append_array(horde.last_kills)
		_fx.rpc(&"ember", tp, Vector2.ZERO)
		_fx.rpc(&"boom", tp, Vector2.ZERO)
	if fus.has("sugar_rush") and kills.size() > 0:
		var c2: int = int(_rush.get(peer, 0)) + kills.size()
		var need2 := RunBuild.fusion_value("sugar_rush", fus.sugar_rush)
		if c2 >= need2:
			c2 -= need2
			var zd: float = 45.0 * (1.0 + float(mods.get("shock_power", 0.0)) / 100.0)
			for j in horde.nearest_alive(origin, 8, 9.0, PackedInt32Array()):
				var tp3: Vector2 = horde.pos[j]
				horde.apply_hit(tp3, Vector2.ZERO, 0.9, zd, 2.0)
				kills.append_array(horde.last_kills)
				_fx.rpc(&"storm", tp3, Vector2.ZERO)
		_rush[peer] = c2
	return kills


## Hiệu ứng hình ảnh cho mọi máy (chủ phòng gọi).
@rpc("authority", "call_local", "unreliable")
func _fx(kind: StringName, a: Vector2, b: Vector2) -> void:
	var pa := Vector3(a.x, 0, a.y)
	var pb := Vector3(b.x, 0, b.y)
	if kind == &"zap" and multiplayer.is_server() and not _puddles.is_empty():
		_electrify(b)
	if String(kind).begins_with("flv_"):
		FX.play(self, "flavor_" + String(kind).substr(4), pa)
		return
	if kind == &"t_hit":
		FX.play(self, "hit_spark", pa, pb)
		FX.impact_star(self, pa + Vector3.UP * 0.6, Color(1, 0.95, 0.75), 1.1, 0.07)
		return
	if kind == &"t_cleaver":
		FX.play(self, "cleaver_chunks", pa, pb)
		return
	match kind:
		&"boom":
			FX.bomb(self, pa, 1.7)
		&"blast":
			# nổ gọn cho chùm nổ của món: sóng + tia lửa, không khói/nám/mảnh vỡ
			FX.explosion(self, pa, 1.5, Color(1.0, 0.85, 0.45), Color(1.0, 0.35, 0.08))
		&"zap":
			FX.lightning(self, pa + Vector3.UP * 0.6, pb + Vector3.UP * 0.6, 0.2, 0.8)
		&"blade":
			FX.streak(self, pa + Vector3.UP * 0.5, pb + Vector3.UP * 0.5, Color(0.75, 0.8, 0.86))
		&"ice_shard":
			FX.streak(self, pa + Vector3.UP * 0.5, pb + Vector3.UP * 0.5, Color(0.17, 0.91, 0.96))
			FX.play(self, "ice_shatter", pb)
		&"freeze":
			FX.play(self, "ice_freeze", pa)
		&"freeze_pop":   # vỡ băng: nổ mảnh băng + gai băng mọc lên + tiếng "pop"
			FX.play(self, "ice_shatter", pa)
			FX.px(self, "frost_spikes", pa, false, 1.2, 1.0)
			FX.explosion(self, pa, 1.1, Color(0.85, 0.97, 1.0), Color(0.17, 0.91, 0.96))
			Sfx.play(&"chain_done", -6.0, randf_range(1.5, 1.9), 0.0, 1.0)
		&"ring":
			FX.play(self, "fire_ring", pa)
			_scar(pa, b.x * 0.8, Color(1.0, 0.45, 0.12), 10, 0.3)
		&"storm":
			FX.lightning(self, pa + Vector3(0, 7, 0), pa, 0.3, 1.2)
		# --- kỹ thuật Chuỗi Nấu (b = hướng chém)
		&"chop":
			# 3 nhát băm nối nhau theo thời gian (không chồng một lúc) -> đọc ra "băm băm băm"
			var f3 := Vector3(b.x, 0, b.y)
			for k in 3:
				get_tree().create_timer(0.07 * k).timeout.connect(func():
					FX.slash(self, pa + f3 * (0.3 + k * 0.25), f3, 1.3 + k * 0.15, k % 2 == 1, Color(0.8, 0.95, 1.0))
					FX.sparks(self, pa + f3 * (0.9 + k * 0.25) + Vector3.UP * 0.5, Color(0.85, 0.95, 1.0), 8, 5.0, 0.2))
		&"slice":
			# đường cắt ngang rộng: 2 vòng cung trắng lệch nhau + tia sáng
			var f3 := Vector3(b.x, 0, b.y)
			FX.slash(self, pa, f3, 2.6, false, Color(1, 1, 1))
			FX.slash(self, pa + f3 * 0.3, f3, 2.2, true, Color(0.7, 0.95, 1.0))
			FX.sparks(self, pa + f3 * 1.6 + Vector3.UP * 0.5, Color(0.9, 1.0, 1.0), 20, 8.0, 0.25)
		&"spear_fly":
			# cây xiên bay thật: sprite dụng cụ bay thẳng tới đích, cắm lại 2 giây rồi mờ đi
			var spr := Sprite3D.new()
			spr.texture = Icons.weapon("spear")
			spr.pixel_size = 0.036
			spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			spr.axis = Vector3.AXIS_Y
			var dir := (pb - pa).normalized()
			spr.rotation.y = -atan2(dir.z, dir.x) + PI * 0.25   # icon vẽ chéo 45°
			add_child(spr)
			spr.global_position = pa + Vector3.UP * 0.6
			var fly := spr.create_tween()
			fly.tween_property(spr, "global_position", pb + Vector3.UP * 0.6, maxf(pa.distance_to(pb) / 32.0, 0.08))
			fly.tween_callback(func(): FX.sparks(self, pb + Vector3.UP * 0.6, Color(1.0, 0.9, 0.7), 10, 4.0, 0.25))
			fly.tween_interval(2.0)
			fly.tween_property(spr, "modulate:a", 0.0, 0.3)
			fly.tween_callback(spr.queue_free)
			# xé gió: hai vệt gió trắng chạy song song hai bên đường bay + vạch tốc độ dọc đường
			var side := Vector3(-dir.z, 0, dir.x) * 0.45
			for sgn in [-1.0, 1.0]:
				FX.streak(self, pa + side * sgn + Vector3.UP * 0.6, pb + side * sgn + Vector3.UP * 0.6, Color(0.92, 0.97, 1.0))
			for d in range(1, int(pa.distance_to(pb)), 3):
				FX.play(self, "speed_lines", pa + dir * d, dir)
		&"skewer":
			var f3 := Vector3(b.x, 0, b.y)
			FX.play(self, "spear_thrust", pa, f3)
			for d in [1.5, 3.0, 4.5]:
				FX.sparks(self, pa + f3 * d + Vector3.UP * 0.5, Color(1.0, 0.9, 0.7), 8, 4.0, 0.25)
		&"sear":
			# áp chảo: tiếng xèo = tia mỡ bắn + chút khói, không nổ
			var sp := pa + Vector3(b.x, 0, b.y) * 1.2
			FX.slash(self, pa, Vector3(b.x, 0, b.y), 1.7, false, Color(1.0, 0.75, 0.45))
			FX.sparks(self, sp + Vector3.UP * 0.4, Color(1.0, 0.7, 0.3), 14, 4.0, 0.3)
			FX.sparks(self, sp + Vector3.UP * 0.6, Color(0.75, 0.7, 0.68), 6, 1.0, 0.7, true)
		&"simmer":
			# ninh: hơi nước bốc lên quanh người
			for k in 8:
				var ang := TAU * k / 8.0
				FX.sparks(self, pa + Vector3(cos(ang) * 1.3, 0.3, sin(ang) * 1.3), Color(0.88, 0.93, 1.0), 3, 1.0, 0.8)
		&"flambe":
			var f3 := Vector3(b.x, 0, b.y)
			# flambé: một lưỡi lửa liếm theo hướng chém (tia lửa dọc đường), không nổ
			for d in [0.8, 1.6, 2.4, 3.2]:
				FX.sparks(self, pa + f3 * d + Vector3.UP * 0.4, Color(1.0, 0.6, 0.2), 8, 2.5, 0.35)
		&"toss":
			# tung chảo: vòng quét + bụi tung, không nổ
			FX.slash(self, pa, Vector3(b.x, 0, b.y), 2.4, false, Color(1.0, 0.9, 0.7))
			FX.slash(self, pa, -Vector3(b.x, 0, b.y), 2.4, true, Color(1.0, 0.9, 0.7))
			FX.sparks(self, pa + Vector3.UP * 0.2, Color(0.8, 0.72, 0.6), 14, 3.0, 0.5, true)
		&"season":
			# rắc gia vị: vòng vàng loé + hạt vàng rơi từ trên xuống quanh người
			for k in 6:
				var ang := TAU * k / 6.0
				FX.sparks(self, pa + Vector3(cos(ang) * 1.6, 1.6, sin(ang) * 1.6), Color(1, 0.95, 0.6), 6, 1.5, 0.6)
		&"plate":
			# chốt món: đĩa đập xuống, mặt đất nứt, vòng sáng lớn
			var r := 2.4 if b.y == 0.0 and b.x < 1.5 else maxf(b.x, 2.4)
			# bước cuối vẫn là cú chốt nặng nhất, nhưng gọn: một vòng đập đất, không nấm nổ
			FX.ground_impact(self, pa, r * 0.7, Color(1.0, 0.8, 0.9), 0.0)
			FX.sparks(self, pa + Vector3.UP * 0.5, Color(1, 0.9, 0.95), 18, 6.0, 0.3)
		&"pool":
			FX.play(self, "fire_ring", pa)
		# --- vũ khí
		&"pan":
			FX.slash(self, pa, Vector3(b.x, 0, b.y), 2.1, false, Color(1.0, 0.85, 0.6))
		&"ember":
			FX.play(self, "flavor_spicy", pa)
		&"sugar":
			FX.play(self, "flavor_sweet", pa)
		&"splash":
			FX.play(self, "splash_wine", pa)
		&"flambe_burst":
			FX.play(self, "fire_ring", pa)
			FX.play(self, "flavor_spicy", pa)
			_scar(pa, 2.2, Color(1.0, 0.4, 0.08), 9, 0.35)
		&"acid":
			FX.play(self, "flavor_sour", pa)
		&"guard":
			FX.play(self, "guard_flash", pa)
		&"smash":
			FX.ground_impact(self, pa, 2.5, Color(1.0, 0.75, 0.35), 0.0)
			_scar(pa, 2.3, Color(1.0, 0.75, 0.35), 12, 0.45)
		&"dice":
			# hạt lựu: khối vuông nhỏ văng tung + vòng chém thép
			FX.sparks(self, pa + Vector3.UP * 0.5, Color(1.0, 0.45, 0.35), 22, 4.5, 0.7, true, 0.12)
			FX.sparks(self, pa + Vector3.UP * 0.5, Color(0.85, 0.95, 1.0), 12, 6.0, 0.25)
			GameState.shake(0.15)
			Sfx.play(&"swing", -4.0, 1.4)
		&"shabu":
			FX.play(self, "broth_splash", pa)
		&"braise":
			FX.play(self, "steam_puff", pa)
		&"fresh":
			FX.sparks(self, pa + Vector3.UP * 0.7, Color(0.6, 1.0, 1.0), 24, 5.0, 0.4)
			FX.damage_number(self, pa, "FRESH!", Color(0.6, 1.0, 1.0), true)
		&"boil":
			FX.play(self, "boil_bubbles", pa)
			FX.play(self, "steam_puff", pa)
			_scar(pa, maxf(b.x, 1.5) * 0.8, Color(1.0, 0.7, 0.3), 4, 0.15)
		&"homing":
			var bt := Bottle.throw(self, pa + Vector3.UP * 1.0, pb, 1)
			bt.landed.connect(func(lp3: Vector3):
				FX.play(self, "splash_wine", lp3))
		# --- 4 dụng cụ mới
		&"dough":
			FX.play(self, "flour_puff", pa)
			_scar(pa, maxf(b.x, 1.0) * 0.7, Color(0.9, 0.7, 0.4), 5, 0.15)
		&"bowl":
			FX.streak(self, pa + Vector3.UP * 0.3, pb + Vector3.UP * 0.3, Color(0.92, 0.83, 0.67))
			FX.debris(self, pb, 6, 1.4, Color(0.9, 0.8, 0.6))
		&"vortex":
			_vortex_vis(pa, b.x)
		&"sweep":
			FX.slash(self, pa + Vector3(b.x, 0, b.y) * 0.4, Vector3(b.x, 0, b.y), 3.2, false, Color(1.0, 0.55, 0.15))
			for k in 3:
				var dd := Vector3(b.x, 0, b.y).rotated(Vector3.UP, deg_to_rad(-45.0 + k * 45.0))
				FX.play(self, "flavor_spicy", pa + dd * 2.2)
			_scar(pa + Vector3(b.x, 0, b.y) * 2.0, 1.5, Color(1.0, 0.45, 0.1), 3, 0.15)
		&"pepper_cloud":
			FX.sparks(self, pa + Vector3.UP * 0.6, Color(0.28, 0.24, 0.2), 40, 2.0, 1.0, true)
			FX.sparks(self, pa + Vector3.UP * 0.6, Color(0.9, 0.3, 0.15), 14, 3.0, 0.5)
		&"pepper_hit":
			FX.streak(self, pa + Vector3.UP * 0.6, pb + Vector3.UP * 0.5, Color(0.24, 0.17, 0.2))
		&"shatter":
			FX.play(self, "caramel_shatter", pa)
			FX.damage_number(self, pa, "CRACK!", Color(1.0, 0.75, 0.3), false)
		&"bump":
			FX.sparks(self, pa + Vector3.UP * 0.4, Color(1.0, 0.9, 0.7), 10, 4.0, 0.3)
		&"sneeze":
			FX.sparks(self, pa + Vector3.UP * 0.7, Color(0.95, 1.0, 0.85), 22, 4.5, 0.5, true)
			FX.damage_number(self, pa, "ACHOO!", Color(0.95, 1.0, 0.7), false)
		&"cyclone":
			_vortex_vis(pa, 1.2)
			FX.sparks(self, pa + Vector3.UP * 0.8, Color(0.3, 0.25, 0.2), 50, 5.0, 0.8, true)
		&"foam":
			FX.play(self, "cream_puff", pa)
		&"bluefire":
			FX.play(self, "blue_flame", pa)
			_scar(pa, 1.6, Color(0.35, 0.55, 1.0), 6, 0.25)
		&"lance":
			FX.play(self, "fire_ring", pa)
			_scar(pa, 1.8, Color(1.0, 0.5, 0.15), 8, 0.3)


## Lốc kem trắng hồng xoáy tròn tại chỗ trong `life` giây rồi tan.
func _vortex_vis(p: Vector3, life: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.4
	tm.outer_radius = 3.0
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.9, 1.0, 0.5)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = p + Vector3.UP * 0.25
	mi.scale = Vector3(0.3, 0.2, 0.3)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(1, 0.2, 1), 0.3)
	tw.tween_property(mi, "rotation:y", TAU * life * 1.5, life)
	tw.chain().tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(mi.queue_free)
	FX.sparks(self, p + Vector3.UP * 0.6, Color(1, 0.95, 1), 24, 4.0, 0.6)


## Đòn mạnh phá mặt đất: vết nứt cháy + đất đá văng, rồi nguội và tan biến dần.
func _scar(p: Vector3, r: float, glow: Color, chunks: int, shake: float) -> void:
	FX.scorch(self, p, r, glow, 4.0 + r)
	if chunks > 0:
		FX.debris(self, p, chunks, r * 1.2)
	if shake > 0.0:
		GameState.shake(shake)


## Chiêu từ Đồ Uống / né có lửa: gửi lên chủ phòng.
func request_skill(kind: StringName, origin: Vector2, value: float) -> void:
	var pw := build.stat("power")
	var sp := build.stat("shock_power")
	if multiplayer.is_server():
		_do_skill(kind, origin, value, pw, sp)
	else:
		_send_later(func(): _req_skill.rpc_id(1, kind, origin, value, pw, sp))


@rpc("any_peer", "call_remote", "reliable")
func _req_skill(kind: StringName, origin: Vector2, value: float, pw: float, sp: float) -> void:
	if multiplayer.is_server():
		_do_skill(kind, origin, value, pw, sp)


func _do_skill(kind: StringName, origin: Vector2, value: float, pw: float, sp: float) -> void:
	match kind:
		&"sugar":
			var sr := 5.0 if value > 0.0 else 3.5
			horde.apply_hit(origin, Vector2.ZERO, sr, (35.0 if value > 0.0 else 20.0) * (1.0 + pw / 100.0), 10.0, 0.0, 0.3)
			_fx.rpc(&"sugar", origin, Vector2(sr, 0))
		&"ring":
			# Blazing Ginger Tea: bị vây bởi 6+ con thì vòng lửa to và nóng gấp đôi
			var big := horde.nearest_alive(origin, 6, 3.2, PackedInt32Array()).size() >= 6
			var rr := 6.4 if big else 3.2
			horde.apply_hit(origin, Vector2.ZERO, rr, 25.0 * (2.0 if big else 1.0) * (1.0 + pw / 100.0), 7.0, 16.0 if big else 8.0)
			_fx.rpc(&"ring", origin, Vector2(rr, 0))
			_dlog("ginger ring big=%s" % big)
		&"meatball":
			horde.apply_hit(origin, Vector2.ZERO, 2.6, value * (1.0 + pw / 100.0), 8.0, 6.0)
			_fx_boom_big(origin)
			_fx.rpc(&"boom", origin, Vector2.ZERO)
			_dlog("meatball dmg=%.1f" % value)
		&"glaze":
			horde.apply_hit(origin, Vector2.ZERO, 3.2, value * (1.0 + pw / 100.0), 5.0, 0.0, 0.5)
			_fx.rpc(&"sugar", origin, Vector2(3.2, 0))
		&"sleep":
			for j in horde.nearest_alive(origin, 40, 4.0, PackedInt32Array()):
				if j != horde.boss_idx:
					horde.frozen_t[j] = 2.0
					horde.asleep[j] = 1
			_fx.rpc(&"sugar", origin, Vector2(4.0, 0))
		&"flame2":
			horde.apply_hit(origin, Vector2.ZERO, 3.2, value, 4.0, value)
			_fx.rpc(&"ring", origin, Vector2(3.2, 0))
		&"flame":
			horde.apply_hit(origin, Vector2.ZERO, 1.6, value, 3.0, value * 0.5)
			_fx.rpc(&"ring", origin, Vector2(1.6, 0))
		&"storm":
			var near := horde.nearest_alive(origin, 10, 8.0, PackedInt32Array())
			if near.size() > 0 and near.size() < 3:
				# Thunder Smoothie: ít quái thì cả 6 tia dồn vào con trâu nhất
				var tj := near[0]
				for j in near:
					if horde.hp[j] > horde.hp[tj]:
						tj = j
				for k in 6:
					if horde.state[tj] == 1:
						horde.hit_one(tj, 30.0 * (1.0 + sp / 100.0))
				_fx.rpc(&"storm", horde.pos[tj], Vector2.ZERO)
				return
			for k in mini(near.size(), 6):
				var tp: Vector2 = horde.pos[near[k]]
				horde.apply_hit(tp, Vector2.ZERO, 0.8, 30.0 * (1.0 + sp / 100.0), 2.0)
				_fx.rpc(&"storm", tp, Vector2.ZERO)


func on_dodge(pos: Vector3) -> void:
	_dodge_ms = Time.get_ticks_msec()
	var dmg := build.stat("ember_skewers")
	if dmg > 0.0:
		var low := GameState.hp * 2 <= GameState.max_hp
		request_skill(&"flame2" if low else &"flame", Vector2(pos.x, pos.z), dmg * (2.0 if low else 1.0))


# ------------------------------------------------------------------ Cảm Hứng & món ăn
func _update_build(delta: float) -> void:
	var lp := local_player()
	var gained := maxi(horde.kills - _last_kills, 0)
	_last_kills = horde.kills
	_insp += gained
	# hồi máu mỗi N kill
	var heal_every := build.stat("heal_every", 0.0)
	if heal_every > 0.0:
		_heal_acc += gained
		# một nổ giết nhiều quái thì hồi đủ số lần (trước đây dư kill bị xoá mất)
		while _heal_acc >= heal_every:
			_heal_acc -= heal_every
			if GameState.hp < GameState.max_hp:
				GameState.heal(1)
			elif build.mech.has("heal_every"):
				# Stinger Honey: đầy máu thì thành khiên mật ong
				var cap := int(DishDB.get_dish("stinger_honey").g[int(build.mech.heal_every[1])])
				if _shield < cap:
					_shield += 1
					GameState.say("Honey shield x%d" % _shield, Color(1, 0.75, 0.3))
			if build.style.get("sig", "") == "sweet_wave" and lp and not lp.get(&"dead"):
				request_skill(&"sugar", Vector2(lp.global_position.x, lp.global_position.z),
						1.0 if build.style.get("mastered", false) else 0.0)
	_update_dishes(delta, lp)
	_update_primes(delta)
	# Át vị Cay: thỉnh thoảng tự bỏng (không chết)
	var sb := build.stat("self_burn")
	if sb > 0.0 and lp and not lp.get(&"dead"):
		_selfburn_t += delta
		if _selfburn_t >= sb:
			_selfburn_t = 0.0
			if GameState.hp > 1:
				GameState.damage_player(1)
				GameState.say_icons([Icons.flavor("spicy")], "-1", Color(1, 0.4, 0.2))
	# Trà Quán (Support): quái quanh bạn chậm 15% (+3% mỗi cấp menu)
	if GameState.menu_role() == "support" and lp and not lp.get(&"dead"):
		_aura_t -= delta
		if _aura_t <= 0.0:
			_aura_t = 0.25
			horde.affect_area(Vector2(lp.global_position.x, lp.global_position.z), 4.0, 0.15 + 0.03 * MenuBookData.menu_level("support"), 0.0)
	# đồ uống tự kích hoạt theo nhịp
	if lp and not lp.get(&"dead"):
		var p2 := Vector2(lp.global_position.x, lp.global_position.z)
		var ring_cd := build.stat("fire_ring_cd", 0.0)
		if ring_cd > 0.0:
			_ring_t += delta
			if _ring_t >= ring_cd:
				_ring_t = 0.0
				request_skill(&"ring", p2, 0.0)
		var storm_cd := build.stat("storm_cd", 0.0)
		if storm_cd > 0.0:
			_storm_t += delta
			if _storm_t >= storm_cd:
				_storm_t = 0.0
				request_skill(&"storm", p2, 0.0)
	if menu:
		_menu_gain(float(gained))
		_build_hud.set_inspiration(menu.meter, menu.need(), 0)
		return
	# đầy Cảm Hứng -> mở nắp chuông (ngoài chuyến; trong chuyến đã thay bằng Chảo Lửa)
	if _insp >= _insp_need and not _cloche.is_open() and lp and not lp.get(&"dead"):
		_insp -= _insp_need
		_chef_level += 1
		_insp_need = maxf(_insp_need, 12.0 + _chef_level * 6.0) if _insp_need > 99999.0 else 12.0 + _chef_level * 6.0
		_chef_upgrade()
	_build_hud.set_inspiration(_insp, _insp_need, _chef_level)


## Món cơ chế chạy theo thời gian trên máy người chơi
func _update_dishes(delta: float, lp: Node) -> void:
	var now := Time.get_ticks_msec()
	if _last_hp < 0:
		_last_hp = GameState.hp
	if GameState.hp < _last_hp:
		_hurt_ms = now
	elif GameState.hp > _last_hp and build.mech.has("honey_glaze") and lp and not lp.get(&"dead"):
		request_skill(&"glaze", Vector2(lp.global_position.x, lp.global_position.z), float(build.mech.honey_glaze[0]))
	_last_hp = GameState.hp
	if lp == null or lp.get(&"dead"):
		return
	var p2 := Vector2(lp.global_position.x, lp.global_position.z)
	# Static Popcorn: di chuyển thì tích điện, đứng yên thì rò
	if build.mech.has("static_popcorn"):
		var vel3: Vector3 = lp.get(&"velocity") if lp.get(&"velocity") != null else Vector3.ZERO
		if Vector2(vel3.x, vel3.z).length() > 1.0:
			_static_acc += delta
			if _static_acc >= 0.5:
				_static_acc = 0.0
				_static = minf(_static + 1.0, float(build.mech.static_popcorn[0]))
		else:
			_static = maxf(_static - delta * 2.0, 0.0)
	# Magma Beef Meatball: mỗi 6s nhắm đám đông nhất; ít quái thì giữ lại và nạp tới x3
	if build.mech.has("magma_meatball"):
		_mb_t += delta
		if _mb_t >= 6.0:
			var near := horde.nearest_alive(p2, 16, 9.0, PackedInt32Array())
			var best := -1
			var best_n := 0
			for i in near:
				var c := 0
				for j in near:
					if horde.pos[i].distance_squared_to(horde.pos[j]) < 6.25:
						c += 1
				if c > best_n:
					best_n = c
					best = i
			if best >= 0 and (best_n >= 3 or _mb_charge >= 3.0):
				request_skill(&"meatball", horde.pos[best], float(build.mech.magma_meatball[0]) * _mb_charge)
				_mb_t = 0.0
				_mb_charge = 1.0
			else:
				_mb_charge = minf(_mb_charge + delta * 0.4, 3.0)
	# Lullaby Shroom Tea
	var slp := build.stat("sleep_cd", 0.0)
	if slp > 0.0:
		_sleep_t += delta
		if _sleep_t >= slp:
			_sleep_t = 0.0
			request_skill(&"sleep", p2, 0.0)
	# Magma Espresso
	var esp := build.stat("espresso_cd", 0.0)
	if esp > 0.0 and _espresso_n == 0:
		_esp_t += delta
		if _esp_t >= esp:
			_esp_t = 0.0
			_espresso_n = 3
	# tốc độ: Breeze Gelato x2 sau khi lộn, Magma Espresso chậm 25%
	var spd := build.stat("speed")
	if build.mech.has("speed") and now - _dodge_ms < 2000:
		spd += float(build.mech.speed[0])
	var ms := BASE_SPEED * (1.0 + spd / 100.0) * (0.75 if _espresso_n > 0 else 1.0)
	if lp.get(&"move_speed") != null and absf(float(lp.get(&"move_speed")) - ms) > 0.01:
		lp.set(&"move_speed", ms)


## Stinger Honey: khiên mật ong đỡ một đòn (player.take_damage gọi)
func absorb_hit() -> bool:
	if _shield <= 0:
		return false
	_shield -= 1
	GameState.say("Honey shield blocked!", Color(1, 0.75, 0.3))
	return true


## Mở Hộp Cơm nấu ở làng: các món vào build ngay đầu chuyến
func _eat_bento() -> void:
	var names: PackedStringArray = []
	var icons: Array = [Icons.ui("cloche")]
	for e in GameState.take_bento():
		var d := DishDB.get_dish(String(e.id))
		if d.is_empty():
			continue
		build.eat(d, int(e.plate))
		names.append(String(d.name))
		icons.append(Icons.dish(d.id))
	# khay khởi đầu: món luyện nhất trong menu mang theo được dọn sẵn 1 đĩa thường
	if build.order.is_empty():
		var best := ""
		for id in GameState.carry_menu():
			var d := DishDB.get_dish(String(id))
			if d.is_empty() or not build.can_offer(d):
				continue
			if best == "" or GameState.mastery_level(id) > GameState.mastery_level(best):
				best = id
		if best != "":
			build.eat(DishDB.get_dish(best), 0, true)
			icons.append(Icons.dish(best))
			names.append(best)
	if names.size() > 0:
		GameState.heal(99)
		GameState.say_icons(icons, "", Color(1, 0.85, 0.45))


## Đủ Cảm Hứng (lên cấp Bếp): không mở bảng chọn nữa, bếp TỰ nấu thêm cho bạn -> không che màn hình,
## không dừng tay (chơi coop ổn). Ưu tiên nâng một món đang có (Simple -> Tasty -> Exquisite),
## hết món nâng được thì tặng một món mới hợp vị build.
func _chef_upgrade() -> void:
	var up: Array = []
	for id in build.order:
		if build.level_of(id) < 2:
			up.append(id)
	var lp := local_player()
	var where: Vector3 = lp.global_position + Vector3.UP * 1.6 if lp else Vector3.ZERO
	if not up.is_empty() and randf() < 0.7:
		var d := DishDB.get_dish(String(up[randi() % up.size()]))
		build.eat(d, 0)
		var lvn: String = DishDB.LEVEL_NAMES[build.level_of(d.id)]
		GameState.say_icons([Icons.dish(d.id)], "★".repeat(build.level_of(d.id) + 1), Color(1, 0.85, 0.4))
		FX.damage_number(self, where, "UP!", Color(1, 0.85, 0.4), false)
	else:
		var offer := build.roll_offer()
		if offer.is_empty():
			return
		var o: Dictionary = offer[0]
		_on_dish_picked(o.dish, int(o.plate))
		FX.damage_number(self, where, "NEW!", DishDB.PLATES[int(o.plate)].color, false)
	Sfx.play(&"chain_done", -8.0, 1.25, 0.0, 1.0)
	GameState.quest_event("dishes")


## Dọn xong phòng: loé sáng + vòng nổ vàng quanh mình, xu vàng văng ra khắp nơi rồi bay về người
func room_clear_burst(coins: int) -> void:
	var lp := local_player()
	if lp == null or _orbs == null:
		return
	var at: Vector3 = lp.global_position
	FX.play(self, "clear_burst", at)
	FX._flash_light(self, at, Color(1, 0.9, 0.6), 14.0, 9.0, 0.6)
	GameState.shake(0.35)
	GameState.hitstop(0.06)
	Sfx.play(&"chain_done", -2.0, 1.0, 0.0, 1.5)
	var n := clampi(coins / 2, 8, 50)
	for k in 5:
		var a := TAU * k / 5.0
		_orbs.burst(at + Vector3(cos(a), 0, sin(a)) * 1.2, n / 5, Color(1.0, 0.82, 0.3), 0.1, 4.5, 0.65)


## Số người trong đội (chủ phòng + khách)
func party_size() -> int:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp is OfflineMultiplayerPeer:
		return 1
	return multiplayer.get_peers().size() + 1


## Nguyên liệu quý (Sổ Menu) nằm dưới đất: ai đi qua thì nhặt. CHỦ PHÒNG giữ danh sách và xử lý
## tranh nhặt. Boss rơi mỗi người 1 viên, elite 35%; loại ngẫu nhiên nên hay vào tay người không cần
## -> kéo viên đó từ túi (prime_bag) ra đất cho đồng đội nhặt.
func _prime_drop(p: Vector2, big: float) -> void:
	var n := 0
	if big >= 2.4:
		n = party_size()
	elif big >= 1.4 and randf() < 0.35:
		n = 1
	for k in n:
		var at := p + Vector2.from_angle(randf() * TAU) * randf_range(0.8, 2.0)
		_host_spawn_prime(MenuBookData.ROLE_ORDER[randi() % 4], Vector3(at.x, 0, at.y), 0)


func _host_spawn_prime(role_key: String, at: Vector3, no_pick: int) -> void:
	_prime_seq += 1
	_spawn_prime.rpc(_prime_seq, role_key, at, no_pick)


@rpc("authority", "call_local", "reliable")
func _spawn_prime(id: int, role_key: String, at: Vector3, no_pick: int) -> void:
	# hình + hoạt ảnh nảy / nhấp nhô nằm trong scenes/fx/ground_drop.tscn
	var dr: GroundDrop = GROUND_DROP.instantiate()
	add_child(dr)
	dr.position = Vector3(at.x, 0.0, at.z)
	var ik := role_key.trim_prefix("ing:").get_slice("|", 0)
	var tex := LarderData.drop_icon(ik) if role_key.begins_with("ing:") else PrimeBagTex.tex(role_key)
	if role_key.ends_with("|fresh"):
		dr.setup(tex, Color(1.25, 1.2, 1.1), false, Color(1.0, 0.9, 0.35))   # tươi: sáng, viền vàng
		FX.sparkle(self, dr.position + Vector3.UP * 0.5, Color(1, 0.95, 0.6), 8, 0.5)
	elif role_key.ends_with("|bruised"):
		dr.setup(tex, Color(0.62, 0.55, 0.62), false, Color(0.45, 0.42, 0.5))   # dập: tối, viền xám
	else:
		dr.setup(tex)
	FX.sparks(self, dr.position + Vector3.UP * 0.4, Color(1, 0.85, 0.35), 12, 2.5, 0.4)
	# văng ra từ chỗ quái chết: trượt ngang một đoạn ngắn trong lúc nảy
	var slide := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.8
	# người vừa vứt không tự nhặt lại ngay
	_primes[id] = {"node": dr, "role": role_key, "t": 0.0, "no_pick": no_pick, "asked": false,
			"base": Vector3(at.x, 0.0, at.z), "slide": slide, "pull": 0.0}


func _update_primes(delta: float) -> void:
	if _primes.is_empty():
		return
	var lp := local_player()
	var me := multiplayer.get_unique_id()
	for id in _primes:
		var d: Dictionary = _primes[id]
		var dr: GroundDrop = d.node
		d.t += delta
		var can: bool = lp != null and not lp.get(&"dead") and not d.asked and not (d.no_pick == me and d.t < 2.5)
		var lp3: Vector3 = (lp as Node3D).global_position if lp else Vector3.ZERO
		var dist := Vector2(lp3.x - dr.position.x, lp3.z - dr.position.z).length()
		if can and d.t > 0.5 and (dist < PICKUP_MAGNET or d.pull > 0.0):
			# hút về người chơi, càng gần càng nhanh
			if d.pull <= 0.0:
				dr.pull()
			d.pull = minf(d.pull + delta * 30.0, 22.0)
			var to := Vector3(lp3.x, 0.0, lp3.z)
			dr.position = dr.position.move_toward(to, (4.0 + d.pull) * delta)
			if dr.position.distance_to(to) < 0.45:
				d.asked = true
				_claim_prime.rpc_id(1, id, me)
			continue
		# trượt ngang lúc mới rơi; độ cao do AnimationPlayer của GroundDrop
		var k := clampf(d.t / 0.45, 0.0, 1.0)
		dr.position = d.base + d.slide * (1.0 - pow(1.0 - k, 2.0))
		# không trượt vào tường / bụi rìa sân
		var lim: Vector2 = horde.arena_half - Vector2(0.5, 0.5)
		dr.position.x = clampf(dr.position.x, -lim.x, lim.x)
		dr.position.z = clampf(dr.position.z, -lim.y, lim.y)


@rpc("any_peer", "call_local", "reliable")
func _claim_prime(id: int, peer: int) -> void:
	if not multiplayer.is_server() or not _primes.has(id) or _primes[id].get("taken", false):
		return
	_primes[id]["taken"] = true
	_prime_taken.rpc(id, peer)


@rpc("authority", "call_local", "reliable")
func _prime_taken(id: int, peer: int) -> void:
	if not _primes.has(id):
		return
	var d: Dictionary = _primes[id]
	_primes.erase(id)
	var role_key: String = d.role
	var wp: Vector3 = (d.node as Node3D).position + Vector3.UP * 0.5
	FX.sparks(self, wp, Color(1, 0.85, 0.35), 16, 3.0, 0.4)
	(d.node as Node).queue_free()
	if peer != multiplayer.get_unique_id():
		return
	var cam0 := get_viewport().get_camera_3d()
	if role_key.begins_with("ing:"):
		# nguyên liệu có tên (LarderData) hoặc vị trần (đồng đội vứt ra từ túi) hoặc Sao
		var key := role_key.trim_prefix("ing:").get_slice("|", 0)
		var fl: String = LarderData.flavor(key)
		# tươi đáng 2 phần vị trong túi, dập 1 (tới bước Chảo Lửa sẽ thành món mạnh / yếu)
		GameState.add_pantry(fl, 2 if role_key.ends_with("|fresh") else 1)
		if menu and role_key.ends_with("|fresh") and fl != "":
			menu.add_fresh(fl)
		if LarderData.ING.has(key):
			GameState.bag_add(key)
		var fcol: Color = DishDB.FLAVORS[fl].color if DishDB.FLAVORS.has(fl) else Color(1, 0.9, 0.5)
		if key == "star":
			GameState.loot(Icons.ui("star"), "Star", 1, Color(1, 0.9, 0.5))
		elif LarderData.ING.has(key):
			GameState.loot(LarderData.icon(key), ("Fresh " if role_key.ends_with("|fresh") else "") + LarderData.ing_name(key), 1, fcol)
		# nạp Hứng Bếp; cùng vị với trường phái dụng cụ đang cầm thì gấp đôi
		var same: bool = fl == String(build.style.get("flavor", ""))
		_insp += ING_INSP * (2.0 if same else 1.0)
		_menu_gain(ING_INSP * 0.5)
		if _cook.visible:
			_cook.call(&"refresh")
		_prime_bag.pickup_fx("ing:" + fl, cam0.unproject_position(wp) if cam0 else Vector2.ZERO)
		_emote("happy", 0.8)
		return
	var lv0 := MenuBookData.menu_level(role_key)
	MenuBookData.add_prime(role_key, 1)
	var pd: Dictionary = MenuBookData.PRIMES.get(role_key, {})
	GameState.loot(MenuBookData.prime_tex(role_key), String(pd.get("name", role_key)), 1,
			DishDB.FLAVORS.get(String(pd.get("flavor", "")), {}).get("color", Color(1, 0.9, 0.5)))
	_on_build_changed()
	# không chữ: hình bay từ chỗ nhặt vào ô túi góc trái, ô nháy sáng (lên cấp menu: nháy vàng lâu hơn)
	var cam := get_viewport().get_camera_3d()
	var from := cam.unproject_position(wp) if cam else Vector2.ZERO
	var lv_up: bool = role_key == GameState.menu_role() and MenuBookData.menu_level(role_key) > lv0
	_prime_bag.pickup_fx(role_key, from, lv_up)
	_emote("happy", 2.0 if lv_up else 1.0)


## Kéo một viên ra khỏi túi: bớt trong túi rồi nhờ chủ phòng thả xuống đất.
func _on_prime_dropped(role_key: String, _at: Vector3) -> void:
	var lp := local_player()
	if lp == null or PrimeBagTex.count(role_key) <= 0:
		return
	var at: Vector3 = _prime_bag.ground_under_mouse((lp as Node3D).global_position)
	if role_key.begins_with("ing:"):
		GameState.add_pantry(role_key.trim_prefix("ing:"), -1)
	else:
		MenuBookData.add_prime(role_key, -1)
	_on_build_changed()
	_req_drop_prime.rpc_id(1, role_key, at, multiplayer.get_unique_id())


@rpc("any_peer", "call_local", "reliable")
func _req_drop_prime(role_key: String, at: Vector3, peer: int) -> void:
	if multiplayer.is_server() and (MenuBookData.PRIMES.has(role_key) or role_key.begins_with("ing:")):
		_host_spawn_prime(role_key, at, peer)


## Hạt giống: CHỦ PHÒNG quyết định rơi gì rồi gửi cho cả đội -> đi chung thưởng chung, ai cũng nhận đủ.
## Càng đông càng nhiều: tinh anh 30% (+15% mỗi người thêm), boss 3 hạt (+2 mỗi người thêm).
const KIND_FLAVOR := ["boom", "shock", "spicy", "umami"]


func _seed_drop(p: Vector2, kind: int, big: float) -> void:
	var extra := party_size() - 1
	var n := 0
	if big >= 2.4:
		n = 3 + extra * 2
	elif big >= 1.4 and randf() < minf(0.3 + 0.15 * extra, 0.9):
		n = 1
	if n == 0:
		return
	var fl := PackedStringArray()
	var zone: int = floor_run.zone if floor_run else -1
	for k in n:
		# hạt theo vùng: vị của nguyên liệu vùng/đĩa đang đánh (loài này 55%, còn lại theo tỉ lệ vùng)
		var ing := (PlateData.drop(zone, kind) if randf() < 0.55 else PlateData.drop(zone, kind, true)) if zone >= 0 				else (LarderData.kind_drop(kind, _seed_region()) if randf() < 0.55 else LarderData.roll(_seed_region()))
		var f: String = LarderData.flavor(ing)
		if not DishDB.FLAVORS.has(f):
			f = KIND_FLAVOR[kind % KIND_FLAVOR.size()]
		# phẩm hạt: boss 1 Premium, còn lại 25% Fine
		var q := 2 if (big >= 2.4 and k == 0) else (1 if randf() < 0.25 else 0)
		fl.append(GameState.seed_key(f, q))
	_give_seeds.rpc(p, fl)


func _seed_region() -> int:
	return WorldData.cur() if floor_run else 0


@rpc("authority", "call_local", "reliable")
func _give_seeds(p: Vector2, fl: PackedStringArray) -> void:
	for k in fl.size():
		GameState.add_seed(fl[k])
		var f: String = GameState.seed_flavor(fl[k])
		GameState.loot(Icons.flavor(f), DishDB.FLAVORS[f].name + " Seed", 1, DishDB.FLAVORS[f].color)
		if _orbs:
			_orbs.burst(Vector3(p.x, 0.0, p.y), 1, DishDB.FLAVORS[f].color, 0.12, 2.2, 0.8)
		var col: Color = DishDB.FLAVORS[f].color
	var icons: Array = []
	for f in fl:
		icons.append(Icons.flavor(GameState.seed_flavor(f)))
	GameState.say_icons(icons, "+%d" % fl.size(), Color(0.7, 1.0, 0.5))


## Nguyên liệu nấu ăn quái rơi xuống đất (ai đi qua nhặt, vứt ra cho bạn được): quái thường 5%,
## tinh anh 1 viên, boss 3 viên + 1 Sao. Vị theo loại quái (55%) hoặc ngẫu nhiên.
func _ing_drop(p: Vector2, kind: int, big: float, fresh := false) -> void:
	var keys: Array[String] = []
	# sơ chế (GDD v3): đúng cách -> nguyên liệu tươi (sáng, hay rơi hơn); sai -> dập. Tinh anh đúng cách: thêm 1 loại quý
	var q := "|fresh" if fresh else "|bruised"
	if z_prep_ok(big):
		if big >= 1.4:
			var z0: int = floor_run.zone if floor_run else -1
			var reg0 := WorldData.cur() if floor_run else 0
			var a := PlateData.drop(z0, kind) if z0 >= 0 else LarderData.kind_drop(kind, reg0)
			var b := PlateData.drop(z0, kind, true) if z0 >= 0 else LarderData.roll(reg0, true)
			keys.append("ing:" + a + q)
			keys.append("ing:" + b + q)
			if fresh:
				keys.append("ing:" + (PlateData.drop(z0, kind, true) if z0 >= 0 else LarderData.roll(reg0, true)) + q)
		elif randf() < (PrepData.FRESH_CHANCE if fresh else PrepData.BRUISED_CHANCE):
			var z1: int = floor_run.zone if floor_run else -1
			keys.append("ing:" + (PlateData.drop(z1, kind) if z1 >= 0 else LarderData.kind_drop(kind, WorldData.cur() if floor_run else 0)) + q)
		for key in keys:
			var at0 := p + Vector2.from_angle(randf() * TAU) * randf_range(0.5, 1.6)
			_host_spawn_prime(key, Vector3(at0.x, 0, at0.y), 0)
		return
	var reg := WorldData.cur() if floor_run else 0
	var z: int = floor_run.zone if floor_run else -1
	if z >= 0:
		# Đĩa Thế Giới: rơi theo vị của vùng
		if big >= 2.4:
			keys.append("ing:star")
			for k in 3:
				keys.append("ing:" + PlateData.drop(z, kind, true))
		elif big >= 1.4:
			keys.append("ing:" + PlateData.drop(z, kind))
			keys.append("ing:" + PlateData.drop(z, kind, true))
		elif randf() < 0.14:
			keys.append("ing:" + PlateData.drop(z, kind))
	elif big >= 2.4:
		keys.append("ing:star")
		for k in 3:
			keys.append("ing:" + LarderData.roll(reg))
	elif big >= 1.4:
		keys.append("ing:" + LarderData.kind_drop(kind, reg))   # tinh anh: chắc chắn nguyên liệu của loài
		keys.append("ing:" + LarderData.roll(reg, true))        # + vị hiếm của vùng
	elif randf() < 0.14:
		keys.append("ing:" + LarderData.kind_drop(kind, reg))   # quái thường: nguyên liệu của chính loài đó
	for key in keys:
		var at := p + Vector2.from_angle(randf() * TAU) * randf_range(0.5, 1.6)
		_host_spawn_prime(key, Vector3(at.x, 0, at.y), 0)


## Loài có cách sơ chế (không phải boss): rơi đồ tươi / dập theo nhát cuối
func z_prep_ok(big: float) -> bool:
	return big < 2.4


## Bấm C: chỉ nấu được khi phòng đã sạch quái
func _toggle_cook() -> void:
	if _cook.visible:
		_cook.call(&"close_panel")
		return
	if floor_run and floor_run.state == "fighting":
		GameState.say("Too hot! Clear the room first", Color(1, 0.6, 0.4))
		return
	_cook.call(&"open")


func _on_cooked(dish: Dictionary, plate: int) -> void:
	if not GameState.cook_from_pantry(dish, plate):
		return
	Sfx.play(&"pickup", -2.0)
	_on_dish_picked(dish, plate)
	_cook.call(&"refresh")


func _on_dish_picked(dish: Dictionary, plate: int) -> void:
	var lp := local_player()
	if lp:
		lp.set(&"_invuln", 1.0)
	var was_hp := GameState.max_hp
	build.eat(dish, plate)
	if GameState.max_hp > was_hp:
		GameState.heal(99)
	var pl: Dictionary = DishDB.PLATES[plate]
	GameState.say_icons([Icons.dish(dish.id)], "★".repeat(build.level_of(dish.id) + 1), pl.color)


## Trường phái của dụng cụ đang cầm vào build (chỉ máy của người chơi đó)
func _apply_style(p: Node) -> void:
	var ws = p.get(&"weapons")
	if ws == null or ws.is_empty():
		return
	build.set_style(GameState.active_style(ws[p.get(&"weapon_idx")]))
	build.set_element(String(Player.WEAPON_INFO.get(ws[p.get(&"weapon_idx")], {}).get("element", "")))
	_build_hud.call(&"set_weapons", ws, p.get(&"weapon_idx"))


func _on_build_changed() -> void:
	GameState.max_hp = 8 + GameState.building_level("kitchen") + int(build.stat("max_hp")) + StoryData.tea_hp()
	GameState.hp = mini(GameState.hp, GameState.max_hp)
	GameState.hp_changed.emit(GameState.hp, GameState.max_hp)
	var lp := local_player()
	if lp:
		lp.set(&"move_speed", BASE_SPEED * (1.0 + build.stat("speed") / 100.0))
	_build_hud.refresh(build)
	if _prime_bag:
		_prime_bag.refresh()


# ------------------------------------------------------------------ đòn đánh của quái
const BOLT_LEN := 8.0
const FAN_SPREAD := 0.38
const CONE_LEN := 3.3
const CONE_HALF := 0.55
const RING_IN := 1.3
const RING_OUT := 3.6
const SPORE_R := 1.6
const SPORE_LIFE := 3.2
## đám bào tử độc còn đọng trên đất (chủ phòng): [vị trí, giây còn lại, đếm nhịp]
var _spores: Array = []


static func _spore_spots(a: int, p: Vector2, d: Vector2) -> Array[Vector2]:
	var t := p + d
	var out: Array[Vector2] = [t]
	if a == HordeManager.Atk.SPORE3:
		var side := Vector2(-d.y, d.x).normalized() * 2.4
		out.append(t + side)
		out.append(t - side)
	return out


static func _fan_dirs(a: int, d: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = [d]
	if a == HordeManager.Atk.FAN:
		out.append(d.rotated(FAN_SPREAD))
		out.append(d.rotated(-FAN_SPREAD))
	return out


## Chủ phòng: quái bắt đầu gồng -> vẽ cảnh báo đỏ trên đất ở mọi máy; hết gồng -> ra đòn thật.
func _enemy_attacks() -> void:
	if horde.attack_events.is_empty():
		return
	for ev in horde.attack_events:
		var a: int = ev[0]
		var i: int = ev[1]
		var p: Vector2 = ev[2]
		var d: Vector2 = ev[3]
		var dur: float = HordeManager.ATK_WIND[a]
		if ev[4] == 0:
			match a:
				HordeManager.Atk.BOLT, HordeManager.Atk.FAN:
					for dd in _fan_dirs(a, d):
						_etele.rpc(FX.Tele.LINE, p, Vector2(BOLT_LEN, 0.7), dd, dur)
				HordeManager.Atk.BOMB:
					_etele.rpc(FX.Tele.CIRCLE, p, Vector2(3.4, 3.4), d, dur)
				HordeManager.Atk.ROLL:
					_etele.rpc(FX.Tele.LINE, p, Vector2(ROLL_LEN, 0.9), d, dur)
				HordeManager.Atk.SLAM:
					_etele.rpc(FX.Tele.CIRCLE, p, Vector2(6.0, 6.0), d, dur)
				HordeManager.Atk.TORNADO:
					var tr := HordeManager.TORNADO_R * 2.0
					_etele.rpc(FX.Tele.CIRCLE, p + d, Vector2(tr, tr), d, dur)
					_efx.rpc(&"tornado", p, p + d)
				HordeManager.Atk.CONE:
					_etele.rpc(FX.Tele.CONE, p, Vector2(CONE_LEN * 2.0, CONE_LEN * 2.0), d, dur, CONE_HALF)
				HordeManager.Atk.RING:
					_etele.rpc(FX.Tele.DONUT, p, Vector2(RING_OUT * 2.0, RING_OUT * 2.0), d, dur, RING_IN / RING_OUT)
				HordeManager.Atk.SPORE, HordeManager.Atk.SPORE3:
					for s in _spore_spots(a, p, d):
						_etele.rpc(FX.Tele.CIRCLE, s, Vector2(SPORE_R * 2.0, SPORE_R * 2.0), d, dur)
			continue
		var from := Vector3(p.x, 0, p.y)
		match a:
			HordeManager.Atk.BOLT, HordeManager.Atk.FAN:
				var dirs := _fan_dirs(a, d)
				_enemy_hurt(from, func(pp: Vector2) -> bool:
					for dd in dirs:
						var t := clampf((pp - p).dot(dd), 0.0, BOLT_LEN)
						if pp.distance_to(p + dd * t) < 0.75:
							return true
					return false)
				for dd in dirs:
					_efx.rpc(&"bolt", p, p + dd * BOLT_LEN)
			HordeManager.Atk.BOMB:
				_enemy_hurt(from, func(pp: Vector2) -> bool: return pp.distance_to(p) < 1.9)
				# nổ lan sang quái đứng cạnh: dụ anh đào vào giữa đám là một chiến thuật
				for j in horde.high:
					if j != i and horde.state[j] == 1 and horde.pos[j].distance_to(p) < 1.9:
						horde.hit_one(j, 30.0)
				var nd := horde.dmg_events.size()
				horde.hit_one(i, 99999.0)
				horde.dmg_events.resize(nd)  # tự nổ: không hiện số sát thương
				_efx.rpc(&"bomb", p, Vector2.ZERO)
			HordeManager.Atk.ROLL:
				# lăn hết vạch: ai đứng trên vạch thì trúng (quái tự lăn theo atk_dir trong HordeManager)
				_enemy_hurt(from, func(pp: Vector2) -> bool:
					var t := clampf((pp - p).dot(d), 0.0, ROLL_LEN)
					return pp.distance_to(p + d * t) < 0.8)
			HordeManager.Atk.TORNADO:
				var tp := p + d
				_enemy_hurt(Vector3(tp.x, 0, tp.y), func(pp: Vector2) -> bool: return pp.distance_to(tp) < HordeManager.TORNADO_R + 0.2)
				_efx.rpc(&"tornado_hit", tp, Vector2.ZERO)
			HordeManager.Atk.SLAM:
				_enemy_hurt(from, func(pp: Vector2) -> bool: return pp.distance_to(p) < 3.1)
				_efx.rpc(&"slam", p, Vector2.ZERO)
			HordeManager.Atk.CONE:
				_enemy_hurt(from, func(pp: Vector2) -> bool:
					var rel := pp - p
					return rel.length() < CONE_LEN + 0.3 and (rel.length() < 0.6 or absf(rel.angle_to(d)) < CONE_HALF + 0.08))
				_efx.rpc(&"flame", p, d)
			HordeManager.Atk.RING:
				_enemy_hurt(from, func(pp: Vector2) -> bool:
					var dd := pp.distance_to(p)
					return dd > RING_IN - 0.2 and dd < RING_OUT + 0.3)
				_efx.rpc(&"fire_ring", p, Vector2.ZERO)
			HordeManager.Atk.SPORE, HordeManager.Atk.SPORE3:
				for s in _spore_spots(a, p, d):
					_spores.append([s, SPORE_LIFE, 0.0])
					_efx.rpc(&"spore", s, Vector2(SPORE_R, SPORE_LIFE))
	horde.attack_events.clear()


## Chủ phòng: đứng trong đám bào tử thì cứ 0.9 giây mất 1 tim.
func _tick_spores(delta: float) -> void:
	var i := _spores.size() - 1
	while i >= 0:
		var sp: Array = _spores[i]
		sp[1] -= delta
		sp[2] -= delta
		if sp[2] <= 0.0:
			sp[2] = 0.9
			var c: Vector2 = sp[0]
			_enemy_hurt(Vector3(c.x, 0, c.y), func(pp: Vector2) -> bool: return pp.distance_to(c) < SPORE_R)
		if sp[1] <= 0.0:
			_spores.remove_at(i)
		i -= 1


func _enemy_hurt(from: Vector3, test: Callable) -> void:
	for pl in _players():
		if pl.get(&"dead"):
			continue
		if test.call(Vector2(pl.global_position.x, pl.global_position.z)):
			_on_contact(pl, from)


@rpc("authority", "call_local", "reliable")
func _etele(shape: int, at: Vector2, size: Vector2, dir: Vector2, dur: float, extra := -1.0) -> void:
	var inner := 0.0 if shape == FX.Tele.LINE else 0.45
	var half := 0.6
	if shape == FX.Tele.DONUT and extra >= 0.0:
		inner = extra
	elif shape == FX.Tele.CONE and extra >= 0.0:
		half = extra
	FX.telegraph(self, shape, Vector3(at.x, 0, at.y), size, dir, dur, inner, half)
	if shape == FX.Tele.CIRCLE:
		Sfx.play(&"tech_sizzle", -12.0, 1.4, 0.05, 0.4)


@rpc("authority", "call_local", "unreliable")
func _efx(kind: StringName, a: Vector2, b: Vector2) -> void:
	var pa := Vector3(a.x, 0, a.y)
	match kind:
		&"bolt":
			FX.lightning(self, pa + Vector3.UP * 0.6, Vector3(b.x, 0.3, b.y), 0.3, 1.0)
			Sfx.play(&"tech_fire", -8.0, 1.5, 0.08, 0.35)
		&"bomb":
			FX.explosion(self, pa, 1.9)
			GameState.shake(0.2)
		&"tornado":
			# sói tốc biến: bụi tung chỗ cũ, lốc trắng hình thành trên điểm đạp (cảnh tự chạy 1.3 s rồi cắm xuống)
			FX.play(self, "dust_kick", pa)
			FX.play(self, "wolf_tornado", Vector3(b.x, 0, b.y))
			Sfx.play(&"tech_fire", -10.0, 1.6, 0.1, 0.3)
		&"tornado_hit":
			FX.ground_impact(self, pa, HordeManager.TORNADO_R + 0.4, Color(0.95, 0.97, 1.0))
			FX.play(self, "dust_land", pa)
			Sfx.play(&"boom", -7.0, 1.3, 0.05, 0.5)
		&"slam":
			FX.ground_impact(self, pa, 3.0, Color(1.0, 0.3, 0.35))
			Sfx.play(&"boom", -6.0, 1.2, 0.05, 0.6)
		&"flame":
			# lửa phun theo hình nón: các chùm tia lửa dọc hai mép và giữa
			for k in 5:
				var ang := (float(k) / 4.0 - 0.5) * CONE_HALF * 1.8
				var dd := b.rotated(ang)
				for s: float in [0.35, 0.65, 0.95]:
					var q: Vector2 = a + dd * CONE_LEN * s
					FX.sparks(self, Vector3(q.x, 0.4, q.y), Color(1.0, 0.55 + s * 0.3, 0.15), 6, 2.5, 0.35)
			FX._flash_light(self, pa + Vector3(b.x, 0.6, b.y) * 1.5, Color(1.0, 0.5, 0.15), 6.0, 5.0, 0.3)
			Sfx.play(&"tech_fire", -6.0, 0.9, 0.08, 0.5)
		&"fire_ring":
			for k in 16:
				var dd := Vector2.RIGHT.rotated(TAU * k / 16.0)
				var q := a + dd * (RING_IN + RING_OUT) * 0.5
				FX.sparks(self, Vector3(q.x, 0.4, q.y), Color(1.0, 0.5, 0.12), 5, 2.0, 0.4)
			FX._flash_light(self, pa + Vector3.UP, Color(1.0, 0.45, 0.1), 8.0, 7.0, 0.35)
			Sfx.play(&"tech_fire", -4.0, 0.7, 0.05, 0.6)
			GameState.shake(0.2)
		&"spore":
			_spore_fx(a, b.x, b.y)


## Đám bào tử độc: vũng xanh sủi bọt, tự mờ dần rồi biến mất sau `life` giây.
func _spore_fx(o: Vector2, r: float, life: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 2.2, r * 2.2)
	mi.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = PUDDLE_SHADER
	mat.set_shader_parameter("seed", randf() * 50.0)
	mat.set_shader_parameter("liquid_color", Color(0.45, 0.85, 0.25))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(o.x, 0.03, o.y)
	var pos3 := Vector3(o.x, 0.3, o.y)
	FX.sparks(self, pos3, Color(0.7, 1.0, 0.4), 18, 2.5, 0.6)
	Sfx.play(&"pop", -8.0, 0.6, 0.08, 0.4)
	var tw := mi.create_tween()
	# bào tử bay lơ lửng định kỳ cho thấy vùng còn độc
	for k in int(life / 0.6):
		tw.tween_callback(func(): FX.sparks(self, pos3, Color(0.6, 1.0, 0.35), 4, 1.2, 0.7)).set_delay(0.6)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.4)
	tw.tween_callback(mi.queue_free)


## Quái cắn trúng một người chơi: báo cho máy sở hữu nhân vật đó.
func _on_contact(player: Node3D, from: Vector3) -> void:
	var pid: int = player.get(&"peer_id")
	if pid == multiplayer.get_unique_id():
		player.call(&"take_damage", 1, from)
	else:
		_send_later(func(): _hurt.rpc_id(pid, from))


@rpc("authority", "call_remote", "reliable")
func _hurt(from: Vector3) -> void:
	var p := local_player()
	if p:
		p.call(&"take_damage", 1, from)


# ------------------------------------------------------------------ UI
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_overlay = Label.new()
	_overlay.add_theme_font_size_override(&"font_size", UISkin.fs(12))
	_overlay.visible = "--debug-hud" in OS.get_cmdline_user_args()
	_overlay.add_theme_color_override(&"font_color", Color(0.7, 1, 0.7))
	_overlay.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_overlay.add_theme_constant_override(&"outline_size", 6)
	_overlay.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_overlay.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_overlay.offset_bottom = -6
	_overlay.offset_left = 12
	layer.add_child(_overlay)

	_lobby = CenterContainer.new()
	_lobby.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_lobby)
	var panel := PanelContainer.new()
	_lobby.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "HORDE CO-OP TEST"
	title.add_theme_font_size_override(&"font_size", UISkin.fs(28))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	for pair in [["Solo", solo], ["Host game", host]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(320, 44)
		b.pressed.connect(pair[1])
		v.add_child(b)
	_ip_edit = LineEdit.new()
	_ip_edit.text = "127.0.0.1"
	v.add_child(_ip_edit)
	var jb := Button.new()
	jb.text = "Join game"
	jb.custom_minimum_size = Vector2(320, 44)
	jb.pressed.connect(func(): join(_ip_edit.text))
	v.add_child(jb)


# =================================================================== VŨ KHÍ (Bình Lắc, Chảo Gang, Dao Phay)
## Nhân vật gọi khi dùng vũ khí. Chủ phòng tính luôn, máy khách gửi lên.
func weapon_action(kind: StringName, pos: Vector3, facing: Vector3, level: int) -> void:
	var o := Vector2(pos.x, pos.z)
	var f := Vector2(facing.x, facing.z)
	var pw := build.stat("power")
	if multiplayer.is_server():
		_weapon_hit(kind, o, f, level, pw)
	else:
		horde.predict_hit(o, f, 2.0)
		_send_later(func(): _req_weapon.rpc_id(1, kind, o, f, level, pw))


@rpc("any_peer", "call_remote", "reliable")
func _req_weapon(kind: StringName, o: Vector2, f: Vector2, level: int, pw: float) -> void:
	if multiplayer.is_server():
		_weapon_hit(kind, o, f, level, pw, multiplayer.get_remote_sender_id())


func _weapon_hit(kind: StringName, o: Vector2, f: Vector2, level: int, pw: float, peer := 1) -> void:
	horde.dmg_owner = peer
	var m := 1.0 + pw / 100.0
	if floor_run:
		floor_run.hit_trees(o, 2.2)
	var MAR := HordeManager.STATUS_MARINATE
	var TEN := HordeManager.STATUS_TENDER
	match kind:
		&"pan":
			horde.apply_hit(o, f, 2.1, 16.0 * m, 7.0, 0.0, 0.0, TEN)
			_react("pan", horde.last_hits.duplicate(), o, f, peer)
			_fx.rpc(&"pan", o, f)
		&"pan_slam":
			horde.apply_hit(o, Vector2.ZERO, 3.3, 45.0 * m, 9.0, 10.0, 0.0, TEN)
			_react("pan", horde.last_hits.duplicate(), o, f, peer)
			_ignite_near(o, 3.3)
		&"pan_guard":
			horde.apply_hit(o, Vector2.ZERO, 1.7, 4.0, 9.0, 0.0, 0.0, TEN)
			_fx.rpc(&"guard", o, Vector2.ZERO)
		&"bottle":
			var r: float = [1.4, 2.0, 2.7][clampi(level, 1, 3) - 1]
			var dmg: float = [10.0, 18.0, 30.0][clampi(level, 1, 3) - 1]
			horde.apply_hit(o, Vector2.ZERO, r, dmg * m, 1.5, 0.0, 0.0, MAR)
			_fx.rpc(&"splash", o, Vector2(r, 0))
			_add_puddle(o, r)
		# --- Đòn Đổi Tay: luôn kích nổ trạng thái hợp với dụng cụ vừa rút ra
		&"swap_pan":
			horde.apply_hit(o, Vector2.ZERO, 2.6, 28.0 * m, 8.0, 0.0, 0.0)
			var sp_ids := horde.last_hits.duplicate()
			_react("pan", sp_ids, o, f, peer)
			for i in sp_ids:
				horde.tender_t[i] = 1.0
			_ignite_near(o, 2.6)
			_fx.rpc(&"ring", o, Vector2(2.6, 0))
		&"swap_shaker":
			horde.apply_hit(o, Vector2.ZERO, 2.2, 14.0 * m, 2.0, 0.0, 0.0)
			var ss_ids := horde.last_hits.duplicate()
			_react("shaker", ss_ids, o, f, peer)
			for i in ss_ids:
				horde.marin_t[i] = 7.0
			_fx.rpc(&"splash", o, Vector2(2.2, 0))
			_add_puddle(o, 2.2)
		&"swap_cleaver":
			horde.apply_hit(o, Vector2.ZERO, 2.3, 22.0 * m, 4.0)
			var sc_ids := horde.last_hits.duplicate()
			_react("cleaver", sc_ids, o, f, peer)
			for i in sc_ids:
				horde.add_slice(i)
			_fx.rpc(&"ring", o, Vector2(2.3, 0))
		&"swap_spear":
			horde.apply_line(o - f * 0.6, f, 6.0, 0.6, 22.0 * m)
			var sk_ids := horde.last_hits.duplicate()
			_react("spear", sk_ids, o, f, peer)
			_skewer_add(peer, sk_ids, 8)
			_fx.rpc(&"skewer", o - f * 0.6, f)
		&"swap_ladle":
			horde.apply_hit(o, Vector2.ZERO, 2.4, 16.0 * m, 2.0)
			var sl_ids := horde.last_hits.duplicate()
			_react("ladle", sl_ids, o, f, peer)
			for i in sl_ids:
				horde.soak_t[i] = 6.0
			_add_puddle(o, 2.0, 1)
		&"swap_sushi":
			horde.apply_hit(o, Vector2.ZERO, 2.4, 24.0 * m, 3.0)
			var su_ids := horde.last_hits.duplicate()
			_react("sushi", su_ids, o, f, peer)
			for i in su_ids:
				horde.mark_t[i] = 6.0
			_fx.rpc(&"ring", o, Vector2(2.4, 0))
		# --- chiêu riêng của từng dụng cụ
		&"mince":
			# Dao Phay - Băm Nát: sức mạnh theo số nhát vừa băm, mỗi con +2 tầng Thái Lát
			horde.apply_hit(o, f, 2.5, (20.0 + 6.0 * level) * m, 6.0)
			var mi_ids := horde.last_hits.duplicate()
			_react("cleaver", mi_ids, o, f, peer)
			for i in mi_ids:
				horde.add_slice(i)
				horde.add_slice(i)
			_fx.rpc(&"ring", o, Vector2(2.5, 0))
		&"spear_throw":
			_spear_throw(peer, o, f, m)
		&"ladle_stir":
			_ladle_stir(peer, o, f, m)
		&"swap_rolling_pin":
			horde.apply_hit(o, Vector2.ZERO, 2.5, 24.0 * m, 3.0)
			var rp_ids := horde.last_hits.duplicate()
			_react("rolling_pin", rp_ids, o, f, peer)
			for i in rp_ids:
				horde.flat_t[i] = 5.0
			_fx.rpc(&"dough", o, Vector2(2.5, 0))
		&"swap_whisk":
			horde.pull_toward(o, 3.0, 7.0)
			horde.apply_hit(o, Vector2.ZERO, 2.4, 14.0 * m, 0.0)
			var wk_ids := horde.last_hits.duplicate()
			_react("whisk", wk_ids, o, f, peer)
			for i in wk_ids:
				horde.whip_t[i] = 2.0
			_fx.rpc(&"vortex", o, Vector2(1.0, 0))
		&"swap_blowtorch":
			horde.apply_hit(o, f, 3.0, 20.0 * m, 2.0, 14.0)
			var bt_ids := horde.last_hits.duplicate()
			_react("blowtorch", bt_ids, o, f, peer)
			for i in bt_ids:
				horde.car_t[i] = 6.0
			_ignite_near(o, 3.0)
			_fx.rpc(&"sweep", o, f)
		&"swap_pepper_mill":
			horde.apply_hit(o, Vector2.ZERO, 2.6, 10.0 * m, 1.0)
			var pm_ids := horde.last_hits.duplicate()
			_react("pepper_mill", pm_ids, o, f, peer)
			for i in pm_ids:
				horde.add_pepper(i, 2)
			_fx.rpc(&"pepper_cloud", o, Vector2(2.6, 0))
		# --- 4 dụng cụ giữ-chuột
		&"pin_roll":
			# cục bột lăn: hút quái quanh nó vào, va nhẹ
			var dr := level / 100.0
			horde.pull_toward(o, dr + 1.6, 5.0)
			horde.apply_hit(o, Vector2.ZERO, dr + 0.3, 4.0 * m, 0.0)
			_react("rolling_pin", horde.last_hits.duplicate(), o, f, peer)
		&"pin_bowl":
			horde.apply_line(o, f, 7.0, 0.7, 26.0 * m)
			var pb_ids := horde.last_hits.duplicate()
			_react("rolling_pin", pb_ids, o, f, peer)
			for i in pb_ids:
				horde.flat_t[i] = 5.0
			_fx.rpc(&"bowl", o, o + f * 7.0)
		&"whisk_spin":
			var wr := 1.4 + 0.5 * level
			horde.pull_toward(o, wr + 0.8, 3.0 + 1.5 * level)
			horde.apply_hit(o, Vector2.ZERO, wr, 3.0 * level * m, 0.0)
			var ws_ids := horde.last_hits.duplicate()
			_react("whisk", ws_ids, o, f, peer)
			if level >= 3:
				for i in ws_ids:
					horde.whip_t[i] = maxf(horde.whip_t[i], 0.6)
		&"whisk_trap":
			_vortices.append({"pos": o, "t": 4.0, "tick": 0.0})
			if _vortices.size() > 3:
				_vortices.pop_front()
			_fx.rpc(&"vortex", o, Vector2(4.0, 0))
		&"torch_beam":
			var heat := level / 100.0
			horde.apply_line(o, f, 4.5, 0.45, (4.0 + 4.0 * heat) * m, 8.0)
			var tb_ids := horde.last_hits.duplicate()
			_react("blowtorch", tb_ids, o, f, peer)
			for i in tb_ids:
				horde.car_t[i] = 6.0
			_ignite_near(o + f * 2.5, 1.5)
		&"torch_sweep":
			horde.apply_hit(o, f, 3.2, 18.0 * m, 2.0, 14.0)
			var ts_ids := horde.last_hits.duplicate()
			_react("blowtorch", ts_ids, o, f, peer)
			for i in ts_ids:
				horde.car_t[i] = 6.0
			_ignite_near(o + f * 1.5, 2.5)
			_fx.rpc(&"sweep", o, f)
		&"pepper":
			# mỗi hạt trúng con đầu tiên trên đường bay: sát thương nhỏ + 1 tầng Rắc Tiêu
			var hit_list := PackedInt32Array()
			for k in clampi(level, 1, 6):
				var dir := f.rotated(randf_range(-0.06, 0.06))
				var j := horde.first_in_line(o, dir, 7.0, 0.3)
				if j < 0:
					continue
				horde.hit_one(j, 5.0 * m)
				horde.add_pepper(j)
				if not hit_list.has(j):
					hit_list.append(j)
			_react("pepper_mill", hit_list, o, f, peer)
		&"pepper_cloud":
			var pc := 0
			for i in horde.high:
				if horde.state[i] == 1 and horde.pos[i].distance_squared_to(o) <= 2.6 * 2.6:
					horde.add_pepper(i, 3)
					pc += 1
			horde.apply_hit(o, Vector2.ZERO, 2.6, 6.0 * m, 0.0, 0.0, 0.3)
			_fx.rpc(&"pepper_cloud", o, Vector2(2.6, 0))
		&"sushi_dash":
			horde.apply_line(o, f, 5.5, 0.65, 30.0 * m)
			var sd_ids := horde.last_hits.duplicate()
			_react("sushi", sd_ids, o, f, peer)
			for i in sd_ids:
				horde.mark_t[i] = 6.0
			_fx.rpc(&"blade", o, o + f * 5.5)


## Món Chớp Nhoáng "Flambé Bùng": Chảo Gang đập trúng quái đang Ướp Rượu.
func _react_pan(ids: PackedInt32Array) -> int:
	var n := 0
	for i in ids:
		if horde.marin_t[i] <= 0.0:
			continue
		horde.marin_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 2.2, 40.0, 6.0, 12.0)
		_fx.rpc(&"flambe_burst", p, Vector2.ZERO)
		_ignite_near(p, 2.2)
		n += 1
		if n >= 12:
			break
	if n > 0:
		_say_all.rpc("FLAMBÉ BURST x%d!" % n, Color(1.0, 0.55, 0.2))
	return n


## Món Chớp Nhoáng "Gỏi Trộn": Dao Phay băm trúng quái đang Ướp Rượu, văng axit ăn mòn xung quanh.
func _react_cleaver(ids: PackedInt32Array) -> int:
	var n := 0
	for i in ids:
		if horde.marin_t[i] <= 0.0:
			continue
		horde.marin_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 1.6, 15.0, 2.0, 0.0, 0.35)
		_fx.rpc(&"acid", p, Vector2.ZERO)
		n += 1
		if n >= 10:
			break
	if n > 0:
		_say_all.rpc("TOSSED CEVICHE x%d!" % n, Color(0.7, 1.0, 0.4))
	return n


# ------------------------------------------------------------------ vũng rượu
func _add_puddle(o: Vector2, r: float, kind := 0) -> void:
	_puddle_id += 1
	# nước dùng/nước chanh (1): 6 giây, tối đa 3 vũng; rượu (0) / dầu ớt (2): 9 giây, tối đa 8 vũng
	_puddles.append({"id": _puddle_id, "pos": o, "r": r, "t": 6.0 if kind == 1 else 9.0,
			"burning": false, "tick": 0.0, "kind": kind})
	_puddle_fx.rpc(_puddle_id, o, r, 0, kind)
	var same: Array[Dictionary] = []
	for pd in _puddles:
		if pd.kind == kind:
			same.append(pd)
	if same.size() > (3 if kind == 1 else 8):
		var old: Dictionary = same[0]
		_puddles.erase(old)
		_puddle_fx.rpc(old.id, old.pos, old.r, 2)


## Lửa chạm vũng rượu: vũng bùng cháy, cháy lan sang các vũng chạm nhau.
func _ignite_near(o: Vector2, r: float) -> void:
	var queue: Array = [[o, r]]
	while not queue.is_empty():
		var src: Array = queue.pop_back()
		for pd in _puddles:
			if pd.burning or pd.kind == 1:
				continue
			if (pd.pos as Vector2).distance_to(src[0]) <= float(src[1]) + float(pd.r):
				pd.burning = true
				pd.t = minf(pd.t, 3.0)
				if "--inf-log" in OS.get_cmdline_user_args():
					print("IGNITE puddle ", pd.id, " kind ", pd.kind)
				_puddle_fx.rpc(pd.id, pd.pos, pd.r, 1)
				queue.append([pd.pos, pd.r])


func _tick_puddles(delta: float) -> void:
	var gone: Array[Dictionary] = []
	for pd in _puddles:
		pd.t -= delta
		if pd.kind == 1:
			# nước dùng: quái đứng trong vũng bị chậm và Ngấm Nước Dùng
			pd.tick -= delta
			if pd.tick <= 0.0:
				pd.tick = 0.3
				horde.affect_area(pd.pos, pd.r, 0.4, 6.0)
		elif not pd.burning:
			# quái đang cháy bước vào vũng dầu/rượu thì vũng bắt lửa
			pd.tick -= delta
			if pd.tick <= 0.0:
				pd.tick = 0.3
				var r2: float = pd.r * pd.r
				for i in horde.high:
					if horde.state[i] == 1 and horde.burn_t[i] > 0.0 and horde.pos[i].distance_squared_to(pd.pos) <= r2:
						_ignite_near(pd.pos, 0.1)
						break
		elif pd.burning:
			pd.tick -= delta
			if pd.tick <= 0.0:
				pd.tick = 0.35
				horde.apply_hit(pd.pos, Vector2.ZERO, pd.r, 7.0, 0.0, 10.0)
		if pd.t <= 0.0:
			gone.append(pd)
	for pd in gone:
		_puddles.erase(pd)
		_puddle_fx.rpc(pd.id, pd.pos, pd.r, 2)


## Vẽ vũng trên mọi máy. state: 0 tạo, 1 bắt lửa, 2 xoá.
@rpc("authority", "call_local", "reliable")
func _puddle_fx(id: int, o: Vector2, r: float, state: int, kind := 0) -> void:
	match state:
		0:
			var mi := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(r * 2.2, r * 2.2)
			mi.mesh = pm
			var mat := ShaderMaterial.new()
			mat.shader = PUDDLE_SHADER
			mat.set_shader_parameter("seed", randf() * 50.0)
			if kind == 1:
				mat.set_shader_parameter("liquid_color", Color(0.95, 0.62, 0.22))
				mi.set_meta(&"broth", r)
			elif kind == 2:
				mat.set_shader_parameter("liquid_color", Color(0.85, 0.3, 0.12))
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			mi.global_position = Vector3(o.x, 0.03, o.y)
			_puddle_nodes[id] = mi
		1:
			var mi: MeshInstance3D = _puddle_nodes.get(id)
			if mi == null:
				return
			var mat: ShaderMaterial = mi.material_override
			mi.create_tween().tween_method(func(v: float): mat.set_shader_parameter("burning", v), 0.0, 1.0, 0.2)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.5, 0.15)
			l.light_energy = 2.5
			l.omni_range = r * 2.5 + 1.0
			l.position.y = 0.6
			mi.add_child(l)
			FX.sparks(self, Vector3(o.x, 0.3, o.y), Color(1.0, 0.6, 0.2), 24, 3.0, 0.8)
		3:
			# nước dùng sôi lên (khuấy nồi / Cocktail Sôi)
			var mi: MeshInstance3D = _puddle_nodes.get(id)
			if mi == null:
				return
			var mat: ShaderMaterial = mi.material_override
			var tw := mi.create_tween()
			tw.tween_method(func(v: float): mat.set_shader_parameter("burning", v), 0.0, 0.55, 0.12)
			tw.tween_method(func(v: float): mat.set_shader_parameter("burning", v), 0.55, 0.0, 0.6)
			FX.sparks(self, Vector3(o.x, 0.3, o.y), Color(1.0, 0.95, 0.8), 20, 2.5, 0.8, true)
		2:
			var mi: MeshInstance3D = _puddle_nodes.get(id)
			_puddle_nodes.erase(id)
			if mi == null:
				return
			var mat: ShaderMaterial = mi.material_override
			var tw := mi.create_tween()
			tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.5)
			tw.tween_callback(mi.queue_free)


# ------------------------------------------------------------------ HUD vũ khí
func _build_weapon_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var v := VBoxContainer.new()
	# góc trên trái, ngay dưới khung máu: thông tin nhân vật gom một chỗ, góc dưới trái dành cho Túi
	# cạnh ô kim cương vũ khí (góc phải dưới), canh phải, để góc trái trên chỉ còn máu / dash / cấp
	v.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	v.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_right = -150
	v.offset_bottom = -34
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wp := PanelContainer.new()
	wp.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())   # HUD v3: không khung
	wp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(v)
	v.add_child(wp)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override(&"separation", 4)
	wp.add_child(wv)
	# HUD v4: tên vũ khí nằm giữa khay và thớt, cùng trục cột phải (build_hud)
	var slot := get_tree().get_first_node_in_group(&"weapon_slot")
	if slot:
		v.remove_child(wp)
		slot.add_child(wp)
		v.queue_free()
	_weapon_label = RichTextLabel.new()
	_weapon_label.bbcode_enabled = true
	_weapon_label.fit_content = true
	_weapon_label.scroll_active = false
	_weapon_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_weapon_label.custom_minimum_size.x = 240
	_weapon_label.add_theme_font_size_override(&"normal_font_size", UISkin.fs(20))
	_weapon_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	_weapon_label.add_theme_constant_override(&"outline_size", 6)
	wv.add_child(_weapon_label)
	_heat_bar = ProgressBar.new()
	_heat_bar.custom_minimum_size = Vector2(180, 15)
	# ô giữ chỗ cố định: thanh ẩn/hiện không làm khay phía trên nhảy lên xuống
	var hold := Control.new()
	hold.custom_minimum_size = Vector2(180, 15)
	hold.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heat_bar.show_percentage = false
	_heat_bar.add_theme_stylebox_override(&"fill", UISkin.bar_fill(Color(1.0, 0.45, 0.15)))
	_heat_bar.add_theme_stylebox_override(&"background", StyleBoxEmpty.new())   # rỗng thì không thấy vệt đen
	_heat_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold.add_child(_heat_bar)
	wv.add_child(hold)


func _update_weapon_hud() -> void:
	if _weapon_label == null:
		_build_weapon_hud()
	var lp := local_player()
	if lp == null or lp.get(&"weapons") == null:
		return
	var ws: Array = lp.weapons
	var info: Dictionary = lp.WEAPON_INFO
	var main: String = ws[lp.weapon_idx]
	_weapon_label.text = "[center]%s" % info[main].name   # phím phụ (Shift) nằm trên nhãn phím dưới thớt
	# HUD gọn: chỉ tên vũ khí + tên lối đánh (vàng kim, nhỏ); sơ chế / vị xem trong tooltip
	var sty := GameState.active_style(main)
	if not sty.is_empty():
		_weapon_label.text += "
[font_size=14][color=#feae34]%s[/color][/font_size]" % sty.name
	if main == "cleaver":
		_heat_bar.visible = lp.chop_hold > 0.05 or lp.chop_count > 0
		_heat_bar.value = (lp.anim_speed - 1.0) * 100.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(1.0, 0.4, 0.35)
	elif main == "spear":
		var n := 0
		for i in horde.high:
			if horde.state[i] == 1 and horde.skew_owner[i] != 0:
				n += 1
		_heat_bar.visible = n > 0
		_heat_bar.value = n / 8.0 * 100.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(1.0, 0.7, 0.35)
	elif main == "pan":
		_heat_bar.visible = true
		_heat_bar.value = lp.pan_heat
		_heat_bar.tooltip_text = "Pan heat"
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(1.0, 0.45, 0.15) if lp.pan_heat < 100.0 else Color(1.0, 0.95, 0.4)
	elif main == "rolling_pin":
		_heat_bar.visible = lp.tool_hold >= 0.0
		_heat_bar.value = (lp.dough_r - 0.35) / 0.75 * 100.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(0.95, 0.85, 0.6)
	elif main == "whisk":
		_heat_bar.visible = lp.tool_hold >= 0.0
		_heat_bar.value = lp.whisk_lv / 3.0 * 100.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(1.0, 0.8, 0.95)
	elif main == "blowtorch":
		_heat_bar.visible = lp.torch_heat > 0.5 or lp.torch_over > 0.0
		_heat_bar.value = lp.torch_heat
		var gold: bool = lp.torch_heat >= 55.0 and lp.torch_heat <= 90.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(0.5, 0.75, 1.0) if gold else Color(1.0, 0.45, 0.15)
	elif main == "pepper_mill":
		_heat_bar.visible = lp.mill_rpm > 0.02
		_heat_bar.value = lp.mill_rpm * 100.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(0.85, 0.35, 0.2)
	elif main == "shaker":
		_heat_bar.visible = lp.shake_t >= 0.0
		_heat_bar.value = lp.shake_level() / 3.0 * 100.0
		(_heat_bar.get_theme_stylebox(&"fill") as StyleBoxTexture).modulate_color = Color(0.75, 0.45, 1.0)
	else:
		_heat_bar.visible = false


# =================================================================== MÓN CHỚP NHOÁNG (12 món)
## Dụng cụ `perf` đánh trúng `ids`: kích nổ trạng thái do 2 dụng cụ khác để lại.
## Trả về số Món Chớp Nhoáng đã kích (mỗi món +5 khẩu phần trong Chuỗi Nấu).
func _react(perf: String, ids: PackedInt32Array, origin: Vector2, facing: Vector2, peer: int) -> int:
	if ids.is_empty():
		return 0
	var res: Array[int] = []
	match perf:
		"pan": res = [_react_pan(ids), _fd_tenderize_smash(ids), _fd_pancake_flip(ids)]
		"cleaver": res = [_react_cleaver(ids), _fd_kebab_chop(ids), _fd_brulee_crack(ids)]
		"spear": res = [_fd_rolled_kebab(ids, facing), _fd_hotpot_skewer(ids, origin, peer),
				_fd_cotton_candy(ids, peer)]
		"ladle": res = [_fd_shabu(ids), _fd_braise(ids)]
		"sushi": res = [_fd_fillet(ids), _fd_skewer_sashimi(ids), _fd_sneeze_slice(ids)]
		"shaker": res = [_fd_boiling(ids, origin), _fd_homing(ids, origin)]
		"rolling_pin": res = [_fd_fallen_souffle(ids), _fd_pressed_kebab(ids)]
		"whisk": res = [_fd_pepper_cyclone(ids, origin), _fd_bisque_foam(ids, origin)]
		"blowtorch": res = [_fd_firecracker_crepe(ids), _fd_blue_brulee(ids)]
		"pepper_mill": res = [_fd_peppered_brittle(ids), _fd_seeking_pepper(ids, origin)]
	var n := 0
	for r in res:
		if r > 0:
			n += 1
	return n


# ------------------------------------------------- 12 Món Chớp Nhoáng của 4 dụng cụ mới (mục 3C.9)
## Lấy tối đa cap con trong ids thoả điều kiện.
func _pick(ids: PackedInt32Array, cond: Callable, cap: int) -> Array[int]:
	var out: Array[int] = []
	for i in ids:
		if horde.state[i] == 1 and cond.call(i):
			out.append(i)
			if out.size() >= cap:
				break
	return out


## Soufflé Sập: Cán Bột đập quái đang Đánh Bông -> rơi bịch xuống, sóng chấn quanh nó.
func _fd_fallen_souffle(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.whip_t[i] > 0.0, 8)
	for i in sel:
		horde.whip_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 2.0, 45.0, 6.0)
		for j in horde.last_hits:
			horde.tender_t[j] = 1.0
		_fx.rpc(&"smash", p, Vector2.ZERO)
	if sel.size() > 0:
		_say_all.rpc("FALLEN SOUFFLÉ x%d!" % sel.size(), Color(1.0, 0.92, 0.7))
	return sel.size()


## Kebab Ép: Cán Bột cán lên xâu que -> cả xâu bị ép, mỗi con chịu đòn nặng.
func _fd_pressed_kebab(ids: PackedInt32Array) -> int:
	var owners := _skewer_owners(ids)
	var n := 0
	for o in owners:
		for i in _skewers[o]:
			if horde.state[i] == 1:
				horde.hit_one(i, 50.0)
				horde.flat_t[i] = 5.0
				_fx.rpc(&"dough", horde.pos[i], Vector2(0.9, 0))
				n += 1
	if n > 0:
		_say_all.rpc("PRESSED KEBAB x%d!" % n, Color(1.0, 0.8, 0.5))
	return n


## Lốc Tiêu: Phới Lồng xoáy trúng quái Rắc Tiêu -> lốc tiêu cuốn cả vùng, rắc tiêu sang mọi con.
func _fd_pepper_cyclone(ids: PackedInt32Array, origin: Vector2) -> int:
	var sel := _pick(ids, func(i): return horde.pep_n[i] >= 2 or horde.sneeze_t[i] > 0.0, 20)
	if sel.is_empty():
		return 0
	var stacks := 0
	for i in sel:
		stacks += horde.pep_n[i]
		horde.pep_n[i] = 0
	horde.pull_toward(origin, 4.0, 6.0)
	horde.apply_hit(origin, Vector2.ZERO, 3.2, 10.0 + 4.0 * stacks, 0.0)
	for j in horde.last_hits.duplicate():
		horde.add_pepper(j, 2)
	_fx.rpc(&"cyclone", origin, Vector2(3.2, 0))
	_say_all.rpc("PEPPER CYCLONE x%d!" % sel.size(), Color(0.9, 0.75, 0.55))
	return sel.size()


## Bọt Bisque: Phới Lồng đánh quái Ngấm Nước Dùng -> nước dùng nở thành bọt, cả đám bay lơ lửng.
func _fd_bisque_foam(ids: PackedInt32Array, origin: Vector2) -> int:
	var sel := _pick(ids, func(i): return horde.soak_t[i] > 0.0, 20)
	if sel.is_empty():
		return 0
	for i in sel:
		horde.soak_t[i] = 0.0
	horde.apply_hit(origin, Vector2.ZERO, 3.0, 14.0, 0.0, 0.0, 0.5)
	for j in horde.last_hits:
		horde.whip_t[j] = 3.0
	_add_puddle(origin, 2.0, 1)
	_fx.rpc(&"foam", origin, Vector2(3.0, 0))
	_say_all.rpc("BISQUE FOAM x%d!" % sel.size(), Color(1.0, 0.85, 0.75))
	return sel.size()


## Bánh Crêpe Pháo: Đèn Khò khò quái Cán Dẹt -> quái nổ lép bép 3 lần liên tiếp.
func _fd_firecracker_crepe(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.flat_t[i] > 0.0, 8)
	var pts: Array[Vector2] = []
	for i in sel:
		horde.flat_t[i] = 0.0
		pts.append(horde.pos[i])
	for k in 3:
		get_tree().create_timer(0.15 * k).timeout.connect(func():
			for p in pts:
				horde.apply_hit(p, Vector2.ZERO, 1.4, 18.0, 3.0, 8.0)
				_fx.rpc(&"boom", p, Vector2.ZERO))
	if sel.size() > 0:
		_say_all.rpc("FIRECRACKER CRÊPE x%d!" % sel.size(), Color(1.0, 0.5, 0.3))
	return sel.size()


## Brûlée Lửa Xanh: Đèn Khò khò quái Ướp Rượu -> rượu bắt lửa xanh, thành vỏ đường cháy.
func _fd_blue_brulee(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.marin_t[i] > 0.0, 10)
	for i in sel:
		horde.marin_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 2.0, 32.0, 2.0, 20.0)
		for j in horde.last_hits:
			horde.car_t[j] = 6.0
		_fx.rpc(&"bluefire", p, Vector2.ZERO)
	if sel.size() > 0:
		_say_all.rpc("BLUE FLAME BRÛLÉE x%d!" % sel.size(), Color(0.55, 0.75, 1.0))
	return sel.size()


## Kẹo Tiêu Giòn: Cối Xay Tiêu bắn vỡ vỏ đường Cháy Cạnh -> mảnh kẹo tẩm tiêu văng khắp nơi.
func _fd_peppered_brittle(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.car_t[i] > 0.0, 8)
	for i in sel:
		horde.car_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 1.9, 30.0, 4.0)
		for j in horde.last_hits.duplicate():
			horde.add_pepper(j, 2)
		_fx.rpc(&"shatter", p, Vector2.ZERO)
	if sel.size() > 0:
		_say_all.rpc("PEPPERED BRITTLE x%d!" % sel.size(), Color(1.0, 0.75, 0.35))
	return sel.size()


## Tiêu Tầm Thớ: hạt tiêu trúng quái Đánh Dấu -> mọi con bị đánh dấu gần đó trúng một loạt tiêu.
func _fd_seeking_pepper(ids: PackedInt32Array, origin: Vector2) -> int:
	var any := false
	for i in ids:
		if horde.mark_t[i] > 0.0:
			any = true
			break
	if not any:
		return 0
	var n := 0
	for i in horde.high:
		if n >= 8:
			break
		if horde.state[i] == 1 and horde.mark_t[i] > 0.0 and horde.pos[i].distance_to(origin) < 9.0:
			horde.mark_t[i] = 0.0
			horde.hit_one(i, 28.0)
			horde.add_pepper(i, 2)
			_fx.rpc(&"pepper_hit", origin, horde.pos[i])
			n += 1
	if n > 0:
		_say_all.rpc("SEEKING PEPPER x%d!" % n, Color(0.9, 1.0, 0.6))
	return n


## Lật Bánh Kếp: Chảo Gang hất quái Cán Dẹt -> lật tung lên trời, rơi xuống choáng.
func _fd_pancake_flip(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.flat_t[i] > 0.0, 12)
	for i in sel:
		horde.flat_t[i] = 0.0
		horde.hit_one(i, 40.0)
		horde.whip_t[i] = 1.0
		horde.tender_t[i] = 1.5
	if sel.size() > 0:
		_fx.rpc(&"toss", horde.pos[sel[0]], Vector2.ZERO)
		_say_all.rpc("PANCAKE FLIP x%d!" % sel.size(), Color(1.0, 0.85, 0.5))
	return sel.size()


## Xiên Kẹo Bông: Xiên Nướng đâm quái đang Đánh Bông -> xâu được cả chùm (tối đa 12).
func _fd_cotton_candy(ids: PackedInt32Array, peer: int) -> int:
	var sel := _pick(ids, func(i): return horde.whip_t[i] > 0.0, 12)
	if sel.is_empty():
		return 0
	var arr := PackedInt32Array()
	for i in sel:
		horde.whip_t[i] = 0.0
		horde.hit_one(i, 20.0)
		arr.append(i)
	_skewer_add(peer, arr, 12)
	_say_all.rpc("COTTON CANDY SKEWER x%d!" % sel.size(), Color(1.0, 0.7, 0.9))
	return sel.size()


## Nhát Hắt Xì: Dao Sushi thái quái đang hắt xì / đầy tiêu -> sát thương x2.2.
func _fd_sneeze_slice(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.sneeze_t[i] > 0.0 or horde.pep_n[i] >= 3, 12)
	for i in sel:
		horde.hit_one(i, 45.0)
		horde.pep_n[i] = 0
	if sel.size() > 0:
		_fx.rpc(&"fresh", horde.pos[sel[0]], Vector2.ZERO)
		_say_all.rpc("SNEEZE SLICE x%d!" % sel.size(), Color(0.8, 1.0, 1.0))
	return sel.size()


## Nứt Brûlée: Dao Phay chặt vỡ vỏ đường -> mảnh đường sắc bắn ra, làm chậm cả vùng.
func _fd_brulee_crack(ids: PackedInt32Array) -> int:
	var sel := _pick(ids, func(i): return horde.car_t[i] > 0.0, 8)
	for i in sel:
		horde.car_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 2.2, 40.0, 5.0, 0.0, 0.5)
		_fx.rpc(&"shatter", p, Vector2.ZERO)
	if sel.size() > 0:
		_say_all.rpc("BRÛLÉE CRACK x%d!" % sel.size(), Color(1.0, 0.7, 0.3))
	return sel.size()


## Lốc kem đứng yên: hút quái vào giữa, giữ chúng lơ lửng.
func _tick_vortices(delta: float) -> void:
	for v in _vortices:
		v.t -= delta
		v.tick -= delta
		if v.tick <= 0.0:
			v.tick = 0.4
			horde.pull_toward(v.pos, 3.2, 6.0)
			horde.apply_hit(v.pos, Vector2.ZERO, 1.3, 3.0, 0.0)
			for j in horde.last_hits:
				horde.whip_t[j] = maxf(horde.whip_t[j], 0.8)
	_vortices = _vortices.filter(func(v): return v.t > 0.0)


## Hiệu ứng dây chuyền do horde tự xử lý (vỡ vỏ đường, quái dẹt va nhau, hắt xì) -> vẽ cho mọi máy.
func _horde_fx_events() -> void:
	if horde.fx_events.is_empty():
		return
	var names := [&"shatter", &"bump", &"sneeze"]
	for e in horde.fx_events.slice(0, 6):
		_fx.rpc(names[e[0]], e[1], Vector2.ZERO)
	horde.fx_events.clear()


## Số sát thương bay + hiệu ứng quái chết (nổ hạt màu theo loại quái, con to nổ to hơn).
## Chủ phòng có dữ liệu đòn trúng: tự hiện, rồi gửi gói gọn (tối đa 40 đòn + 6 con chết / khung hình)
## cho người vào phòng qua _hit_batch để ai cũng thấy.
func _drain_hit_events() -> void:
	if horde == null:
		return
	var mp := multiplayer.multiplayer_peer
	var online := mp != null and not (mp is OfflineMultiplayerPeer) \
			and mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED \
			and multiplayer.is_server() and not multiplayer.get_peers().is_empty()
	var me := multiplayer.get_unique_id() if mp != null and mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED else 1
	var hp_pos := PackedVector2Array()
	var hp_dmg := PackedFloat32Array()
	var hp_own := PackedInt32Array()
	var hp_kind := PackedByteArray()
	if not horde.dmg_events.is_empty():
		var ev: Array = horde.dmg_events
		_dmg_ui.feed(ev, me)   # user 2026-12-06: giữ số sát thương + TOTAL DMG cho mọi đòn
		_hit_sounds(ev)
		if online:
			var k := mini(ev.size(), 40)
			var step := float(ev.size()) / k
			var tot := 0.0
			var picked := 0.0
			for e in ev:
				tot += float(e[1])
			for j in k:
				var e: Array = ev[int(j * step)]
				hp_pos.append(e[0])
				hp_dmg.append(float(e[1]))
				hp_own.append(int(e[2]))
				hp_kind.append((int(e[3]) if e.size() > 3 else 0) | (128 if e.size() > 4 and e[4] else 0))  # bit 7 = chí mạng
				picked += float(e[1])
			if picked > 0.0 and tot > picked:
				var sc := tot / picked  # lấy mẫu nhưng giữ nguyên tổng sát thương
				for j in hp_dmg.size():
					hp_dmg[j] *= sc
		horde.dmg_events.clear()
	var d_pos := PackedVector2Array()
	var d_meta := PackedFloat32Array()
	for e in horde.death_events:
		if d_pos.size() >= 6:
			break
		d_pos.append(e[0])
		# +4096 = kết liễu đúng cách (rơi đồ tươi)
		d_meta.append(float(int(e[1])) * 16.0 + clampf(float(e[2]), 0.0, 15.0) + (4096.0 if e.size() > 3 and e[3] else 0.0))
	horde.death_events.clear()
	for j in d_pos.size():
		var dm := fmod(d_meta[j], 4096.0)
		_death_fx(d_pos[j], int(dm / 16.0), fmod(dm, 16.0), d_meta[j] >= 4096.0)
	if not horde.prep_events.is_empty():
		var cp := PackedVector2Array()
		var ck := PackedStringArray()
		var cn := PackedByteArray()
		for e in horde.prep_events.slice(0, 4):
			cp.append(e[0])
			ck.append(e[1])
			cn.append(int(e[2]))
		horde.prep_events.clear()
		_prep_cues.rpc(cp, ck, cn)
	if online and (hp_pos.size() > 0 or d_pos.size() > 0):
		_hit_batch.rpc(hp_pos, hp_dmg, hp_own, d_pos, d_meta, hp_kind)


## Người vào phòng: nhận gói đòn trúng / quái chết từ chủ phòng
@rpc("authority", "call_remote", "unreliable")
func _hit_batch(hp_pos: PackedVector2Array, hp_dmg: PackedFloat32Array, hp_own: PackedInt32Array, d_pos: PackedVector2Array, d_meta: PackedFloat32Array, hp_kind := PackedByteArray()) -> void:
	if _dmg_ui == null:
		return
	var ev: Array = []
	for j in mini(hp_pos.size(), mini(hp_dmg.size(), hp_own.size())):
		var hk: int = hp_kind[j] if j < hp_kind.size() else 0
		ev.append([hp_pos[j], hp_dmg[j], hp_own[j], hk & 127, hk >= 128])
	_dmg_ui.feed(ev, multiplayer.get_unique_id())
	_hit_sounds(ev)
	for j in mini(d_pos.size(), d_meta.size()):
		var dm := fmod(d_meta[j], 4096.0)
		_death_fx(d_pos[j], int(dm / 16.0), fmod(dm, 16.0), d_meta[j] >= 4096.0)


## Tiếng chém theo chất liệu quái (hoa quả nhũn nước, rau củ giòn, thịt, gỗ...): mỗi chất liệu
## trong frame này phát một tiếng, càng nhiều con trúng càng to (Sfx tự chặn spam).
func _hit_sounds(ev: Array) -> void:
	var count := {}
	var n_fx := 0
	var heavy := false
	for e in ev:
		if n_fx < 6:
			# mỗi con trúng đòn (tối đa 6 con/frame): tia lửa + nước/mảnh theo chất liệu
			var kk: int = int(e[3]) if e.size() > 3 else 0
			var pm: Vector2 = e[0]
			FX.material_hit(self, Vector3(pm.x, 0.7, pm.y), HordeManager.skin(kk % HordeManager.TYPES.size()).get("mat", "fruit"), float(e[1]) >= 40.0)
			n_fx += 1
		var k: int = int(e[3]) if e.size() > 3 else 0
		var mat: String = HordeManager.skin(k % HordeManager.TYPES.size()).get("mat", "fruit")
		count[mat] = int(count.get(mat, 0)) + 1
		heavy = heavy or float(e[1]) >= 40.0
	# chuỗi trúng liên tục (< 0.6s giữa các lần): cao độ tăng dần, đã tay hơn; ngắt chuỗi thì về lại
	var now := Time.get_ticks_msec()
	_combo_hits = _combo_hits + 1 if now - _combo_ms < 600 else 0
	_combo_ms = now
	var cp := 1.0 + minf(_combo_hits, 12) * 0.025
	for mat in count:
		Sfx.play(StringName("hit_" + mat), -6.0 + minf(count[mat], 6.0), cp, 0.08, 0.45)
	if heavy:
		Sfx.play(&"thud", -5.0, 1.0, 0.06, 0.4)
	if _combo_hits > 0 and _combo_hits % 8 == 0:
		Sfx.play(&"pop", -8.0, 1.3 + minf(_combo_hits, 32) * 0.01)


var _combo_hits := 0
var _auto_t := 0.0
var _auto_step := 0


## Thử cảm giác đánh (--auto-swing): tự chém con gần nhất mỗi 0.3s, crit cao để xem hiệu ứng
func _auto_swing(delta: float) -> void:
	if "--inf-test" in OS.get_cmdline_user_args():
		_inf_test(delta)
	if not "--auto-swing" in OS.get_cmdline_user_args():
		return
	_auto_t -= delta
	var lp := local_player()
	if lp == null or _auto_t > 0.0:
		return
	_auto_t = 0.3
	var o := Vector2(lp.global_position.x, lp.global_position.z)
	var n := horde.nearest_alive(o, 1, 6.0, PackedInt32Array())
	if n.is_empty() or horde.pos[n[0]].distance_to(o) > 2.0:
		# bot thử: không có con nào trong tầm chém thì bước tới con gần nhất (để dọn hết đợt, xem khu mở khe)
		var far := horde.nearest_alive(o, 1, 60.0, PackedInt32Array())
		if not far.is_empty() and horde.pos[far[0]].distance_to(o) > 2.0:
			var to := (horde.pos[far[0]] - o).normalized() * 1.6
			lp.global_position += Vector3(to.x, 0, to.y)
			lp.set(&"net_pos", lp.global_position)
		elif far.is_empty() and floor_run:
			# không còn quái: đi chặt cây gần nhất (khu "chặt hết cây")
			var best := Vector2.INF
			for tr in floor_run.get(&"_trees"):
				if tr.alive and tr.pos.distance_to(o) < best.distance_to(o):
					best = tr.pos
			if best != Vector2.INF:
				if best.distance_to(o) > 1.8:
					var to2 := (best - o).normalized() * 1.6
					lp.global_position += Vector3(to2.x, 0, to2.y)
					lp.set(&"net_pos", lp.global_position)
				else:
					var f2 := (best - o).normalized()
					lp.set(&"facing", Vector3(f2.x, 0, f2.y))
					request_hit(o, f2, 2.2, 25.0, 4.0, 0)
		return
	var f := (horde.pos[n[0]] - o).normalized()
	lp.set(&"facing", Vector3(f.x, 0, f.y))
	if "--auto-prep" in OS.get_cmdline_user_args():
		# bot thử sơ chế: cầm dụng cụ đúng cách với con đang đánh (vỏ trước), không có thì giữ nguyên
		var weak: String = HordeManager.TYPES[horde.kind[n[0]]].get("prep", "")
		var need := PrepData.shell_prep(weak) if horde.shell[n[0]] > 0 else weak
		var ws: Array = lp.get(&"weapons")
		var wi: int = lp.get(&"weapon_idx")
		if need != "" and PrepData.of_tool(ws[wi]) != need and PrepData.of_tool(ws[1 - wi]) == need:
			lp.call(&"_swap_weapon")
	_auto_step = (_auto_step + 1) % 4
	request_hit(o, f, 2.2, 25.0, 4.0, _auto_step)
var _combo_ms := 0
var _inf_t := 0.0


## Thử Tẩm (--inf-test --inf-log): chủ phòng tự gọi _apply_hit vào con gần nhất mỗi 0.25s (không qua chém/khựng)
func _inf_test(delta: float) -> void:
	_inf_t -= delta
	var lp := local_player()
	if lp == null or _inf_t > 0.0:
		return
	_inf_t = 0.25
	var o := Vector2(lp.global_position.x, lp.global_position.z)
	var n := horde.nearest_alive(o, 1, 8.0, PackedInt32Array())
	if n.is_empty():
		return
	var f := (horde.pos[n[0]] - o).normalized()
	_apply_hit(o, f, 2.5, 6.0, 0.5, _mods(0))


# ================================================================== THỰC ĐƠN (GDD v3 mục 4)
func _menu_setup() -> void:
	var ids: Array = GameState.menu_start.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu="):
			ids = Array(a.trim_prefix("--menu=").split(","))
	if ids.is_empty():
		ids = ["acid_lime", "dragon_chili", "blast_cherry", "abyss_salt", "hail_candy"]
	menu = ChefMenu.new(ids)
	build.menu = menu
	menu.changed.connect(build.recompute)
	menu.served.connect(_on_served)
	_menu_ui = MenuUI.new()
	add_child(_menu_ui)
	_menu_ui.bind(menu)
	_menu_ui.closed.connect(func():
		if multiplayer.get_peers().is_empty():
			get_tree().paused = false)
	# lửa trại: nhặt 1 món mới mang về kho món ở làng (thực đơn chỉ sắp ở làng, giữa trận không đổi)
	_menu_ui.picked.connect(func(id: String): GameState.add_menu_dish(id))
	floor_run.zone_entered.connect(func(t: String):
		if t == "camp":
			_open_camp_pick()
			if multiplayer.get_peers().is_empty():
				get_tree().paused = true)
	if "--menu-edit" in OS.get_cmdline_user_args():
		_open_camp_pick()
	build.recompute()


func _open_camp_pick() -> void:
	var have := GameState.menu_pantry()
	var offer := ChefMenu.roll_offer(WorldData.cur(), have)
	_menu_ui.open_pick(offer, "Campfire  ·  a new dish")


## Lên món trên máy mình: màn bùng tính ở chủ phòng, mọi máy thấy VFX
func _on_served(ev: Dictionary) -> void:
	if "--menu-log" in OS.get_cmdline_user_args():
		print("SERVE ", ev)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu-cap="):
			# kiểm thử: chụp màn hình 0.3s sau khi lên món
			var path := a.trim_prefix("--menu-cap=") % [int(ev.i), Time.get_ticks_msec()]
			get_tree().create_timer(0.3).timeout.connect(func():
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path))
	var lp := local_player()
	if lp == null:
		return
	var p3: Vector3 = (lp as Node3D).global_position
	var o := Vector2(p3.x, p3.z)
	var fc: Vector3 = lp.get(&"facing") if lp.get(&"facing") != null else Vector3.BACK
	ev["dir"] = Vector2(fc.x, fc.z)   # Lốc Xoáy bay theo hướng chém
	var dname := LarderData.ing_name(String(menu.dishes[int(ev.i)]))
	FX.damage_number(self, p3 + Vector3.UP * 2.2, ("GOLDEN " if ev.gold else "") + dname + "!",
			UISkin.GOLD if ev.gold else DishDB.FLAVORS[ev.flavor].color, true)
	if multiplayer.is_server():
		_serve_burst(o, ev, multiplayer.get_unique_id())
	else:
		_req_serve.rpc_id(1, o, ev)


@rpc("any_peer", "call_remote", "reliable")
func _req_serve(o: Vector2, ev: Dictionary) -> void:
	if multiplayer.is_server():
		_serve_burst(o, ev, multiplayer.get_remote_sender_id())


const FEAST_WINDOW := 2.0
const FEAST_RANGE := 6.0
## Lần lên món gần nhất của mỗi người (chủ phòng): peer -> [thời gian, vị trí, vị]
var _last_serve := {}


## Chủ phòng: màn bùng theo vị + luật ghép. Hai người lên món trong 2 giây, đứng gần nhau = Món Tiệc.
func _serve_burst(o: Vector2, ev: Dictionary, peer: int) -> void:
	var f: String = ev.flavor
	var pw: float = ev.power
	var now := Time.get_ticks_msec() / 1000.0
	for q in _last_serve:
		var ls: Array = _last_serve[q]
		if q != peer and now - float(ls[0]) <= FEAST_WINDOW and o.distance_to(ls[1]) <= FEAST_RANGE:
			_last_serve.erase(q)
			_feast((o + (ls[1] as Vector2)) * 0.5, f, String(ls[2]), pw)
			break
	_last_serve[peer] = [now, o, f]
	if "--feast-test" in OS.get_cmdline_user_args() and peer == multiplayer.get_unique_id():
		# kiểm thử: đồng đội giả lên món Nổ ngay cạnh, 0.6s sau
		get_tree().create_timer(0.6).timeout.connect(func():
			_serve_burst(o + Vector2(1.5, 0), {"i": 0, "flavor": "boom", "power": 1.0, "gold": false,
					"role": "main", "whirl": 0, "main": ""}, 999))
	var gold: bool = ev.gold
	# món quyết định vai trò (ChefMenu.ROLE), vị quyết định hệ
	match String(ev.get("role", "main")):
		"buff":
			_burst_once(o, f, pw * 0.5, gold, 0.8)
		"debuff":
			_burst_once(o, f, pw * 0.4, gold, 0.9)
			_soup(o, f, pw, 0)
		"main":
			_burst_once(o, f, pw * 1.8, gold, 1.3)
		"side":
			_burst_once(o, f, pw * 0.5, gold, 0.8)
			var mf := String(ev.get("main", ""))
			if mf != "":
				for j in horde.nearest_alive(o, 3, 10.0, PackedInt32Array()):
					var tp: Vector2 = horde.pos[j]
					_fx.rpc(&"zap", o, tp)
					_burst_once(tp, mf, pw * 0.7, false, 0.6)
		"dessert":
			_burst_once(o, f, pw * 0.5, gold, 0.8)
			_heal_all.rpc(2 if f == "sweet" or gold else 1)
	var lvl := int(ev.get("whirl", 0))
	if lvl > 0:
		var d: Vector2 = ev.get("dir", Vector2.DOWN)
		_whirl_fx.rpc(o, d if d.length() > 0.1 else Vector2.DOWN, f, pw, lvl)


## Canh: vũng debuff đọng lại 2s (5 nhịp x 0.4s) quanh chỗ lên món
func _soup(o: Vector2, f: String, pw: float, k: int) -> void:
	if k >= 5 or not is_inside_tree():
		return
	var r := 3.2
	horde.apply_hit(o, Vector2.ZERO, r, (8.0 if f == "boom" else 4.0) * pw, 0.0,
			10.0 * pw if f == "spicy" else 0.0, 0.8 if f == "sour" else 0.0,
			HordeManager.STATUS_MARK if f == "umami" else 0)
	match f:
		"sweet":
			for j in horde.last_hits:
				horde.frozen_t[j] = maxf(horde.frozen_t[j], 1.0)
		"shock":
			for j in horde.last_hits:
				horde.frozen_t[j] = maxf(horde.frozen_t[j], 0.4)
			for j in horde.nearest_alive(o, 1, r, PackedInt32Array()):
				_fx.rpc(&"zap", o, horde.pos[j])
		"boom":
			_booms(horde.last_kills.duplicate(), 40.0, 20.0 * pw, 1)
	get_tree().create_timer(0.4).timeout.connect(_soup.bind(o, f, pw, k + 1))


## Lốc Xoáy: chạy thẳng theo hướng chém, chạm tường arena thì nảy lại như bi-a.
## Mọi máy mô phỏng đường đi giống nhau (để di chuyển hiệu ứng); chủ phòng tính sát thương:
## 10 nhịp x 0.25s hút quái quanh lốc, đánh nhẹ theo vị, nhịp cuối hất văng ra.
const WHIRL_TICKS := 10
const WHIRL_SPEED := 4.5
## vệt hiệu ứng lốc để lại dọc đường (mỗi 0.25s) theo vị
const WHIRL_TRAIL := {"spicy": "flavor_spicy", "boom": "flavor_boom", "shock": "zap_hit",
		"sweet": "ice_freeze", "sour": "flavor_sour", "umami": "flavor_umami"}
var _whirls: Array = []


func _tick_whirls(delta: float) -> void:
	for w: Dictionary in _whirls.duplicate():
		w["t"] += delta
		var p: Vector2 = w["p"] + w["v"] * delta
		var h: Vector2 = horde.arena_half - Vector2(1.2, 1.2)
		var v: Vector2 = w["v"]
		if absf(p.x) > h.x:
			v.x = -v.x
			p.x = clampf(p.x, -h.x, h.x)
			Sfx.play(&"crit", -10.0, 1.3)
		if absf(p.y) > h.y:
			v.y = -v.y
			p.y = clampf(p.y, -h.y, h.y)
			Sfx.play(&"crit", -10.0, 1.3)
		w["v"] = v
		w["p"] = p
		if is_instance_valid(w["node"]):
			(w["node"] as Node3D).global_position = Vector3(p.x, 0.05, p.y)
		w["trail"] += delta
		if w["trail"] >= 0.25 and w["t"] < w["n"] * 0.25:
			w["trail"] -= 0.25
			FX.play(self, WHIRL_TRAIL[w["f"]], Vector3(p.x, 0.1, p.y) - Vector3(v.x, 0.0, v.y).normalized() * 0.8)
		if multiplayer.is_server():
			w["acc"] += delta
			while w["acc"] >= 0.25 and w["k"] < w["n"]:
				w["acc"] -= 0.25
				_whirl_tick(w)
		if w["t"] >= w["n"] * 0.25 + 0.05:
			_whirls.erase(w)


func _whirl_tick(w: Dictionary) -> void:
	var o: Vector2 = w["p"]
	var f: String = w["f"]
	var pw: float = w["pw"]
	var k: int = w["k"]
	w["k"] = k + 1
	horde.pull_toward(o, 4.0 + float(w["lvl"]), 7.0)
	horde.apply_hit(o, Vector2.ZERO, 1.8, 7.0 * pw * (1.3 if f == "umami" else 1.0), 0.0,
			6.0 * pw if f == "spicy" else 0.0, 0.5 if f == "sour" else 0.0)
	# lốc mang hiệu ứng theo vị: cay đốt lan, ngọt (kẹo đá) đóng băng, nổ làm quái chết nổ dây chuyền
	match f:
		"spicy":
			_ignite_near(o, 2.2)
		"sweet":
			for j in horde.last_hits:
				horde.frozen_t[j] = maxf(horde.frozen_t[j], 1.2)
		"boom":
			_booms(horde.last_kills.duplicate(), 35.0, 20.0 * pw, 1)
	if f == "shock" and k % 3 == 0:
		for j in horde.nearest_alive(o, 2, 6.0, PackedInt32Array()):
			horde.hit_one(j, 10.0 * pw)
			_fx.rpc(&"zap", o, horde.pos[j])
	if k == int(w["n"]) - 1:
		horde.apply_hit(o, Vector2.ZERO, 3.0 + 0.5 * float(w["lvl"]), 18.0 * pw, 8.0)
		if f == "boom":
			_booms(horde.last_kills.duplicate(), 45.0, 30.0 * pw, 1)
		elif f == "sweet":
			_heal_all.rpc(1)


@rpc("authority", "call_local", "reliable")
func _whirl_fx(o: Vector2, d: Vector2, f: String, pw: float, lvl: int) -> void:
	var big := lvl >= 3   # cấp 3-4: Đại Lốc (cảnh to hơn, không scale node)
	var n := FX.play(self, "whirl_" + f + ("_big" if big else ""), Vector3(o.x, 0.05, o.y))
	_whirls.append({"p": o, "v": d.normalized() * WHIRL_SPEED, "t": 0.0, "acc": 0.0, "trail": 0.0, "k": 0,
			"f": f, "pw": pw * (1.0 + 0.35 * (lvl - 1)), "lvl": lvl, "n": 16 if big else WHIRL_TICKS,
			"node": n})
	FX.damage_number(self, Vector3(o.x, 3.0, o.y), "MEGA TORNADO!" if big else "TORNADO!",
			DishDB.FLAVORS[f].color, true)
	Sfx.play(&"crit", -4.0 if not big else 0.0, 0.6 if not big else 0.45)
	if big:
		GameState.shake(0.4)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu-cap="):
			# kiểm thử: chụp lốc giữa chừng (số 8)
			var path := a.trim_prefix("--menu-cap=") % [8, Time.get_ticks_msec()]
			get_tree().create_timer(1.0).timeout.connect(func():
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path))


func _burst_once(o: Vector2, f: String, pw: float, gold: bool, sc: float) -> void:
	var r := 3.4 * sc * (1.3 if gold else 1.0)
	var dmg := 26.0 * pw
	var hits := PackedInt32Array()
	match f:
		"spicy":
			horde.apply_hit(o, Vector2.ZERO, r, dmg * 0.7, 4.0, 14.0 * pw)
			hits = horde.last_hits.duplicate()
			_ignite_near(o, r)
		"boom":
			horde.apply_hit(o, Vector2.ZERO, r * 1.15, dmg * 1.3, 9.0)
			hits = horde.last_hits.duplicate()
			_booms(horde.last_kills.duplicate(), 45.0, 30.0 * pw, 1)
		"shock":
			horde.apply_hit(o, Vector2.ZERO, r * 0.7, dmg * 0.5, 3.0)
			hits = horde.last_hits.duplicate()
			for j in horde.nearest_alive(o, int(5 + 2 * pw), 9.0, PackedInt32Array()):
				var tp: Vector2 = horde.pos[j]
				horde.apply_hit(tp, Vector2.ZERO, 0.5, dmg * 0.8, 0.0)
				_fx.rpc(&"zap", o, tp)
		"sweet":
			horde.apply_hit(o, Vector2.ZERO, r, dmg * 0.5, 5.0)
			hits = horde.last_hits.duplicate()
			_heal_all.rpc(1 if not gold else 3)
		"sour":
			horde.apply_hit(o, Vector2.ZERO, r * 1.4, dmg * 0.5, 2.0, 0.0, 0.7)
			hits = horde.last_hits.duplicate()
		"umami":
			horde.apply_hit(o, Vector2.ZERO, r, dmg * 0.9, 6.0)
			hits = horde.last_hits.duplicate()
	_serve_fx.rpc(o, f, gold, sc)


## Món Tiệc: hai màn bùng hợp thành một, hiệu ứng theo cặp vị
func _feast(o: Vector2, a: String, b: String, pw: float) -> void:
	var dmg := 60.0 * pw
	var pair := [a, b]
	horde.apply_hit(o, Vector2.ZERO, 6.0, dmg, 10.0, 18.0 if "spicy" in pair else 0.0, 0.8 if "sour" in pair else 0.0)
	var kills := horde.last_kills.duplicate()
	if "boom" in pair:
		_booms(kills, 70.0, 60.0, 0)
	if "shock" in pair:
		for j in horde.nearest_alive(o, 10, 11.0, PackedInt32Array()):
			horde.apply_hit(horde.pos[j], Vector2.ZERO, 0.6, dmg * 0.6, 0.0)
			_fx.rpc(&"zap", o, horde.pos[j])
	if "sweet" in pair or "umami" in pair:
		_heal_all.rpc(2)
	_serve_fx.rpc(o, "feast", false, 1.0)
	_feast_fx.rpc(Vector3(o.x, 2.4, o.y))


@rpc("authority", "call_local", "reliable")
func _serve_fx(o: Vector2, f: String, gold: bool, sc: float) -> void:
	var at := Vector3(o.x, 0.05, o.y)
	# không scale: giữ đúng mật độ pixel 0.036 m/px. Cột xoáy (serve_*) dành cho Món chính và vũng Canh,
	# các món nhẹ (Khai vị, Món phụ, Tráng miệng, dội lại) dùng màn bùng nhỏ flavor_*
	var nm := "serve_gold" if gold else ("serve_" + f if sc >= 0.85 else "flavor_" + f)
	FX.play(self, nm, at)
	if sc >= 1.0:
		GameState.shake(0.35 if not gold else 0.6)
		Sfx.play(&"reward" if gold else &"crit", -3.0, 1.0 if gold else 0.8)


@rpc("authority", "call_local", "reliable")
func _feast_fx(at: Vector3) -> void:
	FX.damage_number(self, at, "FEAST!", UISkin.GOLD, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu-cap="):
			var path := a.trim_prefix("--menu-cap=") % [9, Time.get_ticks_msec()]
			get_tree().create_timer(0.3).timeout.connect(func():
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path))
	GameState.shake(0.7)
	Sfx.play(&"reward", 0.0, 0.7)


## Mỗi kill / nguyên liệu nạp thanh Phục Vụ
func _menu_gain(x: float) -> void:
	if menu == null or _menu_ui.is_editing():
		return
	var lp := local_player()
	if lp == null or lp.get(&"dead"):
		return
	menu.gain(x)


## Chữ sơ chế trên đầu quái: CHOP!/POUND!/SLICE!/ROAST! khi trúng điểm yếu; vỏ tinh anh: CRACK n/3, SHELL BROKEN, TOUGH
@rpc("authority", "call_local", "unreliable")
func _prep_cues(cp: PackedVector2Array, ck: PackedStringArray, cn: PackedByteArray) -> void:
	for j in mini(cp.size(), ck.size()):
		var at := Vector3(cp[j].x, 1.9, cp[j].y)
		var k: String = ck[j]
		match k:
			"crack":
				FX.damage_number(self, at, "CRACK %d/%d" % [cn[j], PrepData.SHELL_HITS], Color(1.0, 0.8, 0.45), true)
				FX.sparks(self, at - Vector3.UP * 0.9, Color(0.9, 0.85, 0.7), 10, 3.0, 0.3)
			"broken":
				FX.damage_number(self, at, "SHELL BROKEN!", Color(1.0, 0.9, 0.3), true)
				FX.sparks(self, at - Vector3.UP * 0.9, Color(1.0, 0.9, 0.5), 24, 5.0, 0.4)
				Sfx.play(&"crit", -4.0, 0.8)
			"tough":
				FX.damage_number(self, at, "TOUGH", Color(0.7, 0.75, 0.85), false)
			_:
				FX.damage_number(self, at, PrepData.NAMES.get(k, "!"), PrepData.COLORS.get(k, Color.WHITE), true)


func _death_fx(p: Vector2, kind: int, big: float, fresh := false) -> void:
	# pha lê Cảm Hứng bật ra rồi bay vào người (tối đa 10 con/frame cho nhẹ)
	var fr := Engine.get_process_frames()
	if fr != _orb_frame:
		_orb_frame = fr
		_orb_n = 0
	if _orb_n < 10 and _orbs:
		_orb_n += 1
		_orbs.burst(Vector3(p.x, 0.0, p.y), 1 if big < 1.2 else 4, Color(0.35, 0.95, 1.0), 0.08 if big < 1.2 else 0.11, 1.4, 0.45)   # hạt nhỏ xíu
	if run_mode and multiplayer.is_server():
		_seed_drop(p, kind, big)
		_prime_drop(p, big)
		_ing_drop(p, kind, big, fresh)
	var mat: String = HordeManager.skin(kind % HordeManager.TYPES.size()).get("mat", "fruit")
	Sfx.play(StringName("death_" + mat), -4.0 + minf(big, 2.0) * 2.0, 1.0 / maxf(big, 1.0), 0.1, 0.6)
	var col: Color = HordeManager.death_color(kind)
	var p3 := Vector3(p.x, 0.6, p.y)
	if _dmg_ui:
		_dmg_ui.add_kill()
	if _splats:   # vệt nước quả đọng lại trên sàn
		_splats.add(p + Vector2(randf_range(-0.1, 0.1), randf_range(-0.1, 0.1)), col, int(26 + minf(big, 3.0) * 12.0 + randf() * 8.0))
	# dissolve_ingredient: sprite vỡ ô (shader) + ô pixel văng theo màu loại quái
	FX.play(self, "dissolve_cells", Vector3(p.x, 0.0, p.y) + Vector3.UP * 0.2 * (big - 1.0), Vector3.ZERO, col)
	FX.play(self, "death_" + HordeManager.death_family(kind), Vector3(p.x, 0.0, p.y), Vector3.ZERO)
	if big > 1.2:
		FX.debris(self, p3, 6, 2.0, col.darkened(0.3))
		FX.px(self, "chunk_shatter", Vector3(p.x, 0.0, p.y), randf() < 0.5, 1.1, 1.4)
	elif _orb_n <= 4:   # hơi nồi bung, tối đa 4 con/frame khi cả bầy chết cùng lúc
		FX.px(self, "steam_poof", Vector3(p.x, 0.0, p.y), randf() < 0.5, 1.0, 1.6)


## Đập Thớ: Chảo Gang đập vào chỗ Đánh Dấu Thớ -> chí mạng x3 cả vùng.
func _fd_tenderize_smash(ids: PackedInt32Array) -> int:
	var pts: Array[Vector2] = []
	for i in ids:
		if horde.mark_t[i] > 0.0 and pts.size() < 6:
			horde.mark_t[i] = 0.0
			pts.append(horde.pos[i])
	for p in pts:
		horde.apply_hit(p, Vector2.ZERO, 2.5, 60.0, 6.0)
		_fx.rpc(&"smash", p, Vector2.ZERO)
	if pts.size() > 0:
		_say_all.rpc("TENDERIZE SMASH x%d!" % pts.size(), Color(1.0, 0.95, 0.6))
	return pts.size()


## Cắt Khúc Xiên: Dao Phay chặt trúng một con trên que -> cả xâu cùng trúng.
func _fd_kebab_chop(ids: PackedInt32Array) -> int:
	var owners := _skewer_owners(ids)
	var n := 0
	for o in owners:
		var mem: Array = _skewers.get(o, [])
		for i in mem:
			horde.hit_one(i, 35.0)
			_fx.rpc(&"acid", horde.pos[i], Vector2.ZERO)
			n += 1
	if n > 0:
		_say_all.rpc("KEBAB CHOP x%d!" % n, Color(1.0, 0.75, 0.4))
	return n


## Thịt Xiên Cuộn: Xiên Nướng đâm quái Thái Lát -> mỗi tầng = thêm một đường xuyên hàng.
func _fd_rolled_kebab(ids: PackedInt32Array, facing: Vector2) -> int:
	var n := 0
	var lines: Array = []
	for i in ids:
		if horde.slice_n[i] > 0 and n < 8:
			lines.append([horde.pos[i], int(horde.slice_n[i])])
			horde.slice_n[i] = 0
			n += 1
	for l in lines:
		var p: Vector2 = l[0]
		for k in int(l[1]):
			var d := facing.rotated(deg_to_rad((k - (int(l[1]) - 1) / 2.0) * 9.0))
			horde.apply_line(p, d, 5.0, 0.35, 12.0)
			_fx.rpc(&"blade", p, p + d * 5.0)
	if n > 0:
		_say_all.rpc("ROLLED KEBAB x%d!" % n, Color(1.0, 0.6, 0.5))
	return n


## Lẩu Xiên Que: Xiên Nướng đâm quái Ngấm Nước Dùng -> hút mọi con ngấm nước gần đó vào que (12 con).
func _fd_hotpot_skewer(ids: PackedInt32Array, origin: Vector2, peer: int) -> int:
	var any := false
	for i in ids:
		if horde.soak_t[i] > 0.0:
			any = true
			break
	if not any:
		return 0
	var pull := PackedInt32Array()
	for i in horde.high:
		if horde.state[i] == 1 and horde.soak_t[i] > 0.0 and horde.skew_owner[i] == 0 \
				and horde.pos[i].distance_to(origin) < 6.0:
			horde.soak_t[i] = 0.0
			pull.append(i)
			if pull.size() <= 5:
				_fx.rpc(&"zap", horde.pos[i], origin)
			if pull.size() >= 12:
				break
	if pull.is_empty():
		return 0
	_skewer_add(peer, pull, 12)
	_say_all.rpc("HOTPOT SKEWER x%d!" % pull.size(), Color(1.0, 0.8, 0.4))
	return pull.size()


## Lẩu Nhúng: Muôi Lẩu trúng quái Thái Lát -> mất máu theo số tầng, cả đội hồi máu.
func _fd_shabu(ids: PackedInt32Array) -> int:
	var n := 0
	for i in ids:
		if horde.slice_n[i] > 0:
			var st := int(horde.slice_n[i])
			horde.slice_n[i] = 0
			var p: Vector2 = horde.pos[i]
			horde.hit_one(i, 14.0 * st)
			_fx.rpc(&"shabu", p, Vector2.ZERO)
			n += 1
	if n > 0:
		if _shabu_cd <= 0.0:
			_shabu_cd = 2.0
			_heal_all.rpc(1)
		_say_all.rpc("SHABU-SHABU x%d!" % n, Color(1.0, 0.85, 0.55))
	return n


## Hầm Nhừ: Muôi Lẩu trúng quái Dần Mềm -> phá giáp (nhận thêm sát thương), chậm 60%.
func _fd_braise(ids: PackedInt32Array) -> int:
	var n := 0
	for i in ids:
		if horde.tender_t[i] > 0.0:
			horde.tender_t[i] = 0.0
			horde.slow_t[i] = 4.0
			horde.slow_amt[i] = 0.6
			horde.mark_t[i] = maxf(horde.mark_t[i], 4.0)  # phá giáp: dùng chung hiệu ứng +30% sát thương
			var p: Vector2 = horde.pos[i]
			horde.hit_one(i, 25.0)
			_fx.rpc(&"braise", p, Vector2.ZERO)
			n += 1
	if n > 0:
		_say_all.rpc("SLOW BRAISE x%d!" % n, Color(0.95, 0.7, 0.45))
	return n


## Lọc Phi Lê: Dao Sushi chém quái Dần Mềm -> kết liễu con dưới 30% máu (rơi nguyên liệu Tươi Sống).
func _fd_fillet(ids: PackedInt32Array) -> int:
	var n := 0
	var fresh := 0
	for i in ids:
		if horde.tender_t[i] > 0.0:
			horde.tender_t[i] = 0.0
			var p: Vector2 = horde.pos[i]
			if horde.state[i] == 1 and horde.hp[i] < horde.max_hp_of(i) * 0.3:
				horde.hit_one(i, horde.hp[i] + 1.0)
				fresh += 1
				_fx.rpc(&"fresh", p, Vector2.ZERO)
			else:
				horde.hit_one(i, 30.0)
				_fx.rpc(&"blade", p - Vector2(0.6, 0), p + Vector2(0.6, 0))
			n += 1
	if n > 0:
		_say_all.rpc("FILLET x%d!%s" % [n, ("  %d FRESH" % fresh) if fresh > 0 else ""], Color(0.6, 1.0, 1.0))
	return n


## Sashimi Xiên: Dao Sushi chém trúng que -> chí mạng chắc chắn từng con trên xâu.
func _fd_skewer_sashimi(ids: PackedInt32Array) -> int:
	var owners := _skewer_owners(ids)
	var n := 0
	for o in owners:
		var mem: Array = _skewers.get(o, [])
		var prev := Vector2.INF
		for i in mem:
			var p: Vector2 = horde.pos[i]
			horde.hit_one(i, 50.0)
			if prev != Vector2.INF:
				_fx.rpc(&"blade", prev, p)
			prev = p
			n += 1
	if n > 0:
		_say_all.rpc("SKEWER SASHIMI x%d!" % n, Color(0.7, 1.0, 1.0))
	return n


## Cocktail Sôi: chai trúng quái Ngấm Nước Dùng -> vũng nước dùng gần đó sôi, lan gấp đôi, bỏng liên tục.
func _fd_boiling(ids: PackedInt32Array, origin: Vector2) -> int:
	var n := 0
	for i in ids:
		if horde.soak_t[i] > 0.0:
			horde.soak_t[i] = 0.0
			n += 1
	if n == 0:
		return 0
	horde.apply_hit(origin, Vector2.ZERO, 2.6, 20.0, 1.0, 12.0)
	_fx.rpc(&"boil", origin, Vector2(2.6, 0))
	for pd in _puddles:
		if pd.kind == 1 and (pd.pos as Vector2).distance_to(origin) < 6.0:
			horde.apply_hit(pd.pos, Vector2.ZERO, pd.r * 2.0, 20.0, 1.0, 12.0)
			_fx.rpc(&"boil", pd.pos, Vector2(pd.r * 2.0, 0))
			_puddle_fx.rpc(pd.id, pd.pos, pd.r, 3)
	_say_all.rpc("BOILING COCKTAIL x%d!" % n, Color(1.0, 0.75, 0.4))
	return n


## Cocktail Nhắm Trúng: chai trúng quái Đánh Dấu -> chai tự bay vào mọi con bị đánh dấu trong tầm.
func _fd_homing(ids: PackedInt32Array, origin: Vector2) -> int:
	var any := false
	for i in ids:
		if horde.mark_t[i] > 0.0:
			any = true
			break
	if not any:
		return 0
	var targets: Array[int] = []
	for i in horde.high:
		if horde.state[i] == 1 and horde.mark_t[i] > 0.0 and horde.pos[i].distance_to(origin) < 9.0:
			targets.append(i)
			if targets.size() >= 10:
				break
	for i in targets:
		horde.mark_t[i] = 0.0
		var p: Vector2 = horde.pos[i]
		horde.apply_hit(p, Vector2.ZERO, 1.3, 24.0, 1.5, 0.0, 0.0, HordeManager.STATUS_MARINATE)
		_fx.rpc(&"homing", origin, p)
	_say_all.rpc("HOMING COCKTAIL x%d!" % targets.size(), Color(0.9, 0.7, 1.0))
	return targets.size()


# =================================================================== XIÊN NƯỚNG: xâu que
func _skewer_owners(ids: PackedInt32Array) -> Array[int]:
	var out: Array[int] = []
	for i in ids:
		var o: int = horde.skew_owner[i]
		if o != 0 and not o in out and _skewers.has(o):
			out.append(o)
	return out


func _skewer_add(peer: int, ids: PackedInt32Array, cap: int) -> void:
	var mem: Array = _skewers.get(peer, [])
	for i in ids:
		if mem.size() >= cap:
			break
		if horde.state[i] == 1 and horde.skew_owner[i] == 0:
			horde.skew_owner[i] = peer
			horde.skew_t[i] = 6.0
			mem.append(i)
	_skewers[peer] = mem


## Đánh một con trên que thì cả xâu cùng chịu 35% sát thương.
func _share_skewer(ids: PackedInt32Array, dmg: float) -> void:
	for o in _skewer_owners(ids):
		for i in _skewers[o]:
			if not ids.has(i):
				horde.hit_one(i, dmg * 0.35)


## Chủ phòng: quái trên que nằm thành hàng trước mũi xiên của người cầm.
func _tick_skewers() -> void:
	for peer in _skewers.keys():
		var pl := players_root.get_node_or_null(str(peer)) as Node3D
		var mem: Array = _skewers[peer]
		var keep: Array = []
		for i in mem:
			if horde.state[i] == 1 and horde.skew_owner[i] == peer and pl != null:
				keep.append(i)
			elif horde.skew_owner[i] == peer:
				horde.skew_owner[i] = 0
		_skewers[peer] = keep
		if pl == null or keep.is_empty():
			continue
		var f3: Vector3 = pl.get(&"facing")
		var f := Vector2(f3.x, f3.z).normalized()
		var base := Vector2(pl.global_position.x, pl.global_position.z)
		for k in keep.size():
			var i: int = keep[k]
			var want := base + f * (1.0 + k * 0.42)
			horde.pos[i] = horde.pos[i].lerp(want, 0.35)
			horde.vel[i] = Vector2.ZERO


## Ném cả xâu như một quả lao: kéo theo quái trên que đập vào bầy phía trước.
## Ném xiên: đạn bay xa theo đường thẳng tới tường (tối đa 16m), xuyên mọi con trên đường.
## Con trâu nhất bị trúng điểm yếu (thêm một đòn = x2). Chạm tường: xiên cắm vào vách, cả xâu
## (quái đang xiên + quái sát tường trên đường bay) bị ghim vào tường, đứng im 2 giây.
## PRIME CUT (Breaker / giáo): quái tinh nhuệ có 1 điểm yếu, trùm có 2, nằm quanh thân (vai, đuôi...).
## Icon thoi vàng hiện khi người chơi cầm giáo. Giáo ném bay qua điểm yếu (cách đường bay < 0.55 m)
## = trúng: thêm 1 lần sát thương, trừ 1 nấc; hết 3 nấc = BREAK: quái khựng 1.2 s, nhận +30% sát thương 5 s.
const CUT_HP := 3
var _test_shield: BossShield
var _cuts_all := "--cuts-all" in OS.get_cmdline_user_args()   # thử nghiệm: mọi quái có điểm yếu
var _cuts := {}          # i -> [{ang, hp}]
var _cut_sprites: Array[Sprite3D] = []
var _cut_tex: Texture2D


## Bộ phận trùm: góc so với hướng mặt (0 = trước). Trùm quay 8 hướng nên điểm yếu xoay theo:
## Đầu ở trước mặt, Tay hai bên, Đuôi sau lưng -> phải vòng ra sau mới ném trúng đuôi.
const BOSS_PARTS := {"Head": 0.0, "Left Arm": 1.25, "Right Arm": -1.25, "Tail": PI}
## Bộ phận nào giữ chiêu nào (khớp nghĩa): đầu = phun / khạc, tay = đập / lao, đuôi = quét vòng / xoáy
const PART_SKILLS := {"Head": ["fan", "barrage"], "Left Arm": ["slam", "dash"],
		"Right Arm": ["slam", "dash"], "Tail": ["ring", "spiral"]}
const BOSS_FRAME_PX := 96.0
## Bộ phận theo từng trùm (kind trong HordeManager.TYPES): tọa độ pixel trên khung 96 px (gốc trên-trái,
## chân ở đáy khung), và chiêu bộ phận đó giữ. Hình trùm luôn nhìn thẳng camera nên điểm yếu bám theo hình.
const BOSS_ANATOMY := {
	5: {   # Molten Blast Cherry: ngòi trên đỉnh, lõi nham thạch giữa bụng, chân móng dưới đáy
		"Fuse": [Vector2(55, 14), ["spiral", "barrage"]],
		"Molten Core": [Vector2(48, 56), ["ring", "slam"]],
		"Left Claw": [Vector2(18, 82), ["dash", "fan"]],
		"Right Claw": [Vector2(72, 82), ["dash", "fan"]]},
	6: {   # Rocket Gourd: ngòi trên đỉnh, 2 ống pháo hai vai, cành tay hai bên, bụng dưới thắt lưng
		"Fuse": [Vector2(58, 12), ["spiral"]],
		"Left Rocket": [Vector2(20, 40), ["barrage", "fan"]],
		"Right Rocket": [Vector2(72, 38), ["barrage", "fan"]],
		"Twig Arms": [Vector2(12, 70), ["slam", "dash"]],
		"Belly": [Vector2(48, 74), ["ring"]]},
}   # khung sheet boss; điểm yếu đặt theo cỡ hình (to hình thì xa thân hơn)
var _boss_face := 0.0
## Bộ phận giữ đòn của từng thú (kind): tên, góc so với hướng thân (0 = đầu, PI = lưng / đuôi).
## Icon sáng hiện đúng phía đó: muốn ném trúng vây kỳ nhông phải vòng ra sau. Bẻ xong = mất đòn đặc biệt.
const BEAST_PARTS := {0: ["Tusk", 0.0], 1: ["Horn", 0.0], 2: ["Fin", PI], 3: ["Spore Cap", PI]}


## Hướng thân thú: theo hướng chạy, đứng yên thì quay về người chơi gần nhất
func _beast_heading(i: int) -> float:
	var v: Vector2 = horde.vel[i]
	if v.length() > 0.2:
		return v.angle()
	var lp := local_player()
	if lp:
		return (Vector2(lp.global_position.x, lp.global_position.z) - horde.pos[i]).angle()
	return 0.0


## Điểm 3D của bộ phận trên hình trùm (billboard đứng tại chân, mặt hướng camera)
func _cut_point3(i: int, c: Dictionary) -> Vector3:
	var p: Vector2 = horde.pos[i]
	var foot := Vector3(p.x, 0.0, p.y)
	if not c.has("px"):
		var g := _cut_point(i, c)
		return Vector3(g.x, (1.2 if c.has("part") else 0.55 * horde.big[i]), g.y)
	var cam := get_viewport().get_camera_3d()
	var ps: float = horde.pixel_size
	var px: Vector2 = c.px
	var u := (px.x - BOSS_FRAME_PX * 0.5) * ps * (-1.0 if horde.flip[i] == 1 else 1.0)
	var v := (BOSS_FRAME_PX - px.y) * ps
	if cam == null:
		return foot + Vector3(u, v, 0)
	return foot + cam.global_basis.x * u + cam.global_basis.y * v


func _cut_point(i: int, c: Dictionary) -> Vector2:
	if c.has("px"):
		# chiếu điểm trên hình xuống mặt đất theo hướng nhìn camera: ném vào chỗ mắt thấy trên màn hình
		var q := _cut_point3(i, c)
		var cam := get_viewport().get_camera_3d()
		var fwd := -cam.global_basis.z if cam else Vector3(0, -1, 0)
		var g := q - fwd * (q.y / fwd.y)
		return Vector2(g.x, g.z)
	var r: float = float(HordeManager.skin(horde.kind[i]).radius) * horde.big[i] * 0.9
	if c.has("part"):
		r = BOSS_FRAME_PX * horde.pixel_size * 0.33   # 96 px ~ 1.15 m từ tâm
	var a: float = c.ang + (_boss_face if c.has("part") else 0.0)
	if c.has("rel"):
		a = _beast_heading(i) + c.rel
	return horde.pos[i] + Vector2.from_angle(a) * r


## Hướng mặt trùm: về phía người chơi gần nhất, chốt theo 8 hướng (45 độ)
func _update_boss_face() -> void:
	var b := horde.boss_idx
	if b < 0 or horde.state[b] != 1:
		return
	var bp: Vector2 = horde.pos[b]
	var best := INF
	for pl in _players():
		var pp := Vector2(pl.global_position.x, pl.global_position.z)
		if pp.distance_squared_to(bp) < best:
			best = pp.distance_squared_to(bp)
			_boss_face = snappedf((pp - bp).angle(), PI / 4.0)


func _new_cuts(i: int) -> Array:
	var arr: Array = []
	if i != horde.boss_idx:
		var bp = BEAST_PARTS.get(horde.kind[i])
		if bp:
			arr.append({"bpart": bp[0], "rel": bp[1], "ang": 0.0, "hp": CUT_HP})
		else:
			arr.append({"ang": randf() * TAU, "hp": CUT_HP})
		return arr
	# trùm: 2 bộ phận khác nhau, mỗi cái giữ 1 chiêu khớp nghĩa mà phase này có
	var skills: Array = []
	if floor_run and not floor_run._phases.is_empty():
		skills = floor_run._phases[floor_run._phase_i].skills.duplicate()
	if skills.is_empty():
		skills = ["slam", "fan"]
	var anat: Dictionary = BOSS_ANATOMY.get(horde.kind[i], {})
	var parts: Array = anat.keys() if not anat.is_empty() else BOSS_PARTS.keys()
	parts.shuffle()
	var used: Array = []
	for pt in parts:
		if arr.size() >= 2:
			break
		var held: Array = anat[pt][1] if not anat.is_empty() else PART_SKILLS[pt]
		var opts: Array = held.filter(func(x): return skills.has(x) and not used.has(x))
		if opts.is_empty():
			continue
		var sk: String = opts.pick_random()
		used.append(sk)
		arr.append(_part_cut(anat, pt, sk))
	for pt in parts:   # phase ít chiêu: bù bộ phận không giữ chiêu (chỉ rơi đồ)
		if arr.size() >= 2:
			break
		if not arr.any(func(c): return c.part == pt):
			arr.append(_part_cut(anat, pt, ""))
	return arr


func _part_cut(anat: Dictionary, pt: String, sk: String) -> Dictionary:
	var c := {"part": pt, "hp": CUT_HP, "skill": sk}
	if anat.is_empty():
		c.ang = BOSS_PARTS[pt]
	else:
		c.px = anat[pt][0]
	return c


func _update_cuts() -> void:
	for i in _cuts.keys():
		if horde.state[i] != 1:
			_cuts.erase(i)
	if "--boss-cut-test" in OS.get_cmdline_user_args() and horde.boss_idx < 0:
		for i in horde.high:   # thử: quái tinh nhuệ đầu tiên đóng vai trùm
			if horde.state[i] == 1 and (horde.big[i] > 1.2 or _cuts_all):
				horde.boss_idx = i
				horde.hp[i] *= 50.0
				var lp0 := local_player()
				if lp0:   # thử: đặt trùm đóng thế ngay trước mặt người chơi cho dễ chụp
					horde.pos[i] = Vector2(lp0.global_position.x + 3.5, lp0.global_position.z - 0.5)
				for a in OS.get_cmdline_user_args():
					if a.begins_with("--boss-kind="):
						horde.kind[i] = a.trim_prefix("--boss-kind=").to_int()
					if a.begins_with("--shield-test="):   # thử khiên: --shield-test=frost|fire|cuts|any
						horde.boss_shield = 300.0
						horde.boss_shield_key = a.trim_prefix("--shield-test=")
						_test_shield = load("res://scenes/fx/boss_shield.tscn").instantiate()
						add_child(_test_shield)
						_test_shield.setup(horde, i, {"cuts": Color(1, 0.86, 0.35), "fire": Color(0.55, 0.35, 0.85)}.get(horde.boss_shield_key, Color(1, 0.5, 0.18)))
				_cuts.erase(i)
				break
	if is_instance_valid(_test_shield):
		_test_shield.set_frac(horde.boss_shield / 300.0)
		if horde.boss_shield <= 0.0 and not _test_shield._breaking:
			_test_shield.shatter()
			_dlog("shield BROKEN")
		elif Engine.get_process_frames() % 60 == 0:
			_dlog("shield %.0f" % horde.boss_shield)
	_update_boss_face()
	for i in horde.high:
		if horde.state[i] == 1 and not _cuts.has(i) and (i == horde.boss_idx or horde.big[i] > 1.2 or _cuts_all or BEAST_PARTS.has(horde.kind[i])):
			_cuts[i] = _new_cuts(i)
	# icon: chỉ người đang cầm giáo mới thấy
	var lp := local_player()
	var show: bool = lp != null and lp.call(&"weapon") == "spear"
	if _cut_tex == null:
		var t: Texture2D = load("res://assets/ui/svg/clock/cut.svg")
		_cut_tex = ImageTexture.create_from_image(t.get_image())
	var n := 0
	if show:
		var lpp := Vector2(lp.global_position.x, lp.global_position.z)
		for i in _cuts:
			if i != horde.boss_idx and horde.pos[i].distance_squared_to(lpp) > 100.0:
				continue   # thú xa hơn 10 m: không hiện cho đỡ rối
			for c in _cuts[i]:
				if n >= _cut_sprites.size():
					var s := Sprite3D.new()
					s.texture = _cut_tex
					s.pixel_size = 0.016
					var m := ShaderMaterial.new()
					m.shader = preload("res://shaders/weak_point.gdshader")
					m.set_shader_parameter("tex", _cut_tex)
					m.render_priority = 10
					s.material_override = m
					s.set_instance_shader_parameter("phase", float(n) * 1.7)
					add_child(s)
					_cut_sprites.append(s)
				var s: Sprite3D = _cut_sprites[n]
				s.visible = true
				s.global_position = _cut_point3(i, c)
				s.set_instance_shader_parameter("hp_frac", float(c.hp) / CUT_HP)
				n += 1
	for k in range(n, _cut_sprites.size()):
		_cut_sprites[k].visible = false


## Giáo ném: điểm yếu nào nằm sát đường bay thì trúng
func _hit_cuts(o: Vector2, f: Vector2, reach: float, dmg: float) -> void:
	for i in _cuts.keys():
		if horde.state[i] != 1:
			continue
		var arr: Array = _cuts[i]
		# thân chắn: giáo chỉ trúng bộ phận nó chạm tới trước (gần người ném nhất)
		var hit_c = null
		var best_t := INF
		for c0 in arr:
			var p0 := _cut_point(i, c0)
			var t0 := clampf((p0 - o).dot(f), 0.0, reach)
			if (o + f * t0).distance_to(p0) <= 0.55 and t0 < best_t:
				best_t = t0
				hit_c = c0
		for c in ([hit_c] if hit_c != null else []):
			var p := _cut_point(i, c)
			horde.hit_one(i, dmg)
			if i == horde.boss_idx and horde.boss_shield > 0.0 and horde.boss_shield_key == "cuts":
				horde.boss_shield = maxf(horde.boss_shield - dmg * 8.0, 0.0)   # khiên ngòi: trúng điểm yếu mới mòn
			_fx.rpc(&"lance", p, Vector2.ZERO)
			c.hp -= 1
			_dlog("cut HIT %d %s hp=%d face=%d" % [i, c.get("part", "-"), c.hp, roundi(rad_to_deg(_boss_face))])
			if c.hp <= 0:
				arr.erase(c)
				horde.frozen_t[i] = maxf(horde.frozen_t[i], 1.2)
				horde.mark_t[i] = maxf(horde.mark_t[i], 5.0)
				_fx.rpc(&"boom", p, Vector2.ZERO)
				_break_reward(i, c, p)
				_dlog("cut BREAK %d" % i)
		# phá hết thì để mảng rỗng (không mọc lại điểm yếu mới)


## Break: rơi 1 nguyên liệu quý (tươi); bộ phận trùm thì khóa luôn chiêu nó giữ
func _break_reward(i: int, c: Dictionary, p: Vector2) -> void:
	var z0: int = floor_run.zone if floor_run else -1
	var reg0 := WorldData.cur() if floor_run else 0
	var rare := PlateData.drop(z0, horde.kind[i], true) if z0 >= 0 else LarderData.roll(reg0, true)
	_host_spawn_prime("ing:" + rare + "|fresh", Vector3(p.x, 0, p.y), 0)
	var sk: String = c.get("skill", "")
	if sk != "" and floor_run and not floor_run.sealed.has(sk):
		floor_run.sealed.append(sk)
		_say_all.rpc("BREAK! %s - %s sealed" % [c.part, sk.capitalize()], Color(1.0, 0.82, 0.3))
		_dlog("cut SEAL %s sealed=%s" % [sk, str(floor_run.sealed)])
	elif c.has("part"):
		_say_all.rpc("BREAK! %s" % c.part, Color(1.0, 0.82, 0.3))
	elif c.has("bpart"):
		horde.sealed[i] = 1   # bẻ nanh / sừng / vây / nấm: hết đòn đặc biệt
		_say_all.rpc("BREAK! %s" % c.bpart, Color(1.0, 0.82, 0.3))
	else:
		_say_all.rpc("BREAK!", Color(1.0, 0.82, 0.3))


func _spear_throw(peer: int, o: Vector2, f: Vector2, m: float) -> void:
	var mem: Array = _skewers.get(peer, [])
	var n := mem.size()
	# khoảng cách tới tường theo hướng ném
	var ah: Vector2 = horde.arena_half
	var reach := 16.0
	if absf(f.x) > 0.001:
		reach = minf(reach, ((ah.x if f.x > 0.0 else -ah.x) - o.x) / f.x)
	if absf(f.y) > 0.001:
		reach = minf(reach, ((ah.y if f.y > 0.0 else -ah.y) - o.y) / f.y)
	reach = maxf(reach, 1.0)
	var hit_wall := reach < 16.0
	var dmg := (14.0 + 5.0 * n) * m
	horde.apply_line(o, f, reach, 0.7, dmg)
	var line_ids := horde.last_hits.duplicate()
	_hit_cuts(o, f, reach, dmg)
	for i in mem:
		horde.skew_owner[i] = 0
	_skewers[peer] = []
	# điểm yếu: con còn nhiều máu nhất trên đường bay
	var weak := -1
	for i in line_ids:
		if horde.state[i] == 1 and (weak < 0 or horde.hp[i] > horde.hp[weak]):
			weak = i
	if weak >= 0:
		horde.hit_one(weak, dmg)
		_fx.rpc(&"lance", horde.pos[weak], Vector2.ZERO)
	var end := o + f * (reach - 0.3)
	var pinned: Array = []
	for i in mem:
		horde.hit_one(i, 15.0 + 3.0 * n)
		pinned.append(i)
	if hit_wall:
		for i in line_ids:
			if not mem.has(i) and horde.state[i] == 1 and (horde.pos[i] - o).dot(f) > reach - 1.6:
				pinned.append(i)
	for i in pinned:
		if horde.state[i] != 1:
			continue
		if hit_wall:
			# ghim vào vách: xếp dọc theo xiên sát tường, đứng im
			horde.pos[i] = end - f * (0.35 * pinned.find(i)) + Vector2(randf_range(-0.15, 0.15), randf_range(-0.15, 0.15))
			horde.vel[i] = Vector2.ZERO
			horde.frozen_t[i] = maxf(horde.frozen_t[i], 2.0)
		else:
			horde.vel[i] = f * 30.0 + Vector2(randf_range(-3, 3), randf_range(-3, 3))
		horde.tender_t[i] = 0.6
	for i in line_ids:
		if not pinned.has(i) and horde.state[i] == 1:
			horde.vel[i] = f * 12.0
	_fx.rpc(&"spear_fly", o, end if hit_wall else o + f * reach)
	if hit_wall:
		horde.apply_hit(end, Vector2.ZERO, 1.6, (10.0 + 6.0 * n) * m, 4.0)
		_fx.rpc(&"lance", end, Vector2.ZERO)
		if pinned.size() >= 2:
			_say_all.rpc("PINNED x%d!" % pinned.size(), Color(1.0, 0.7, 0.35))
	elif n >= 4:
		_say_all.rpc("KEBAB LANCE x%d!" % n, Color(1.0, 0.7, 0.35))


# =================================================================== MUÔI LẨU: khuấy nồi
## Mọi vũng nước dùng sôi lên cùng lúc. Chưa có vũng thì tạt một vũng quanh chân.
func _ladle_stir(peer: int, o: Vector2, f: Vector2, m: float) -> void:
	var broth: Array[Dictionary] = []
	for pd in _puddles:
		if pd.kind == 1:
			broth.append(pd)
	if broth.is_empty():
		_add_puddle(o, 2.0, 1)
		return
	for pd in broth:
		horde.apply_hit(pd.pos, Vector2.ZERO, pd.r * 1.25, 22.0 * m, 1.5, 6.0, 0.5)
		var ids := horde.last_hits.duplicate()
		_react("ladle", ids, pd.pos, f, peer)
		for i in ids:
			horde.soak_t[i] = 6.0
		pd.t = maxf(pd.t, 3.0)
		_fx.rpc(&"boil", pd.pos, Vector2(pd.r * 1.25, 0))
		_puddle_fx.rpc(pd.id, pd.pos, pd.r, 3)


## Mọi máy: nhân vật của mình đứng trong vũng nước dùng thì chạy nhanh hơn và hồi máu dần.
func _local_broth(delta: float) -> void:
	var lp := local_player()
	if lp == null:
		return
	var inside := false
	var p := Vector2(lp.global_position.x, lp.global_position.z)
	for id in _puddle_nodes:
		var mi: MeshInstance3D = _puddle_nodes[id]
		if is_instance_valid(mi) and mi.has_meta(&"broth"):
			if Vector2(mi.global_position.x, mi.global_position.z).distance_to(p) <= float(mi.get_meta(&"broth")):
				inside = true
				break
	lp.set(&"speed_mult", 1.3 if inside else 1.0)
	if inside:
		_broth_heal += delta
		if _broth_heal >= 2.0:
			_broth_heal = 0.0
			GameState.heal(1)
	else:
		_broth_heal = 0.0


## Phím 1-9, 0: đổi dụng cụ đang cầm (thử nghiệm).
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var pk := (event as InputEventKey).physical_keycode
	if pk == KEY_F3 and _overlay:
		_overlay.visible = not _overlay.visible
		return
	if pk == KEY_C and run_mode:
		_toggle_cook()
		return
	var k: int = 9 if pk == KEY_0 else pk - KEY_1
	if k < 0 or k >= WEAPON_ORDER.size():
		return
	var lp := local_player()
	if lp == null:
		return
	var ws: Array[String] = lp.weapons.duplicate()
	var w: String = WEAPON_ORDER[k]
	if ws[1 - lp.weapon_idx] == w:
		ws[1 - lp.weapon_idx] = ws[lp.weapon_idx]
	ws[lp.weapon_idx] = w
	lp.weapons = ws
	lp.call(&"_update_weapon_label")
	lp.emit_signal(&"weapon_changed")
	GameState.say(lp.WEAPON_INFO[w].name, Color(1, 0.9, 0.6))


# =================================================================== THÁM HIỂM
## Sang phòng mới: xoá vũng, thả xâu que.
func clear_room_fx() -> void:
	for pd in _puddles:
		_puddle_fx.rpc(pd.id, pd.pos, pd.r, 2)
	_puddles.clear()
	_skewers.clear()


## Boss đập xuống đất.
func _fx_boom_big(p: Vector2) -> void:
	_fx.rpc(&"ring", p, Vector2(3.4, 0))
	GameState.shake(0.6)


## Kết thúc lượt (thắng boss hoặc gục): cộng xu, về làng.
func end_run(victory: bool) -> void:
	if not run_mode or not GameState.run_active:
		return
	var rooms_done := floor_run.rooms_cleared if floor_run else 0
	GameState.run_coins += horde.kills / 10
	GameState.quest_event("kills", horde.kills)
	var gain := GameState.end_run(rooms_done)
	GameState.say(("Expedition complete! +%d coins" if victory else "Back to the village... +%d coins") % gain,
			Color(1, 0.85, 0.3))
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	GameState.net_mode = false
	get_tree().change_scene_to_file("res://scenes/village.tscn")



# ============================================================ DAO PHAY: THÁI HẠT LỰU
## Mỗi nhát Dao Phay thêm 1 dấu thái lên con bị trúng (quái đỏ dần). Con đã có DICE_MARKS dấu mà trúng thêm
## (hoặc bị giết khi đang có dấu) -> vỡ thành hạt lựu: văng ra trúng quái quanh đó, và người chém được một bước Chuỗi Nấu.
const DICE_MARKS := 2
const DICE_RADIUS := 2.0


func _cleaver_marks(ids: PackedInt32Array, damage: float, peer: int) -> PackedVector2Array:
	var kills := PackedVector2Array()
	var diced := 0
	for i in ids:
		var dead := horde.state[i] != 1
		# vừa bị nhát này giết mà đã có dấu thái -> cũng vỡ hạt lựu (quái thường ít máu vẫn thái được)
		if (dead and horde.slice_n[i] >= 1) or (not dead and horde.slice_n[i] >= DICE_MARKS):
			horde.slice_n[i] = 0
			var p: Vector2 = horde.pos[i]
			if not dead:
				horde.hit_one(i, damage * 1.8)
				kills.append_array(horde.last_kills)
			horde.apply_hit(p, Vector2.ZERO, DICE_RADIUS, damage * 0.8, 3.5)
			kills.append_array(horde.last_kills)
			_fx.rpc(&"dice", p, Vector2.ZERO)
			diced += 1
			if "--mech-log" in OS.get_cmdline_user_args():
				print("DICE at ", p, " kills=", kills.size())
			if diced <= 1:   # một nhát thái nhiều con chỉ tính một bước nấu
				if peer == multiplayer.get_unique_id():
					_dice_step(p)
				else:
					_dice_step.rpc_id(peer, p)
		elif not dead:
			horde.add_slice(i)
	return kills


## Máy người chém: thái xong một con -> ra bước Chuỗi Nấu tiếp theo ngay tại chỗ con đó.
@rpc("authority", "call_remote", "reliable")
func _dice_step(at: Vector2) -> void:
	var lp := local_player()
	if lp == null:
		return
	# chiêu ra từ tay đầu bếp, hướng về con vừa thái (không tự mọc ra giữa đám quái)
	var me := Vector2(lp.global_position.x, lp.global_position.z)
	var dir := (at - me).normalized() if at.distance_to(me) > 0.1 else Vector2(lp.facing.x, lp.facing.z)
	var dmg := 10.0 * (1.0 + build.stat("power") / 100.0)
	var mods := _mods(3)
	mods.crit = false
	_chain_strike(me, dir, 1.9, dmg, 3, mods, lp.call(&"step_feel", "cleaver", 3))



## Mỗi vũ khí chỉ ra bước Chuỗi Nấu ở khoảnh khắc riêng của nó (Dao Phay: lúc thái hạt lựu, xử lý riêng):
##   Chảo Gang: nhát đập khi chảo đã nung đầy nhiệt (mỗi nhát trúng quái nung thêm)
##   Xiên: đã xiên đủ SKEWER_NEED con -> nhát kết combo phóng cả xiên
##   Muôi: múc đủ BROTH_NEED phần nước dùng (mỗi con bị quét = 1) -> nhát kết combo hắt cả muôi
##   Dao Sushi: SUSHI_NEED nhát đúng nhịp liền nhau (lỡ nhịp là mất chuỗi)
## Vũ khí khác giữ luật cũ: nhát kết combo.
func _weapon_moment(lp: Node, origin: Vector2, facing: Vector2, radius: float, wf: Dictionary) -> bool:
	if lp == null:
		return wf.get("finisher", true)
	var w := String(lp.call(&"weapon"))
	var n := horde.enemies_in_arc(origin, facing, radius, 20).size()
	match w:
		"pan":
			var heat: float = lp.get(&"pan_heat")
			if heat >= 100.0:
				return true
			lp.set(&"pan_heat", minf(heat + 8.0 + n * 6.0, 100.0))
			if heat + 8.0 + n * 6.0 >= 100.0:
				_ready_pulse(lp, Color(1.0, 0.45, 0.2))
			return false
		"spear":
			var before := _skewer_stack
			_skewer_stack = mini(_skewer_stack + n, 6)
			if before < SKEWER_NEED and _skewer_stack >= SKEWER_NEED:
				_ready_pulse(lp, Color(1.0, 0.85, 0.5))
			if wf.get("finisher", true) and _skewer_stack >= SKEWER_NEED:
				_skewer_stack = 0
				return true
			return false
		"ladle":
			var b0 := _broth
			_broth = mini(_broth + n, BROTH_NEED)
			if b0 < BROTH_NEED and _broth >= BROTH_NEED:
				_ready_pulse(lp, Color(0.6, 0.85, 1.0))
			if wf.get("finisher", true) and _broth >= BROTH_NEED:
				_broth = 0
				return true
			return false
		"sushi":
			_sushi_streak = _sushi_streak + 1 if lp.get(&"sushi_perfect") else 0
			if _sushi_streak >= SUSHI_NEED:
				_sushi_streak = 0
				return true
			if _sushi_streak == SUSHI_NEED - 1:
				_ready_pulse(lp, Color(0.7, 1.0, 1.0))
			return false
	return wf.get("finisher", true)


## Báo "sẵn sàng ra chiêu": vòng tia sáng quanh đầu bếp + tiếng ting.
func _ready_pulse(lp: Node, col: Color) -> void:
	var p: Vector3 = (lp as Node3D).global_position
	for k in 10:
		var a := TAU * k / 10.0
		FX.sparks(self, p + Vector3(cos(a) * 0.7, 0.9, sin(a) * 0.7), col, 2, 1.2, 0.35)
	Sfx.play(&"step", -8.0, 2.0, 0.0, 0.0)
