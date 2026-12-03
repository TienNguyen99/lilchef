class_name VillagePot
extends Node3D
## Nồi Làng (GAME_DESIGN 7.2): đứng gần bấm [E] mở bảng nấu món bí mật.
## Mọi chuyển động nằm trong village_pot.tscn: AnimationPlayer "Anim" (boil lặp, burst khi nấu),
## GPUParticles3D "Steam" (hơi) và "Burst" (bắn khi nấu). Script chỉ chọn màu và gọi animation.

## Màu hạt khi tìm ra món bí mật / khi nấu hỏng
@export var found_color := Color(1, 0.85, 0.35)
@export var miss_color := Color(0.6, 0.65, 0.7)

@onready var _anim: AnimationPlayer = $Anim
@onready var _burst: GPUParticles3D = $Burst


## Nấu xong: phun hạt + nảy nồi. found = ra món bí mật
func burst(found: bool) -> void:
	var pm := _burst.process_material as ParticleProcessMaterial
	if pm:
		pm.color = found_color if found else miss_color
	_burst.amount_ratio = 1.0 if found else 0.4
	_anim.stop()
	_anim.play(&"burst")
	_anim.queue(&"boil")
