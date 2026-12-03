class_name Critter
extends Node3D
## Sinh vật / đồ nhặt trong làng (kéo thả, chỉnh trong Inspector). Bấm [E] khi đứng gần:
## - needs_net: phải có Vợt (item bug_net) mới bắt được; tay không thì bị phạt (punish)
## - zap_radius > 0: đứng gần là bị giật điện (chuồn chuồn sấm)
## - flee_radius > 0: lại gần là bay mất (chim), có thể rơi lại đồ (drop_scene)
## Bắt / nhặt xong: ẩn đi, respawn sau respawn_time giây (0 = không quay lại).

@export var display_name := "Stone Frog"
@export var item: StringName = &"stone_frog"
@export var art: Texture2D
@export var art_alt: Texture2D          # hình khi nhảy / bay
@export var needs_net := true
@export_enum("none", "spit", "zap") var punish := "spit"
@export var zap_radius := 0.0
@export var flee_radius := 0.0
@export var hover := 0.0                # bay lơ lửng cao bao nhiêu mét (0 = đứng đất)
@export var wander := 0.0               # bán kính bay/nhảy quanh chỗ cũ
@export var respawn_time := 45.0
@export var one_time := false           # nhặt một lần (vợt): đã có thì thôi
@export var drop_item: StringName = &""  # chim bay đi thỉnh thoảng rơi lại món này (nhặt bằng [E] luôn)

var _home: Vector3
var _spr: Sprite3D
var _cool := 0.0
var _t := 0.0
var _gone := false
var _target: Vector3


func _ready() -> void:
	_home = position
	_target = _home
	_spr = Sprite3D.new()
	_spr.name = "Art"
	_spr.set_meta(&"sway", 0.0)
	add_child(_spr)
	GroundSprite.apply(_spr, art)
	_spr.position.y = hover
	# vùng tương tác
	var z := InteractZone.new()
	var sh := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.4
	sh.shape = sp
	z.add_child(sh)
	add_child(z)
	if one_time and GameState.count(item) > 0:
		_vanish(0.0)


func prompt() -> String:
	if _gone:
		return ""
	if needs_net and GameState.count(&"bug_net") <= 0:
		return "%s (need Net)" % display_name
	return "[E] %s %s" % ["Catch" if needs_net else "Take", display_name]


func interact(player: Node3D) -> void:
	if _gone:
		return
	if needs_net and GameState.count(&"bug_net") <= 0:
		_punish(player)
		return
	GameState.add_item(item)
	GameState.save_meta()
	GameState.say("+1 %s" % display_name, Color(0.7, 1, 0.8))
	FX.sparks(get_tree().current_scene, global_position + Vector3.UP * (hover + 0.3), Color(0.8, 1, 0.9), 16, 3.0, 0.4)
	_vanish(0.0 if one_time else respawn_time)


func _punish(player: Node3D) -> void:
	match punish:
		"spit":
			GameState.say("Pebble spit!", Color(1, 0.6, 0.5))
			_hurt(player)
			_hop()
		"zap":
			_zap(player)


func _hurt(player: Node3D) -> void:
	if GameState.hp > 1:   # trong làng không chết, chỉ đau
		GameState.damage_player(1)
	GameState.shake(0.2)
	if player:
		FX.damage_number(get_tree().current_scene, player.global_position, "-1", Color(1, 0.5, 0.4), false)


func _zap(player: Node3D) -> void:
	_cool = 2.0
	GameState.say("Zap!", Color(1, 0.95, 0.4))
	FX.sparks(get_tree().current_scene, global_position + Vector3.UP * hover, Color(0.6, 1, 1), 24, 5.0, 0.3)
	_hurt(player)


func _hop() -> void:
	if art_alt:
		_spr.texture = art_alt
	var to := _home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * maxf(wander, 0.8)
	var tw := create_tween()
	tw.tween_property(self, "position", (position + to) / 2 + Vector3.UP * 0.4, 0.18)
	tw.tween_property(self, "position", to, 0.18)
	tw.tween_callback(func(): GroundSprite.apply(_spr, art); _spr.position.y = hover)
	_home = to


func _vanish(back_in: float) -> void:
	_gone = true
	visible = false
	if back_in > 0.0:
		get_tree().create_timer(back_in).timeout.connect(func():
			_gone = false
			position = _home
			visible = true)


func _process(dt: float) -> void:
	if _gone:
		return
	_t += dt
	_cool -= dt
	var pl := get_tree().get_first_node_in_group(&"player") as Node3D
	var d := pl.global_position.distance_to(global_position) if pl else 99.0
	if zap_radius > 0.0 and d < zap_radius and _cool <= 0.0:
		_zap(pl)
	if flee_radius > 0.0 and d < flee_radius:
		_fly_away()
		return
	if hover > 0.0:   # lơ lửng, lao tới điểm mới rồi dừng
		_spr.position.y = hover + 0.05 * sin(_t * 9.0)
		if position.distance_to(_target) < 0.05 and fmod(_t, 2.2) < dt:
			_target = _home + Vector3(randf_range(-wander, wander), 0, randf_range(-wander, wander))
		position = position.move_toward(_target, dt * 2.5)


func _fly_away() -> void:
	if drop_item != &"" and randf() < 0.5:
		var f := Critter.new()
		f.display_name = "Ember Feather"
		f.item = drop_item
		f.art = load("res://assets/sprites/life/%s.png" % drop_item)
		f.needs_net = false
		f.punish = "none"
		f.respawn_time = 0.0
		get_parent().add_child(f)
		f.position = position
		# vùng tương tác mới cần báo cho làng
		var v := get_tree().current_scene
		if v.has_method(&"track_zone"):
			v.call(&"track_zone", f)
	if art_alt:
		_spr.texture = art_alt
	var pl := get_tree().get_first_node_in_group(&"player") as Node3D
	var away := Vector3.FORWARD if pl == null else (global_position - pl.global_position).normalized()
	away.y = 0.0
	var tw := create_tween()
	tw.tween_property(self, "position", position + away * 6.0 + Vector3.UP * 4.0, 0.9)
	_vanish(respawn_time)
	tw.tween_callback(func(): GroundSprite.apply(_spr, art); _spr.position.y = hover)
