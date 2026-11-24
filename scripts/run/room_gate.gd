class_name RoomGate
extends Node3D
## Cổng gỗ giữa hai khu. Khoá (màn gai đỏ) khi còn quái, mở bật hai cánh khi dọn sạch.
## Hình dáng chỉnh trong room_gate.tscn (cổng cao) / room_gate_low.tscn (hàng rào thấp phía camera).
## FloorRun gọi setup() để ghi loại khu phía sau cổng, set_open() để mở / đóng.

## Màu đèn khi cổng đang khoá
@export var locked_color := Color(1.0, 0.25, 0.15)
## Độ mờ màn gai khi khoá
@export_range(0.0, 1.0) var veil_alpha := 0.35
## Góc mở của mỗi cánh (độ)
@export var open_angle := 105.0

@onready var _hinge_l: Node3D = $HingeL
@onready var _hinge_r: Node3D = $HingeR
@onready var _veil: MeshInstance3D = $Veil
@onready var _light: OmniLight3D = $Light
@onready var _label: Label3D = $Label
@onready var _icon: Sprite3D = $Icon
var _veil_mat: StandardMaterial3D
var _open_color := Color.WHITE


func _ready() -> void:
	# mỗi cổng một vật liệu màn riêng (mờ dần độc lập)
	_veil_mat = (_veil.material_override as StandardMaterial3D).duplicate()
	_veil.material_override = _veil_mat


## Ghi icon + tên + màu của khu phía sau cổng.
func setup(icon: Texture2D, room_name: String, color: Color) -> void:
	_icon.texture = icon
	_icon.modulate = color
	_label.text = room_name
	_label.modulate = color
	_open_color = color


## Mở / đóng. animate = true: hai cánh bật ra có nảy, bụi + lấp lánh, nhãn nhún lên.
func set_open(open: bool, animate := false) -> void:
	_light.light_color = _open_color if open else locked_color
	var ang := deg_to_rad(open_angle) if open else 0.0
	if animate and open:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_hinge_l, "rotation:y", ang, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_hinge_r, "rotation:y", -ang, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
		tw.tween_property(_veil_mat, "albedo_color:a", 0.0, 0.4)
		var iy := _icon.position.y
		tw.tween_property(_icon, "position:y", iy + 0.35, 0.25).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_property(_icon, "position:y", iy, 0.3).set_trans(Tween.TRANS_BOUNCE)
		var root := get_parent()
		FX.sparks(root, position + Vector3.UP * 0.2, Color(0.6, 0.5, 0.35), 18, 2.5, 0.7, true)
		FX.sparks(root, position + Vector3.UP * 1.5, _open_color, 20, 3.0, 0.6)
	else:
		_hinge_l.rotation.y = ang
		_hinge_r.rotation.y = -ang
		_veil_mat.albedo_color.a = 0.0 if open else veil_alpha
