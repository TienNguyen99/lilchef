class_name BossShield
extends Node3D
## Bong bóng khiên quanh boss (mọi máy). Bám theo boss trong horde; floor_run gửi tỉ lệ khiên.
## Hình + vật liệu nằm trong scenes/fx/boss_shield.tscn (chỉnh cỡ / màu trong Inspector).

@export var mesh: MeshInstance3D
var horde: HordeManager
var idx := -1
var frac := 1.0
var _flash := 0.0
var _fade := 0.0
var _breaking := false


func setup(h: HordeManager, i: int, col: Color) -> void:
	horde = h
	idx = i
	_mat().set_shader_parameter(&"tint", col)


func _mat() -> ShaderMaterial:
	return mesh.get_surface_override_material(0) as ShaderMaterial


func set_frac(f: float) -> void:
	if f < frac - 0.001:
		_flash = 1.0
	frac = f


func shatter() -> void:
	_breaking = true
	_flash = 1.0


func _process(delta: float) -> void:
	if horde and idx >= 0 and idx < horde.pos.size():
		var p: Vector2 = horde.pos[idx]
		global_position = Vector3(p.x, 0.0, p.y)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	if _breaking:
		_fade -= delta * 3.0
		scale = Vector3.ONE * (1.0 + (1.0 - maxf(_fade, 0.0)) * 0.25)
		if _fade <= 0.0:
			queue_free()
	else:
		_fade = minf(_fade + delta * 2.5, 1.0)
	var m := _mat()
	m.set_shader_parameter(&"crack", clampf(1.0 - frac, 0.0, 1.0))
	m.set_shader_parameter(&"flash", _flash)
	m.set_shader_parameter(&"fade", clampf(_fade, 0.0, 1.0))
