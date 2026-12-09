class_name BossShield
extends Node3D
## Bong bóng khiên quanh boss (mọi máy). Bám theo boss trong horde; floor_run gửi tỉ lệ khiên.
## Hình + vật liệu nằm trong scenes/fx/boss_shield.tscn (chỉnh cỡ / màu trong Inspector).

@export var mesh: MeshInstance3D
## Vòng chạm đất (neo bong bóng vào nền)
@export var ground: MeshInstance3D
## Mảnh vỡ bắn ra khi khiên vỡ (GPUParticles3D trong scene)
@export var shards: GPUParticles3D
## Tia lửa toé ra mỗi lần khiên trúng đòn
@export var sparks: GPUParticles3D
## Tàn lửa bốc lên từ vết nứt, càng nứt càng nhiều
@export var embers: GPUParticles3D
var horde: HordeManager
var idx := -1
var frac := 1.0
var _flash := 0.0
var _fade := 0.0
var _breaking := false
var _shat := 0.0
var _hold := 0.0
## Khung chớp lúc vỡ: khiên trắng xoá, co lại một chút trước khi bung (giây)
@export var impact_hold := 0.09
## Vỡ hết bao nhiêu giây
@export var shatter_time := 0.7


func setup(h: HordeManager, i: int, col: Color) -> void:
	horde = h
	idx = i
	_mat().set_shader_parameter(&"tint", col)
	if ground:
		_gmat().set_shader_parameter(&"tint", col)
	for ps: GPUParticles3D in [shards, sparks, embers]:
		if ps:
			var pm := (ps.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
			pm.color = col.lerp(Color.WHITE, 0.35)
			ps.process_material = pm


func _mat() -> ShaderMaterial:
	return mesh.get_surface_override_material(0) as ShaderMaterial


func _gmat() -> ShaderMaterial:
	return ground.get_surface_override_material(0) as ShaderMaterial


func set_frac(f: float) -> void:
	if f < frac - 0.001:
		_flash = 1.0
		if sparks and not _breaking:
			sparks.restart()
	frac = f


func shatter() -> void:
	if _breaking:
		return
	_breaking = true
	_flash = 1.0
	_shat = 0.0
	_hold = impact_hold


## Sau khung chớp: bung mảnh + rung màn.
func _burst() -> void:
	scale = Vector3.ONE
	if shards:
		shards.restart()
	if sparks:
		sparks.amount_ratio = 1.0
		sparks.restart()
	GameState.shake(0.55)


func _process(delta: float) -> void:
	if horde and idx >= 0 and idx < horde.pos.size():
		var p: Vector2 = horde.pos[idx]
		global_position = Vector3(p.x, 0.0, p.y)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	if _breaking and _hold > 0.0:
		# khung chớp: trắng xoá, co lại (lấy đà) rồi mới bung
		_hold -= delta
		_flash = 1.0
		scale = Vector3.ONE * 0.92
		if _hold <= 0.0:
			_burst()
	elif _breaking:
		_shat += delta / shatter_time
		_mat().set_shader_parameter(&"shatter", clampf(_shat, 0.0, 1.0))
		if _shat >= 1.0:
			mesh.visible = false
		var tail := shards.lifetime / shatter_time if shards else 0.0
		if _shat >= 1.0 + tail:
			queue_free()
	else:
		_fade = minf(_fade + delta * 2.5, 1.0)
	if embers:
		embers.emitting = frac < 0.9 and not _breaking
		embers.amount_ratio = clampf((1.0 - frac) * 1.3, 0.15, 1.0)
	var m := _mat()
	m.set_shader_parameter(&"crack", clampf(1.0 - frac, 0.0, 1.0))
	m.set_shader_parameter(&"strain", 0.0 if _breaking else clampf((0.3 - frac) / 0.3, 0.0, 1.0))
	m.set_shader_parameter(&"flash", _flash)
	m.set_shader_parameter(&"fade", clampf(_fade, 0.0, 1.0))
	if ground:
		var gm := _gmat()
		gm.set_shader_parameter(&"flash", _flash)
		gm.set_shader_parameter(&"fade", clampf(_fade, 0.0, 1.0) * (1.0 - clampf(_shat * 2.0, 0.0, 1.0)))
