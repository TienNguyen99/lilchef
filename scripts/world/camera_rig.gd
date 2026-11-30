extends Node3D
## Camera góc nghiêng cố định kiểu HD-2D, bám theo người chơi mượt mà, có rung màn hình.

@export var target_path: NodePath
@export var follow_speed := 6.0
@export var look_ahead := 1.2
## Giới hạn vùng camera (để không lộ mép bản đồ)
@export var bounds := Rect2(-8, -5, 16, 10)

@onready var cam: Camera3D = $Camera3D

var _target: Node3D
## true = có code khác điều khiển vị trí (vd trượt màn hình khi sang khu mới): bỏ bám theo
var hold := false
var _trauma := 0.0
var _base_cam_pos: Vector3
var _noise := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	add_to_group(&"camera_rig")
	_target = get_node_or_null(target_path)
	_base_cam_pos = cam.position
	_noise.frequency = 2.0
	if _target:
		global_position = _target.global_position


func set_target(node: Node3D) -> void:
	_target = node
	global_position = node.global_position


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_target) and not hold:
		var goal := _target.global_position
		if _target is Player:
			goal += (_target as Player).velocity * 0.12 * look_ahead
		goal.x = clampf(goal.x, bounds.position.x, bounds.end.x)
		goal.z = clampf(goal.z, bounds.position.y, bounds.end.y)
		goal.y = 0.0
		global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	_trauma = move_toward(_trauma, 0.0, delta * 1.8)
	var s := _trauma * _trauma
	cam.position = _base_cam_pos + Vector3(
			_noise.get_noise_2d(_t * 40.0, 0.0),
			_noise.get_noise_2d(0.0, _t * 40.0), 0.0) * s * 0.6
