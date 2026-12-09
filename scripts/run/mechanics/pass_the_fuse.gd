class_name PassTheFuse
extends BossMechanic
## "Chuyền Ngòi" — cơ chế đồng đội của Rocket Gourd.
##
## 1. Cứ Fuse Every giây, quả bầu bắn một ngòi pháo đang cháy dính lên đầu một đầu bếp.
## 2. Ngòi cháy hết Fuse Time giây thì nổ ngay tại chỗ người giữ (trúng cả ai đứng gần).
## 3. Người giữ chạm vào đồng đội -> ngòi nhảy sang người đó (có hồi ngắn để không chuyền qua lại liên tục).
## 4. Mang ngòi chạm vào quả bầu -> ngòi nổ trong bụng nó: choáng Stun Time giây, nhận gấp Stun Mult sát thương.
##    Có từ 2 người: ngòi phải được chuyền ít nhất Need Passes lần thì quả bầu mới "nhận" (phải phối hợp).
## 5. Phase 2+: ngòi cháy nhanh hơn (Fast Mult).

@export var fuse_every := 12.0
@export var first_delay := 5.0
@export var fuse_time := 8.0
@export var fast_mult := 0.75
@export var pass_radius := 1.1
@export var pass_cooldown := 0.7
@export var need_passes := 1
@export var return_radius := 1.6
## Ngòi mới châm phải cháy ít nhất ngần này giây mới trả vào quả bầu được (đứng sát lúc bị châm không ăn gian được)
@export var arm_time := 1.5
@export var blast_radius := 2.4
@export var stun_time := 3.0
@export var stun_mult := 1.8
@export var spark_color := Color(1.0, 0.7, 0.25)

const FUSE_TEX := preload("res://assets/characters/boss/firework_seed.png")

# máy chủ
var _t := 0.0
var _holder := -1          # peer đang giữ ngòi, -1 = không có
var _left := 0.0           # thời gian ngòi còn cháy
var _armed := 0.0          # đã cháy được bao lâu
var _passes := 0
var _cd := 0.0
var _stun_t := 0.0
# mọi máy: hình ngòi trên đầu người giữ
var _fuse: Node3D
var _vis_holder := -1
var _vis_left := 1.0


func _begin() -> void:
	_t = first_delay
	_holder = -1
	_stun_t = 0.0


func busy() -> bool:
	return _holder >= 0


func blocks_skills() -> bool:
	return _stun_t > 0.0


func host_tick(delta: float) -> void:
	if _stun_t > 0.0:
		_stun_t -= delta
		if _stun_t <= 0.0:
			run.horde.boss_dmg_mult = 1.0
	if _holder < 0:
		_t -= delta
		if _t <= 0.0 and not others_busy():
			_light()
		return
	var pl := _player(_holder)
	if pl == null or pl.get(&"dead"):
		_set_holder(-1, 0.0)
		_t = fuse_every * 0.5
		return
	_left -= delta
	_armed += delta
	_cd -= delta
	var hp := Vector2(pl.global_position.x, pl.global_position.z)
	# trả ngòi vào bụng quả bầu
	var solo: bool = int(run.hg.call(&"party_size")) < 2
	if hp.distance_to(run.horde.pos[boss]) <= return_radius and _armed >= arm_time and (solo or _passes >= need_passes):
		_return_to_boss()
		return
	# chuyền cho đồng đội
	if _cd <= 0.0:
		for q in run.hg.call(&"_players"):
			var peer := int(q.get(&"peer_id"))
			if peer == _holder or q.get(&"dead"):
				continue
			if hp.distance_to(Vector2(q.global_position.x, q.global_position.z)) <= pass_radius:
				_passes += 1
				_cd = pass_cooldown
				_set_holder(peer, _left)
				break
	if _left <= 0.0:
		_explode(hp)


func _player(peer: int) -> Node:
	for pl in run.hg.call(&"_players"):
		if int(pl.get(&"peer_id")) == peer:
			return pl
	return null


func _light() -> void:
	var alive: Array = []
	for pl in run.hg.call(&"_players"):
		if not pl.get(&"dead"):
			alive.append(pl)
	if alive.is_empty():
		return
	var pl: Node3D = alive.pick_random()
	_passes = 0
	_armed = 0.0
	_cd = pass_cooldown
	var dur := fuse_time * (fast_mult if run.boss_phase() >= 2 else 1.0)
	_set_holder(int(pl.get(&"peer_id")), dur)
	_arc.rpc(run.horde.pos[boss], Vector2(pl.global_position.x, pl.global_position.z))


func _set_holder(peer: int, left: float) -> void:
	if "--mech-log" in OS.get_cmdline_user_args():
		print("FUSE holder=", peer, " left=", snappedf(left, 0.1), " passes=", _passes)
	_holder = peer
	_left = left
	_sync.rpc(peer, left)


## F: ném ngòi vòng cung. Rơi trúng quả bầu (đã cháy đủ Arm Time) = trả ngòi từ xa;
## rơi chỗ khác = nổ ở đó, chỉ trúng quái.
func throw_held(peer: int, from: Vector2, to: Vector2) -> bool:
	if peer != _holder:
		return false
	var solo: bool = int(run.hg.call(&"party_size")) < 2
	var ok := _armed >= arm_time and (solo or _passes >= need_passes)
	_set_holder(-1, 0.0)
	_t = fuse_every
	run.throw_arc(peer, from, to, func():
		if boss >= 0 and ok and to.distance_to(run.horde.pos[boss]) <= return_radius + 1.2:
			_return_to_boss()
		else:
			run.bomb_blast(to, peer))
	return true


func _return_to_boss() -> void:
	_set_holder(-1, 0.0)
	_t = fuse_every
	_stun_t = stun_time
	run.horde.boss_dmg_mult = stun_mult
	run.horde.tender_t[boss] = stun_time
	_boom.rpc(run.horde.pos[boss], true)
	if "--mech-log" in OS.get_cmdline_user_args():
		print("FUSE returned -> boss stunned")


func _explode(at: Vector2) -> void:
	_set_holder(-1, 0.0)
	_t = fuse_every
	run._boss_hit_circle(at, blast_radius, 0.0)
	_boom.rpc(at, false)
	if "--mech-log" in OS.get_cmdline_user_args():
		print("FUSE exploded on holder")


func end() -> void:
	if run:
		run.horde.boss_dmg_mult = 1.0
		if _holder >= 0:
			_set_holder(-1, 0.0)
	_stun_t = 0.0


# =================================================================== MỌI MÁY
@rpc("authority", "call_local", "reliable")
func _sync(peer: int, left: float) -> void:
	_vis_holder = peer
	_vis_left = maxf(left, 0.01)
	if peer < 0:
		if _fuse and is_instance_valid(_fuse):
			_fuse.queue_free()
		_fuse = null
		return
	if _fuse == null or not is_instance_valid(_fuse):
		var s := Sprite3D.new()
		s.texture = FUSE_TEX
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.036
		s.shaded = false
		s.no_depth_test = true
		s.render_priority = 3
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(s)
		_fuse = s
	# nhảy sang người mới: bật nhẹ
	# nhảy sang người mới: bật lên rồi rơi về (không phóng to pixel)
	var hop := _fuse.create_tween()
	hop.tween_property(_fuse, "offset", Vector2(0, 10), 0.08)
	hop.tween_property(_fuse, "offset", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_BOUNCE)
	Sfx.play(&"tech_sizzle", -10.0, 1.6, 0.05, 0.3)


## Ngòi bay từ quả bầu lên đầu người bị chọn (tia lửa vẽ đường đi).
@rpc("authority", "call_local", "unreliable")
func _arc(from: Vector2, to: Vector2) -> void:
	var a := Vector3(from.x, 1.4, from.y)
	var b := Vector3(to.x, 1.5, to.y)
	for k in 6:
		var q := a.lerp(b, k / 5.0) + Vector3.UP * sin(k / 5.0 * PI) * 1.2
		FX.sparks(get_parent(), q, spark_color, 3, 1.5, 0.25)


@rpc("authority", "call_local", "unreliable")
func _boom(at: Vector2, into_boss: bool) -> void:
	var p := Vector3(at.x, 0.8, at.y)
	if into_boss:
		FX.explosion(get_parent(), p, 2.2, Color(1.0, 0.85, 0.4), Color(1.0, 0.45, 0.1))
		GameState.shake(0.5)
		var r := _floor()
		if r:
			r._show_banner("FUSE RETURNED!", spark_color)
	else:
		FX.bomb(get_parent(), Vector3(at.x, 0, at.y), blast_radius * 0.7)
		GameState.shake(0.4)


func _process(_delta: float) -> void:
	if _fuse == null or not is_instance_valid(_fuse) or _vis_holder < 0:
		return
	var r := _floor()
	if r == null:
		return
	var holder: Node3D = null
	for pl in r.hg.call(&"_players"):
		if int(pl.get(&"peer_id")) == _vis_holder:
			holder = pl
	if holder == null:
		return
	_vis_left -= _delta
	# càng gần nổ càng rung + nháy đỏ nhanh
	var urgency := clampf(1.0 - _vis_left / 3.0, 0.0, 1.0)
	var shake := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.04 * urgency
	_fuse.global_position = holder.global_position + Vector3.UP * 1.75 + shake
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.01 + urgency * 0.04))
	_fuse.modulate = Color(1, 1, 1).lerp(Color(2.0, 0.5, 0.3), blink * urgency)
	if randf() < 0.4:
		FX.sparks(get_parent(), _fuse.global_position + Vector3.UP * 0.35, spark_color, 1, 1.2, 0.2)
