extends Node3D
## Cổng Thám Hiểm: vòm đá pixel, rune sáng phập phồng. Bước vào vùng tương tác + [E] để đi săn.

## Scene vùng săn sẽ mở khi đi qua cổng
@export_file("*.tscn") var hunt_scene := "res://scenes/horde_test.tscn"
@export var prompt := "[E] Firework Grove"

## Đèn rune của cổng phập phồng (chỉnh màu / tầm ở node Light)
@onready var _light: OmniLight3D = $Light
var _base := 1.0
var _t := 0.0


func _ready() -> void:
	_base = _light.light_energy


func _process(delta: float) -> void:
	_t += delta
	_light.light_energy = _base * (0.8 + 0.25 * sin(_t * 2.5))
