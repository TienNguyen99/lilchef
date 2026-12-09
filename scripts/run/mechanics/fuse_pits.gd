class_name FusePits
extends BossMechanic
## "Hạt Pháo Ngòi" — cơ chế riêng của Molten Blast Cherry.
##
## 1. Boss nhả hạt pháo ra khắp sân. Mỗi hạt có một dây ngòi nối về boss,
##    đốm lửa chạy dọc dây từ hạt về phía boss.
## 2. Còn dây nào đang cháy: boss được tàn lửa bọc, chỉ nhận một phần sát thương (Armor Mult).
## 3. Chém hạt đủ số nhát (Pit Hits) để dập ngòi. Hạt vỡ nổ nhỏ, trúng quái xung quanh.
## 4. Dập hết ngòi: boss "bị bỏ hạt" — mềm nhũn, đứng yên (Exposed Time), nhận gấp Exposed Mult sát thương.
## 5. Để đốm lửa chạy tới boss: ĐẠI PHÁO HOA — báo trước một vòng lớn quanh boss, nổ, boss hồi máu.
## Chơi chung: chia nhau chạy đi dập các hạt ở các góc sân.
##
## Mọi thông số chỉnh trong Inspector. Hình hạt + dây chỉnh trong firework_pit.tscn.

@export var pit_scene: PackedScene
@export_group("Pits")
@export var pit_count := 3
## Số hạt khi boss nổi giận (dưới 50% máu)
@export var pit_count_enraged := 4
## Chém bao nhiêu nhát thì vỡ hạt
@export var pit_hits := 2
## Đốm lửa chạy hết dây mất bao giây
@export var fuse_time := 11.0
@export var fuse_time_enraged := 9.0
## Hạt rơi cách boss trong khoảng (gần nhất, xa nhất)
@export var spit_distance := Vector2(4.5, 7.5)
## Hạt chỉ rơi trong sân: nửa chiều ngang, nửa chiều dọc
@export var arena_half := Vector2(9.0, 6.2)
## Sát thương vụ nổ khi vỡ hạt (trúng quái xung quanh)
@export var pop_damage := 30.0
@export_group("Timing")
## Boss xuất hiện bao lâu thì nhả hạt lần đầu
@export var first_delay := 5.0
## Nghỉ giữa hai lần nhả hạt
@export var cycle_delay := 9.0
@export_group("Boss")
## Sát thương boss nhận khi còn ngòi cháy (0.15 = 15%)
@export_range(0.0, 1.0) var armor_mult := 0.15
@export var exposed_time := 5.0
@export var exposed_mult := 2.0
@export var finale_radius := 6.0
@export var finale_warning := 1.3
## Đại Pháo Hoa hồi bao nhiêu máu (0.08 = 8% máu tối đa)
@export_range(0.0, 1.0) var finale_heal := 0.08
@export var shell_color := Color(1, 0.55, 0.2)
@export var exposed_color := Color(0.6, 1.0, 0.5)

@onready var _shell_light: OmniLight3D = $ShellLight

## Trạng thái chung mọi máy: idle (nghỉ) · fuses (ngòi đang cháy) · finale (gồng pháo hoa) · exposed (bị bỏ hạt)
var state := "idle"
var _t := 0.0                       # máy chủ: đếm giờ
var _pits: Array[Dictionary] = []   # máy chủ: {pos, hp, prog, alive}
var _nodes: Array[FireworkPit] = [] # mọi máy: hình các hạt
var _fuse_len := 11.0
var _fx_t := 0.0
var _test_t := 1.5


func _begin() -> void:
	_t = first_delay
	run.horde.boss_idx = boss
	run.horde.boss_dmg_mult = 1.0
	_sync.rpc("idle", boss)


func blocks_skills() -> bool:
	return state == "exposed" or state == "finale"


func busy() -> bool:
	return state != "idle" and state != "off"


func host_tick(delta: float) -> void:
	match state:
		"idle":
			if others_busy():
				return
			_t -= delta
			if _t <= 0.0:
				_spit()
		"fuses":
			for p in _pits:
				if p.alive:
					p.prog += delta / _fuse_len
					if p.prog >= 1.0:
						_finale()
						return
			# kiểm thử: --pit-test tự chém từng hạt
			if "--pit-test" in OS.get_cmdline_user_args():
				_test_t -= delta
				if _test_t <= 0.0:
					_test_t = 0.7
					for p in _pits:
						if p.alive:
							on_player_hit(p.pos, 0.1)
							break
		"exposed":
			_t -= delta
			if _t <= 0.0:
				run.horde.boss_dmg_mult = 1.0
				_t = cycle_delay
				_sync.rpc("idle", boss)


## Nhả hạt ra quanh boss.
func _spit() -> void:
	var enraged: bool = run.boss_phase() >= 2
	var n := pit_count_enraged if enraged else pit_count
	_fuse_len = fuse_time_enraged if enraged else fuse_time
	var bp: Vector2 = run.horde.pos[boss]
	var a0 := randf() * TAU
	var pts := PackedVector2Array()
	_pits.clear()
	for k in n:
		var ang := a0 + k * TAU / n + randf_range(-0.35, 0.35)
		var p := bp + Vector2.from_angle(ang) * randf_range(spit_distance.x, spit_distance.y)
		p = p.clamp(-arena_half, arena_half)
		pts.append(p)
		_pits.append({"pos": p, "hp": pit_hits, "prog": 0.0, "alive": true})
	run.horde.boss_dmg_mult = armor_mult
	_spawn.rpc(boss, bp, pts, _fuse_len)


func on_player_hit(origin: Vector2, radius: float) -> void:
	if state != "fuses":
		return
	for k in _pits.size():
		var p: Dictionary = _pits[k]
		if not p.alive or p.pos.distance_to(origin) > radius + 0.7:
			continue
		p.hp -= 1
		if p.hp > 0:
			_pit_hit.rpc(k)
			continue
		p.alive = false
		run.horde.apply_hit(p.pos, Vector2.ZERO, 2.6, pop_damage, 5.0)
		_pit_snuff.rpc(k)
	_check_all()


## F: nhấc hạt lên đầu = rút ngòi khỏi dây (không nổ tại chỗ), thành bom ném được.
func lift(_peer: int, at: Vector2) -> bool:
	if state != "fuses":
		return false
	for k in _pits.size():
		var p: Dictionary = _pits[k]
		if p.alive and p.pos.distance_to(at) <= 1.3:
			p.alive = false
			_pit_lift.rpc(k)
			_check_all()
			return true
	return false


func _check_all() -> void:
	if state != "fuses":
		return
	for p in _pits:
		if p.alive:
			return
	# dập hết ngòi: boss bị bỏ hạt
	run.horde.boss_dmg_mult = exposed_mult
	run.horde.tender_t[boss] = exposed_time
	_t = exposed_time
	_sync.rpc("exposed", boss)
	run._say.rpc("PITTED! Strike now!", exposed_color)


## Đốm lửa tới boss: Đại Pháo Hoa.
func _finale() -> void:
	_sync.rpc("finale", boss)
	var bp: Vector2 = run.horde.pos[boss]
	run._tele.rpc(FX.Tele.CIRCLE, bp, Vector2.ONE * finale_radius * 2.0, Vector2.RIGHT, finale_warning, 0.0, 0.0)
	run._say.rpc("GRAND FINALE!", shell_color)
	run._after(finale_warning, func():
		var p2: Vector2 = run.horde.pos[boss]
		run._boss_hit_circle(p2, finale_radius, 0.0)
		run._impact.rpc(p2, finale_radius * 0.6, 0)
		for k in 6:
			run._impact.rpc(p2 + Vector2.from_angle(k * TAU / 6.0) * finale_radius * 0.7, 1.6, 2)
		run.horde.hp[boss] = minf(boss_max, run.horde.hp[boss] + boss_max * finale_heal)
		run.horde.boss_dmg_mult = 1.0
		_t = cycle_delay
		_sync.rpc("idle", boss))


func end() -> void:
	if run:
		run.horde.boss_idx = -1
		run.horde.boss_dmg_mult = 1.0
	_sync.rpc("off", -1)


# =================================================================== MỌI MÁY: HÌNH ẢNH
@rpc("authority", "call_local", "reliable")
func _sync(s: String, idx: int) -> void:
	state = s
	boss = idx
	if s == "finale":
		for nd in _nodes:
			if is_instance_valid(nd) and nd.lit:
				nd.burn_out()
	if s == "off" or s == "idle":
		_clear_nodes()
	if s == "exposed":
		var r := _floor()
		if r:
			r._show_banner("PITTED!", exposed_color)
		FX.sparks(get_parent(), boss_pos() + Vector3.UP, exposed_color, 30, 4.0, 0.6)


@rpc("authority", "call_local", "reliable")
func _spawn(idx: int, from: Vector2, pts: PackedVector2Array, ft: float) -> void:
	boss = idx
	_fuse_len = ft
	state = "fuses"
	_clear_nodes()
	var start := Vector3(from.x, 0, from.y)
	for k in pts.size():
		var nd: FireworkPit = pit_scene.instantiate()
		add_child(nd)
		nd.global_position = start
		_nodes.append(nd)
		# hạt bay vòng cung từ boss ra chỗ rơi
		var to := Vector3(pts[k].x, 0, pts[k].y)
		var dur := 0.55 + k * 0.08
		var tw := nd.create_tween()
		tw.tween_method(func(t: float):
			nd.global_position = start.lerp(to, t) + Vector3.UP * sin(t * PI) * 2.6, 0.0, 1.0, dur)
		tw.tween_callback(func():
			FX.sparks(get_parent(), to + Vector3.UP * 0.2, Color(0.7, 0.55, 0.4), 10, 2.0, 0.4, true))
	GameState.shake(0.25)


@rpc("authority", "call_local", "unreliable")
func _pit_hit(k: int) -> void:
	if k < _nodes.size() and is_instance_valid(_nodes[k]):
		_nodes[k].hit()


@rpc("authority", "call_local", "reliable")
func _pit_lift(k: int) -> void:
	if k < _nodes.size() and is_instance_valid(_nodes[k]):
		_nodes[k].queue_free()


@rpc("authority", "call_local", "reliable")
func _pit_snuff(k: int) -> void:
	if k < _nodes.size() and is_instance_valid(_nodes[k]):
		_nodes[k].snuff()
	GameState.shake(0.2)


func _clear_nodes() -> void:
	for nd in _nodes:
		if is_instance_valid(nd):
			nd.queue_free()
	_nodes.clear()


func _process(delta: float) -> void:
	var bp := boss_pos()
	for nd in _nodes:
		if is_instance_valid(nd):
			if state == "fuses" and nd.lit:
				nd.progress += delta / _fuse_len
			nd.update_fuse(bp)
	# boss được tàn lửa bọc khi còn ngòi cháy; xanh lên khi bị bỏ hạt
	_shell_light.visible = state in ["fuses", "finale", "exposed"]
	if _shell_light.visible:
		_shell_light.global_position = bp + Vector3.UP * 1.2
		_shell_light.light_color = exposed_color if state == "exposed" else shell_color
		_shell_light.light_energy = 1.6 + sin(Time.get_ticks_msec() * 0.02) * 0.5
		_fx_t -= delta
		if _fx_t <= 0.0 and state != "exposed":
			_fx_t = 0.12
			var off := Vector3(randf_range(-1, 1), randf_range(0.5, 2.2), randf_range(-1, 1))
			FX.sparks(get_parent(), bp + off, shell_color, 3, 1.5, 0.3)
