extends Node3D
## Cổng Thám Hiểm: vòm đá có màn sáng gợn sóng. Bước vào vùng tương tác + [E] để đi săn.

## Scene vùng săn sẽ mở khi đi qua cổng
@export_file("*.tscn") var hunt_scene := "res://scenes/horde_test.tscn"
@export var prompt := "[E] Go hunting: Firework Grove"

@onready var _veil: MeshInstance3D = $Veil
var _mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	# vật liệu riêng cho cổng này để gợn sáng không ảnh hưởng cổng khác
	_mat = (_veil.material_override as StandardMaterial3D).duplicate()
	_veil.material_override = _mat


func _process(delta: float) -> void:
	_t += delta
	_mat.albedo_color.a = 0.45 + 0.2 * sin(_t * 2.5)
