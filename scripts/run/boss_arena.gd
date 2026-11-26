class_name BossArena
extends Node3D
## Sân boss (Bãi Pháo Tàn): vết nứt dung nham thở sáng / tối, sạp hội cháy dở, tàn lửa bay.
## Kéo thả sạp (BurntStall) trong boss_arena.tscn để đổi bố cục. Màu trời / sương / cỏ khi vào sân boss
## chỉnh ở nhóm "Mood" trong Inspector, FloorRun áp lên khi vào phòng boss và trả lại khi rời đi.

@export_multiline var banner := "MOLTEN BLAST CHERRY\nswallowed the page: Firework Festival"
@export var banner_color := Color(1.0, 0.45, 0.3)
@export var banner_delay := 1.8
@export var boss_name := "Molten Blast Cherry"
## Loại quái dùng làm boss (chỉ số trong HordeManager.TYPES). -1 = ngẫu nhiên như lính thường.
@export var boss_kind := -1
## Các phase của boss theo % máu (BossPhase, máu giảm dần). Thanh máu vẽ vạch ở mốc mỗi phase.
@export var phases: Array[BossPhase] = []
@export_group("Poise")
## Thế cần để boss gục lần đầu; mỗi lần gục sau cần thêm `poise_grow` lần
@export var poise_max := 100.0
@export var poise_grow := 0.45
## Thế tự tụt (điểm / giây) sau `poise_decay_delay` giây không trúng đòn
@export var poise_decay := 14.0
@export var poise_decay_delay := 1.5
@export var stagger_time := 4.0
## Boss gục nhận thêm sát thương (1.5 = +50%)
@export var stagger_dmg_mult := 1.5
## Mặt sàn sân boss (đá phiến cháy sém). Để trống = giữ sàn cỏ của vùng.
@export var ground_material: Material
## Ẩn bớt node của vùng khi vào sân boss (tên node con trong scene vùng, vd. cỏ, bụi, phấn hoa)
@export var hide_region_nodes: Array[String] = ["Grass", "Bushes", "Pollen"]
@export_group("Mood")
@export var sky_top := Color(0.28, 0.2, 0.26)
@export var sky_horizon := Color(1.0, 0.6, 0.4)
@export var fog_density := 0.009
@export var fog_albedo := Color(1.0, 0.78, 0.62)
@export var grass_a := Color(0.4, 0.44, 0.24)
@export var grass_b := Color(0.22, 0.24, 0.14)
@export var dirt_amount := 0.6
## Độ sáng nắng / trăng khi vào sân boss (thấp = tối, tương phản hơn)
@export var sun_energy := 0.55
@export_group("Lava crack")
@export var heat_min := 0.35
@export var heat_max := 1.0
@export var breath_time := 1.1
## Màu nứt dung nham khi boss nổi giận (dưới 50% máu)
@export var enraged_glow := Color(1.0, 0.25, 0.08)
@export var enraged_fog_albedo := Color(1.0, 0.62, 0.48)

@onready var _crack: MeshInstance3D = $LavaCrack


func _ready() -> void:
	# vật liệu riêng cho sân này (nổi giận đổi màu không ảnh hưởng file vật liệu gốc)
	var cm := (_crack.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	_crack.material_override = cm
	var tw := create_tween().set_loops()
	tw.tween_method(func(v: float): cm.set_shader_parameter("heat", v), heat_min, heat_max, breath_time).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(v: float): cm.set_shader_parameter("heat", v), heat_max, heat_min, breath_time).set_trans(Tween.TRANS_SINE)
	# đèn lồng trên các sạp đung đưa
	for lan in find_children("Lantern", "Node3D", true, false):
		var t := 1.0 + randf()
		var lt := lan.create_tween().set_loops()
		lt.tween_property(lan, "rotation:z", 0.25, t).set_trans(Tween.TRANS_SINE)
		lt.tween_property(lan, "rotation:z", -0.25, t).set_trans(Tween.TRANS_SINE)


## Các cơ chế boss đang gắn (node con kiểu BossMechanic, vd. FusePits).
func mechanics() -> Array[BossMechanic]:
	var out: Array[BossMechanic] = []
	for c in get_children():
		if c is BossMechanic:
			out.append(c)
	return out


## Boss nổi giận: vết nứt đỏ gắt hơn.
func enrage() -> void:
	(_crack.material_override as ShaderMaterial).set_shader_parameter("glow", enraged_glow)
