class_name CherryBombFX
extends Node3D
## Hiệu ứng nổ kiểu bom (Anh Đào Nổ, mưa bom của boss, hạt pháo...):
## khói đen cuộn bốc lên + mặt đất nám đen vài giây rồi nhạt dần.
## Chỉnh trong cherry_bomb_fx.tscn: node Smoke (hạt khói), node Char (vết nám, dùng scorch.gdshader).
## Gọi từ code: FX.bomb(parent, vị_trí, bán_kính).

## Bán kính vụ nổ (mét) — khói và vết nám co giãn theo
@export var radius := 1.6
## Vết nám đen giữ bao lâu (giây) trước khi nhạt hẳn
@export var char_time := 5.0
## Vết nứt còn đỏ nóng trong bao lâu (giây)
@export var hot_time := 0.9

## Tối đa đám khói bom cùng lúc: nổ dây chuyền cả chục quả thì các quả sau chỉ để vết nám, không khói
const MAX_SMOKE := 2
static var _smoke_alive := 0

@onready var _smoke: GPUParticles3D = $Smoke
@onready var _char: MeshInstance3D = $Char


func _ready() -> void:
	var k := radius / 1.6
	if _smoke_alive >= MAX_SMOKE:
		_smoke.emitting = false
		_smoke.visible = false
	else:
		_smoke_alive += 1
		get_tree().create_timer(_smoke.lifetime).timeout.connect(func(): _smoke_alive -= 1)
		_smoke.scale = Vector3.ONE * clampf(k, 0.6, 1.15)
		_smoke.amount_ratio = clampf(0.3 + k * 0.3, 0.3, 0.6)
		_smoke.restart()
		_smoke.emitting = true
	_char.scale = Vector3(radius, 1.0, radius)
	_char.rotation.y = randf() * TAU
	var mat := (_char.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	_char.material_override = mat
	mat.set_shader_parameter("seed", randf() * 100.0)
	mat.set_shader_parameter("cracks", float(randi_range(6, 9)))
	mat.set_shader_parameter("radius_m", radius)
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("heat", v), 1.0, 0.0, hot_time).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(char_time - hot_time - 1.2, 0.1))
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 1.2)
	var life := maxf(char_time, _smoke.lifetime + 0.2)
	get_tree().create_timer(life).timeout.connect(queue_free)
