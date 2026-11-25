class_name EnemyBase
extends CharacterBody3D
## Lớp cơ sở cho quái nguyên liệu: máu, trúng đòn, đẩy lùi, rơi nguyên liệu, tan biến khi chết.

signal died(enemy: EnemyBase)

const PICKUP_PATH := "res://scenes/world/pickup.tscn"

@export var display_name := "Monster"
## Chất liệu khi bị chém: fruit · veg · meat · wood -> tiếng hit_<mat> / death_<mat> (assets/sfx)
@export_enum("fruit", "veg", "meat", "wood") var material := "fruit"
@export var max_hp := 3
@export var move_speed := 2.5
@export var contact_damage := 1
@export var drop_id: StringName
@export var drop_count := 1

@onready var sprite: Sprite3D = $Sprite3D
@onready var anim: AnimationPlayer = $AnimationPlayer

var hp := 0
var dead := false
var player: Player
var mat: ShaderMaterial
var _knock := Vector3.ZERO
var _flash := 0.0
var _stun := 0.0


func _ready() -> void:
	hp = max_hp
	motion_mode = MOTION_MODE_FLOATING
	add_to_group(&"enemies")
	# mỗi con một material riêng để nháy trắng độc lập
	mat = sprite.material_override.duplicate()
	sprite.material_override = mat
	player = get_tree().get_first_node_in_group(&"player")
	# xuất hiện: mọc lên từ mặt đất
	sprite.scale = Vector3(1, 0.01, 1)
	create_tween().tween_property(sprite, "scale", Vector3.ONE, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 6.0)
	mat.set_shader_parameter("flash_amount", _flash)
	if dead:
		return
	_stun -= delta
	if _stun <= 0.0:
		_ai(delta)
	else:
		velocity = Vector3.ZERO
	velocity += _knock
	_knock = _knock.move_toward(Vector3.ZERO, 30.0 * delta)
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0
	if absf(velocity.x) > 0.2:
		sprite.flip_h = velocity.x < 0.0


## Ghi đè ở lớp con.
func _ai(_delta: float) -> void:
	pass


func dir_to_player() -> Vector3:
	if not is_instance_valid(player):
		return Vector3.ZERO
	var d := player.global_position - global_position
	d.y = 0.0
	return d.normalized()


func dist_to_player() -> float:
	if not is_instance_valid(player):
		return INF
	return global_position.distance_to(player.global_position)


func take_hit(damage: int, knockback: Vector3, _source: Node) -> void:
	if dead:
		return
	hp -= damage
	_flash = 1.0
	Sfx.play(StringName("hit_" + material), -3.0)
	_knock = knockback
	_stun = 0.18
	FX.damage_number(get_parent(), global_position, str(damage), Color(1, 0.95, 0.7))
	FX.sparks(get_parent(), global_position + Vector3.UP * 0.6, Color(1.0, 0.9, 0.6), 10, 4.0, 0.25)
	_on_hurt()
	if hp <= 0:
		die(true)


func _on_hurt() -> void:
	pass


func die(drop: bool) -> void:
	if dead:
		return
	dead = true
	Sfx.play(StringName("death_" + material), -2.0)
	remove_from_group(&"enemies")
	collision_layer = 0
	collision_mask = 0
	if anim.has_animation(&"hurt"):
		anim.play(&"hurt")
	if drop and drop_id != &"":
		for i in drop_count:
			var p: Node3D = (load(PICKUP_PATH) as PackedScene).instantiate()
			p.set(&"ingredient_id", drop_id)
			get_parent().add_child(p)
			p.global_position = global_position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	died.emit(self)
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.6)
	tw.tween_callback(queue_free)
