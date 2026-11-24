class_name FireworkPit
extends Node3D
## Một hạt pháo boss nhả ra. Dây ngòi nối từ hạt về boss, đốm lửa chạy dọc dây về phía boss.
## Hình dáng chỉnh trong firework_pit.tscn (Seed = hạt, Fuse = dây ngòi, Spark = đốm lửa).

@export var fuse_dead_color := Color(0.22, 0.2, 0.19)
## Đốm lửa nhảy lên xuống bao nhiêu
@export var spark_bob := 0.08
## Độ cao hai đầu dây (ở hạt / ở boss)
@export var fuse_height := Vector2(0.3, 0.7)

@onready var _seed: MeshInstance3D = $Seed
@onready var _fuse: MeshInstance3D = $Fuse
@onready var _spark: Node3D = $Spark
@onready var _glow: OmniLight3D = $Glow

## 0 = đốm lửa ở hạt, 1 = đã chạy tới boss
var progress := 0.0
var lit := true
var _fuse_mat: StandardMaterial3D


func _ready() -> void:
	# mỗi hạt một vật liệu dây riêng (dập ngòi đổi màu không ảnh hưởng hạt khác)
	_fuse_mat = (_fuse.get_surface_override_material(0) as StandardMaterial3D).duplicate()
	_fuse.set_surface_override_material(0, _fuse_mat)
	_fuse.top_level = true
	_spark.top_level = true


## Kéo dây từ hạt tới `to` (chỗ boss đứng) và đặt đốm lửa theo progress.
func update_fuse(to: Vector3) -> void:
	var a := global_position + Vector3.UP * fuse_height.x
	var b := to + Vector3.UP * fuse_height.y
	var d := b - a
	var len := d.length()
	if len < 0.05:
		return
	var y := d / len
	var x := y.cross(Vector3.UP)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	var z := x.cross(y)
	_fuse.global_transform = Transform3D(Basis(x, y * len, z), a + d * 0.5)
	_spark.visible = lit
	if lit:
		var bob := sin(Time.get_ticks_msec() * 0.03) * spark_bob
		_spark.global_position = a.lerp(b, clampf(progress, 0.0, 1.0)) + Vector3.UP * bob


## Bị chém trúng nhưng chưa vỡ: rung + toé lửa.
func hit() -> void:
	var tw := create_tween()
	tw.tween_property(_seed, "scale", Vector3(1.35, 0.7, 1.35), 0.06)
	tw.tween_property(_seed, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	FX.sparks(get_parent(), global_position + Vector3.UP * 0.4, Color(1, 0.75, 0.35), 12, 3.0, 0.3)


## Vỡ hạt, dập ngòi.
func snuff() -> void:
	lit = false
	_spark.visible = false
	_fuse_mat.emission_enabled = false
	_fuse_mat.albedo_color = fuse_dead_color
	FX.explosion(get_parent(), global_position, 1.3, Color(1, 0.9, 0.6), Color(1, 0.5, 0.2))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_seed, "scale", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_glow, "light_energy", 0.0, 0.3)
	# dây tắt nằm lại một lúc rồi biến mất
	tw.chain().tween_interval(2.0)
	tw.chain().tween_callback(_fuse.hide)


## Đốm lửa chạy tới boss: cháy rụi.
func burn_out() -> void:
	lit = false
	FX.sparks(get_parent(), _spark.global_position, Color(1, 0.8, 0.3), 20, 4.0, 0.4)
	queue_free()
