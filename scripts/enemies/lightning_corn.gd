class_name LightningCorn
extends EnemyBase
## Bắp Sấm Sét — giữ khoảng cách, tích điện rồi phóng tia sét thẳng theo vạch cảnh báo đỏ.
## Chém nó lúc đang tích điện sẽ bị phóng điện tĩnh quanh thân!

@export var preferred_distance := 5.5
@export var attack_interval := 3.2
@export var charge_time := 1.0
@export var bolt_length := 10.0
@export var bolt_damage := 2
@export var static_radius := 1.5

enum State { ROAM, CHARGE, COOLDOWN }
var state := State.ROAM
var _timer := 0.0
var _aim := Vector3.RIGHT
var _line: MeshInstance3D
var _strafe := 1.0


func _init() -> void:
	material = "veg"


func _ready() -> void:
	super()
	anim.play(&"idle")
	_timer = randf_range(1.0, attack_interval)
	_strafe = 1.0 if randf() < 0.5 else -1.0


func _ai(delta: float) -> void:
	_timer -= delta
	match state:
		State.ROAM:
			var to_p := dir_to_player()
			var d := dist_to_player()
			var want := Vector3.ZERO
			if d < preferred_distance - 1.0:
				want = -to_p
			elif d > preferred_distance + 1.5:
				want = to_p
			want += to_p.cross(Vector3.UP) * _strafe * 0.6
			velocity = velocity.move_toward(want.normalized() * move_speed, 10.0 * delta)
			if _timer <= 0.0 and d < 12.0:
				_start_charge()
		State.CHARGE:
			velocity = velocity.move_toward(Vector3.ZERO, 20.0 * delta)
			var t := 1.0 - _timer / charge_time
			mat.set_shader_parameter("glow_amount", t * 2.5)
			if is_instance_valid(_line):
				(_line.material_override as ShaderMaterial).set_shader_parameter("telegraph_fill", t)
			if _timer <= 0.0:
				_fire()
		State.COOLDOWN:
			velocity = velocity.move_toward(Vector3.ZERO, 20.0 * delta)
			if _timer <= 0.0:
				state = State.ROAM
				anim.play(&"idle")
				_timer = attack_interval
				_strafe = -_strafe


func _start_charge() -> void:
	state = State.CHARGE
	_timer = charge_time
	_aim = dir_to_player()
	anim.play(&"charge")
	mat.set_shader_parameter("glow_color", Color(0.4, 0.85, 1.0))
	var from := global_position + Vector3.UP * 0.6
	_line = FX.telegraph_line(get_parent(), from, from + _aim * bolt_length)


func _fire() -> void:
	state = State.COOLDOWN
	_timer = 0.8
	anim.play(&"fire")
	mat.set_shader_parameter("glow_amount", 0.0)
	if is_instance_valid(_line):
		_line.queue_free()
	var from := global_position + Vector3.UP * 0.6
	var to := from + _aim * bolt_length
	FX.lightning(get_parent(), from, to, 0.35, 1.4)
	GameState.shake(0.25)
	if is_instance_valid(player):
		# khoảng cách từ người chơi tới đoạn thẳng tia sét
		var p := player.global_position + Vector3.UP * 0.6
		var seg := to - from
		var t := clampf((p - from).dot(seg) / seg.length_squared(), 0.0, 1.0)
		if p.distance_to(from + seg * t) < 0.65:
			player.take_damage(bolt_damage, from)


func _on_hurt() -> void:
	if state == State.CHARGE and hp > 0:
		# phóng điện tĩnh
		if is_instance_valid(_line):
			_line.queue_free()
		FX.explosion(get_parent(), global_position, static_radius, Color(0.8, 0.95, 1.0), Color(0.2, 0.6, 1.0))
		if is_instance_valid(player) and dist_to_player() < static_radius:
			player.take_damage(1, global_position)
		state = State.COOLDOWN
		_timer = 0.6
		mat.set_shader_parameter("glow_amount", 0.0)
	elif hp > 0:
		anim.play(&"hurt")
		anim.queue(&"idle")


func die(drop: bool) -> void:
	if is_instance_valid(_line):
		_line.queue_free()
	super(drop)
