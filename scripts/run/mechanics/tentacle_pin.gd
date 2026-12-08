class_name TentaclePin
extends BossMechanic
## "Xúc Tu Ghim" — cơ chế đồng đội của Abyssal Squid.
##
## 1. Cứ Pin Every giây, vòng sóng báo trước dưới chân một đầu bếp (đứng yên chỗ cũ nên lăn né được).
## 2. Dính: xúc tu trồi lên ghim người đó tại chỗ (không đi được, vẫn chém được), cứ Squeeze Every giây
##    siết mất 1 tim.
## 3. Chém xúc tu đủ Tentacle Hits nhát để cứu (ai chém cũng tính, đồng đội cứu nhanh hơn nhiều).
##    Cứu xong: xúc tu đứt, mực bắn ngược làm boss choáng ngắn (Cut Stun) — thưởng cho đội phối hợp.
## 4. Phase 2+: ghim hai người một lúc (nếu đủ người), boss vẫn đánh trong lúc có người bị ghim.

@export var pin_every := 11.0
@export var first_delay := 6.0
@export var warn_time := 1.2
@export var pin_radius := 1.3
@export var tentacle_hits := 6
@export var squeeze_every := 2.2
## Ghim tối đa bao lâu thì tự nhả (chống kẹt)
@export var max_pin := 12.0
@export var cut_stun := 2.5
@export var cut_dmg_mult := 1.6
@export var ink_color := Color(0.35, 0.2, 0.55)
@export var tentacle_color := Color(0.45, 0.25, 0.6)

const TENTACLE_TEX := preload("res://assets/characters/boss/tentacle.png")
const INK_TEX := preload("res://assets/characters/boss/ink_puddle.png")

var _t := 0.0
## máy chủ: các lần ghim {peer, pos, hp, squeeze, life}
var _pins: Array[Dictionary] = []
var _stun_t := 0.0
## mọi máy: hình xúc tu theo peer
var _nodes := {}


func _begin() -> void:
	_t = first_delay
	_pins.clear()


func host_tick(delta: float) -> void:
	if _stun_t > 0.0:
		_stun_t -= delta
		if _stun_t <= 0.0:
			run.horde.boss_dmg_mult = 1.0
	_t -= delta
	if _t <= 0.0 and _pins.is_empty() and not others_busy():
		_t = pin_every * (0.8 if run.boss_phase() >= 2 else 1.0)
		_warn()
	for p in _pins.duplicate():
		p.life += delta
		p.squeeze -= delta
		if p.squeeze <= 0.0:
			p.squeeze = squeeze_every
			var pl := _player(p.peer)
			if pl and not pl.get(&"dead"):
				run.hg.call(&"_on_contact", pl, Vector3(p.pos.x, 0, p.pos.y))
		var pl2 := _player(p.peer)
		if p.life >= max_pin or pl2 == null or pl2.get(&"dead"):
			_release(p, false)


func blocks_skills() -> bool:
	return _stun_t > 0.0


func busy() -> bool:
	return not _pins.is_empty()


func _player(peer: int) -> Node:
	for pl in run.hg.call(&"_players"):
		if int(pl.get(&"peer_id")) == peer:
			return pl
	return null


## Chọn người, báo trước dưới chân, hết giờ báo ai còn đứng trong vòng thì bị ghim.
func _warn() -> void:
	var alive: Array = []
	for pl in run.hg.call(&"_players"):
		if not pl.get(&"dead"):
			alive.append(pl)
	if alive.is_empty():
		return
	alive.shuffle()
	var n := 2 if run.boss_phase() >= 2 and alive.size() >= 2 else 1
	for k in n:
		var pl: Node3D = alive[k]
		var at := Vector2(pl.global_position.x, pl.global_position.z)
		run._tele.rpc(FX.Tele.CIRCLE, at, Vector2.ONE * pin_radius * 2.0, Vector2.RIGHT, warn_time, 0.0, 0.0)
		run._after(warn_time, func():
			for q in run.hg.call(&"_players"):
				if q.get(&"dead"):
					continue
				var qp := Vector2(q.global_position.x, q.global_position.z)
				if qp.distance_to(at) <= pin_radius and _pin_of(int(q.get(&"peer_id"))).is_empty():
					_pin(int(q.get(&"peer_id")), qp)
					return
			_slam_empty.rpc(at))


func _pin_of(peer: int) -> Dictionary:
	for p in _pins:
		if p.peer == peer:
			return p
	return {}


func _pin(peer: int, at: Vector2) -> void:
	_pins.append({"peer": peer, "pos": at, "hp": tentacle_hits, "squeeze": squeeze_every, "life": 0.0})
	_show.rpc(peer, at, true)
	run._say.rpc("PINNED!  Chop the tentacle free!", tentacle_color.lightened(0.4))


func on_player_hit(origin: Vector2, radius: float) -> void:
	for p in _pins.duplicate():
		if p.pos.distance_to(origin) > radius + 0.8:
			continue
		p.hp -= 1
		_hit_fx.rpc(p.peer, p.hp)
		if p.hp <= 0:
			_release(p, true)


func _release(p: Dictionary, cut: bool) -> void:
	_pins.erase(p)
	_show.rpc(p.peer, p.pos, false)
	if cut:
		_stun_t = cut_stun
		run.horde.boss_dmg_mult = cut_dmg_mult
		run.horde.tender_t[boss] = cut_stun
		run._say.rpc("FREED!  The squid reels!", Color(0.6, 1.0, 0.9))


func end() -> void:
	for p in _pins.duplicate():
		_release(p, false)
	if run:
		run.horde.boss_dmg_mult = 1.0
	_stun_t = 0.0


# =================================================================== MỌI MÁY
@rpc("authority", "call_local", "reliable")
func _show(peer: int, at: Vector2, on: bool) -> void:
	var lp: Node = null
	var r := _floor()
	if r:
		lp = r.hg.call(&"local_player")
	if lp and int(lp.get(&"peer_id")) == peer:
		lp.set(&"input_locked", false)
		lp.set(&"pinned", on)
	if _nodes.has(peer):
		var old: Node3D = _nodes[peer]
		if is_instance_valid(old):
			FX.sparks(get_parent(), old.global_position + Vector3.UP * 0.6, ink_color, 22, 4.0, 0.5, true)
			old.queue_free()
		_nodes.erase(peer)
	if not on:
		return
	var root := Node3D.new()
	add_child(root)
	root.global_position = Vector3(at.x, 0, at.y)
	# vũng mực + xúc tu vẽ bằng PixelLab (assets/characters/boss/)
	var ink := Sprite3D.new()
	ink.texture = INK_TEX
	ink.axis = Vector3.AXIS_Y
	ink.pixel_size = 0.036
	ink.shaded = false
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ink.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	ink.position = Vector3(0, 0.03, 0)
	root.add_child(ink)
	for k in 2:
		var tc := Sprite3D.new()
		tc.texture = TENTACLE_TEX
		tc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tc.pixel_size = 0.036
		tc.shaded = false
		tc.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		tc.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		tc.flip_h = k == 1
		tc.position = Vector3(-0.8 if k == 0 else 0.8, 0.62, 0.35)
		root.add_child(tc)
		# trồi lên từ vũng mực
		tc.scale = Vector3(1, 0.1, 1)
		tc.create_tween().tween_property(tc, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_nodes[peer] = root
	FX.ground_impact(get_parent(), root.global_position, 1.2, ink_color, 0.3)
	GameState.shake(0.3)


@rpc("authority", "call_local", "unreliable")
func _hit_fx(peer: int, _hp_left: int) -> void:
	if _nodes.has(peer) and is_instance_valid(_nodes[peer]):
		var nd: Node3D = _nodes[peer]
		FX.sparks(get_parent(), nd.global_position + Vector3.UP * 0.7, ink_color, 8, 3.0, 0.3)
		var tw := nd.create_tween()
		tw.tween_property(nd, "scale", Vector3(1.25, 0.8, 1.25), 0.05)
		tw.tween_property(nd, "scale", Vector3.ONE, 0.12)


@rpc("authority", "call_local", "unreliable")
func _slam_empty(at: Vector2) -> void:
	FX.ground_impact(get_parent(), Vector3(at.x, 0, at.y), 1.0, ink_color, 0.2)


func _process(_delta: float) -> void:
	for peer in _nodes:
		var nd: Node3D = _nodes[peer]
		if is_instance_valid(nd):
			for c in nd.get_children():
				if c is Sprite3D and c.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
					c.rotation.z = sin(Time.get_ticks_msec() * 0.006 + c.position.x) * 0.12
