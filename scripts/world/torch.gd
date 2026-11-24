extends Node3D
## Đuốc: đèn chập chờn + lửa hạt.

@export var base_energy := 5.0
@onready var light: OmniLight3D = $OmniLight3D

var _t := randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	light.light_energy = base_energy * (0.85 + 0.1 * sin(_t * 11.0) + 0.08 * sin(_t * 23.7) + 0.05 * sin(_t * 5.1))
