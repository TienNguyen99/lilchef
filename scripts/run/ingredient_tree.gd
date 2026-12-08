@tool
class_name IngredientTree
extends Node3D
## Cây nguyên liệu chặt được (Cây Pháo Hoa, Ruộng Bắp Sấm...). Chặt đủ số nhát thì nổ, văng nguyên liệu.
## Bật "Golden" trong Inspector để xem bản cây vàng ngay trong editor.
## Cấu trúc scene: Canopy (phần rung + nổ tung) > Leaves (tán lá) + Fruits (quả), Light, Sparkles, Label.

## Loại nguyên liệu rơi ra: "firework" (Anh Đào Nổ) / "thunder" (Bắp Sấm)
@export var kind := "firework"
@export var display_name := "Firework Tree"
## Số nhát chặt (cây thường / cây vàng)
@export var hp := 4
@export var golden_hp := 6
@export var golden := false:
	set(v):
		golden = v
		_apply()
## Style 2D pixel: có sprite thì ẩn khối 3D (thân, tán, quả) và vẽ sprite này trong Canopy (vẫn rung / nổ như cũ)
@export var sprite: Texture2D
@export_group("Golden look")
@export var golden_fruit_material: Material
## Để trống nếu tán lá không đổi màu khi là cây vàng
@export var golden_leaf_material: Material
@export var golden_light_color := Color(1.0, 0.8, 0.2)

var _fruit_mat: Material
var _leaf_mat: Material
var _light_col: Color


var _spr: Sprite3D


func _ready() -> void:
	if sprite and not Engine.is_editor_hint():
		for m in find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visible = false
		_spr = GroundSprite.make(sprite)
		$Canopy.add_child(_spr)
		_spr.position.y = -($Canopy as Node3D).position.y   # chân sprite chạm đất
	var f := get_node_or_null("Canopy/Fruits")
	if f and f.get_child_count() > 0:
		_fruit_mat = (f.get_child(0) as MeshInstance3D).material_override
	var l := get_node_or_null("Canopy/Leaves")
	if l and l.get_child_count() > 0:
		_leaf_mat = (l.get_child(0) as MeshInstance3D).material_override
	_light_col = ($Light as OmniLight3D).light_color
	_apply()
	if golden and not Engine.is_editor_hint():
		var tw := $Light.create_tween().set_loops()
		tw.tween_property($Light, "light_energy", 2.4, 0.6)
		tw.tween_property($Light, "light_energy", 1.2, 0.6)


func max_hp() -> int:
	return golden_hp if golden else hp


func _apply() -> void:
	if not is_node_ready():
		return
	for n in $Canopy/Fruits.get_children():
		(n as MeshInstance3D).material_override = golden_fruit_material if golden and golden_fruit_material else _fruit_mat
	if golden_leaf_material:
		for n in $Canopy/Leaves.get_children():
			(n as MeshInstance3D).material_override = golden_leaf_material if golden else _leaf_mat
	var lt: OmniLight3D = $Light
	lt.light_color = golden_light_color if golden else _light_col
	lt.light_energy = 1.6 if golden else 0.8
	if _spr:
		_spr.modulate = Color(1.0, 0.86, 0.35) if golden else Color.WHITE   # cây vàng: ánh vàng
	$Sparkles.visible = golden
	$Sparkles.emitting = golden
	var lab: Label3D = $Label
	lab.text = ("Golden" if golden else "") + display_name
	lab.modulate = Color(1, 0.85, 0.35) if golden else Color(0.9, 1.0, 0.8)


## Tên cây chỉ hiện khi đầu bếp đứng gần (user 2026-12-06: chữ lơ lửng khắp sân rối mắt)
const LABEL_NEAR := 3.5
func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 10 != 0:
		return
	var lab := get_node_or_null(^"Label") as Label3D
	var hg := get_tree().get_first_node_in_group(&"horde_game")
	if lab == null or hg == null:
		return
	var lp: Node3D = hg.call(&"local_player")
	lab.visible = lp != null and lp.global_position.distance_to(global_position) < LABEL_NEAR
