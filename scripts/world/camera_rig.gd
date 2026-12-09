extends Node3D
## Camera góc nghiêng cố định kiểu HD-2D, bám theo người chơi mượt mà, có rung màn hình.

@export var target_path: NodePath
@export var follow_speed := 6.0
@export var look_ahead := 1.2
## Giới hạn vùng camera (để không lộ mép bản đồ)
@export var bounds := Rect2(-8, -5, 16, 10)
## Chống rung pixel: zoom sao cho 1 pixel ảnh (texel_m) = đúng n pixel màn hình, và vị trí camera
## làm tròn theo lưới pixel màn hình (camera vẫn bám mượt, chỉ hiển thị nhảy nguyên pixel).
@export var pixel_perfect := false
@export var texel_m := 0.036
## Chiều cao màn hình (px) cho mỗi bậc phóng: n = round(chiều cao / px_per_step)
@export var px_per_step := 320.0

@onready var cam: Camera3D = $Camera3D

var _target: Node3D
## true = có code khác điều khiển vị trí (vd trượt màn hình khi sang khu mới): bỏ bám theo
var hold := false
var _trauma := 0.0
var _base_cam_pos: Vector3
var _noise := FastNoiseLite.new()
var _t := 0.0
## vị trí bám mượt (chưa làm tròn)
var _smooth := Vector3.ZERO
var _px_m := 0.012


func _ready() -> void:
	add_to_group(&"camera_rig")
	_target = get_node_or_null(target_path)
	_base_cam_pos = cam.position
	_noise.frequency = 2.0
	if _target:
		global_position = _target.global_position
	_smooth = global_position


func set_target(node: Node3D) -> void:
	_target = node
	global_position = node.global_position
	_smooth = global_position


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if pixel_perfect:
		_fit_zoom()
	if is_instance_valid(_target) and not hold:
		var goal := _target.global_position
		if _target is Player:
			goal += (_target as Player).velocity * 0.12 * look_ahead
		goal.x = clampf(goal.x, bounds.position.x, bounds.end.x)
		goal.z = clampf(goal.z, bounds.position.y, bounds.end.y)
		goal.y = 0.0
		_smooth = _smooth.lerp(goal, 1.0 - exp(-follow_speed * delta))
		global_position = _snap(_smooth) if pixel_perfect else _smooth
	else:
		_smooth = global_position   # code khác đang giữ camera (trượt màn hình): bám lại từ chỗ đó
	_trauma = move_toward(_trauma, 0.0, delta * 1.8)
	var s := _trauma * _trauma
	cam.position = _base_cam_pos + Vector3(
			_noise.get_noise_2d(_t * 40.0, 0.0),
			_noise.get_noise_2d(0.0, _t * 40.0), 0.0) * s * 0.6


## Zoom nguyên bậc: kích thước camera trực giao = chiều cao màn hình x texel_m / n
func _fit_zoom() -> void:
	var vp := get_viewport()
	var h := float(vp.size.y) if vp is Window else vp.get_visible_rect().size.y
	var n := maxf(1.0, roundf(h / px_per_step))
	for a in OS.get_cmdline_user_args():   # thử: --cam-n=1 nhìn toàn cảnh
		if a.begins_with("--cam-n="):
			n = float(a.get_slice("=", 1))
	cam.size = h * texel_m / n
	_px_m = texel_m / n


## Làm tròn theo lưới pixel màn hình: x theo 1 px, z theo 1 px chia sin(góc nghiêng) (mặt đất bị nhìn nghiêng)
func _snap(p: Vector3) -> Vector3:
	var sin_e := absf(cam.global_basis.z.y)
	var sz := _px_m / maxf(sin_e, 0.1)
	return Vector3(roundf(p.x / _px_m) * _px_m, p.y, roundf(p.z / sz) * sz)
