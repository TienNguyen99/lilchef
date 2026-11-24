extends Node3D
## Đấu trường "Hầm Bếp Cổ" — gọi quái theo từng đợt.

signal wave_started(wave: int, total_enemies: int)
signal enemies_left_changed(n: int)
signal wave_cleared(wave: int)

const CHERRY := preload("res://scenes/enemies/blast_cherry.tscn")
const CORN := preload("res://scenes/enemies/lightning_corn.tscn")

## Mỗi đợt: [số Anh Đào, số Bắp]
@export var waves: Array[Vector2i] = [
	Vector2i(3, 0), Vector2i(2, 2), Vector2i(5, 2), Vector2i(4, 4),
]
@export var spawn_half_extents := Vector2(9.0, 6.0)
@export var break_time := 6.0

@onready var enemies_root: Node3D = $Enemies

var _alive := 0


func _ready() -> void:
	GameState.wave = 0
	await get_tree().create_timer(1.5).timeout
	GameState.say("Ancient Kitchen Vault — hunt dangerous ingredients!", Color(1, 0.85, 0.5))
	await get_tree().create_timer(1.5).timeout
	_next_wave()


func _next_wave() -> void:
	GameState.wave += 1
	var w := GameState.wave
	var spec: Vector2i = waves[min(w - 1, waves.size() - 1)]
	# sau đợt cuối thì tăng dần độ khó
	var extra := maxi(0, w - waves.size())
	var cherries := spec.x + extra
	var corns := spec.y + extra
	_alive = cherries + corns
	wave_started.emit(w, _alive)
	enemies_left_changed.emit(_alive)
	GameState.say("Wave %d" % w, Color(1, 0.6, 0.4))
	for i in cherries:
		_spawn(CHERRY, i * 0.25)
	for i in corns:
		_spawn(CORN, 0.4 + i * 0.3)


func _spawn(scene: PackedScene, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	var e: EnemyBase = scene.instantiate()
	var player: Node3D = get_tree().get_first_node_in_group(&"player")
	var pos := Vector3.ZERO
	for attempt in 10:
		pos = Vector3(randf_range(-spawn_half_extents.x, spawn_half_extents.x), 0,
				randf_range(-spawn_half_extents.y, spawn_half_extents.y))
		if not player or pos.distance_to(player.global_position) > 4.0:
			break
	enemies_root.add_child(e)
	e.global_position = pos
	e.died.connect(_on_enemy_died)
	FX.sparks(self, pos + Vector3.UP * 0.3, Color(0.7, 0.5, 1.0), 16, 3.0, 0.5)


func _on_enemy_died(_e: EnemyBase) -> void:
	_alive -= 1
	enemies_left_changed.emit(_alive)
	if _alive <= 0:
		wave_cleared.emit(GameState.wave)
		GameState.say("Cleared! Bring your ingredients to the pot [E]", Color(0.6, 1, 0.6))
		await get_tree().create_timer(break_time).timeout
		_next_wave()
