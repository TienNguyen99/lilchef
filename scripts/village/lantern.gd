extends Node3D
## Đèn lồng: ánh lửa lập lòe. Chỉnh màu / tầm sáng ở node OmniLight3D con.

@export var base_energy := 1.2
@export var flicker := 0.25

@onready var _light: OmniLight3D = $Light
var _phase := 0.0
var _t := 0.0
## DayNight đặt: 0.35 ban ngày (le lói) -> 1 ban đêm
var night := 1.0


func _ready() -> void:
	add_to_group(&"night_light")
	_phase = randf() * TAU
	var art := get_node_or_null(^"Art") as Sprite3D
	if art:
		art.texture = PixelSwap.seasonal(art.texture, self)


func _process(delta: float) -> void:
	_t += delta
	_light.light_energy = night * (base_energy + flicker * sin(_t * 9.0 + _phase) + flicker * 0.6 * sin(_t * 23.0 + _phase))
