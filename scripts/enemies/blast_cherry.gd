class_name BlastCherry
extends EnemyBase
## Anh Đào Bùng Nổ — nhảy tới gần rồi châm ngòi. Nổ lan cả sang quái khác (chain reaction!).
## Hạ nó trước khi ngòi cháy hết thì mới giữ được nguyên liệu nguyên vẹn.

@export var fuse_range := 1.5
@export var fuse_time := 1.7
@export var blast_radius := 2.3
@export var blast_damage := 2
## Sát thương vụ nổ lên quái khác
@export var enemy_blast_damage := 20

enum State { CHASE, FUSE }
var state := State.CHASE
var _fuse := 0.0
var _ring: MeshInstance3D
var _hop_t := 0.0


func _ready() -> void:
	super()
	anim.play(&"hop")


func _ai(delta: float) -> void:
	match state:
		State.CHASE:
			# di chuyển theo nhịp nhảy: chỉ trôi khi đang ở trên không
			_hop_t += delta
			var airborne := fmod(_hop_t, 0.5) < 0.3
			var target := dir_to_player() * (move_speed * 1.6 if airborne else 0.0)
			velocity = velocity.move_toward(target, 25.0 * delta)
			if dist_to_player() < fuse_range:
				_start_fuse()
		State.FUSE:
			velocity = velocity.move_toward(Vector3.ZERO, 20.0 * delta)
			_fuse += delta
			var t := _fuse / fuse_time
			mat.set_shader_parameter("glow_amount", t * 3.0)
			mat.set_shader_parameter("glow_pulse_speed", 10.0 + t * 30.0)
			if is_instance_valid(_ring):
				(_ring.material_override as ShaderMaterial).set_shader_parameter("progress", t)
			if _fuse >= fuse_time:
				explode()


func _start_fuse() -> void:
	state = State.FUSE
	anim.play(&"fuse")
	mat.set_shader_parameter("glow_color", Color(1.0, 0.6, 0.2))
	_ring = FX.telegraph_ring(self, blast_radius)
	FX.sparks(get_parent(), global_position + Vector3.UP * 1.2, Color(1, 0.8, 0.3), 8, 2.0, 0.4)


func _on_hurt() -> void:
	if hp > 0 and state == State.CHASE:
		anim.play(&"hurt")
		anim.queue(&"hop")


func die(drop: bool) -> void:
	if not dead and drop and state == State.FUSE:
		GameState.say("Perfect defuse!", Color(1, 0.85, 0.4))
	if is_instance_valid(_ring):
		_ring.queue_free()
	super(drop)


func explode() -> void:
	if dead:
		return
	var p := global_position
	die(false)
	visible = false
	FX.explosion(get_parent(), p, blast_radius)
	GameState.shake(0.5)
	if is_instance_valid(player) and player.global_position.distance_to(p) < blast_radius:
		player.take_damage(blast_damage, p)
	# nổ dây chuyền
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e == self or not is_instance_valid(e) or e.dead:
			continue
		if e.global_position.distance_to(p) < blast_radius:
			var d: Vector3 = e.global_position - p
			e.take_hit(enemy_blast_damage, d.normalized() * 8.0, self)
