extends Node3D
## Giá dụng cụ: chọn 2 dụng cụ mang theo đi săn ([E] dụng cụ chính, [R] dụng cụ phụ).

@onready var _label: Label3D = $Label
@onready var _main_icon: Sprite3D = $MainIcon
@onready var _sub_icon: Sprite3D = $SubIcon


## Hiện 2 dụng cụ đang mang (mã dụng cụ, vd. "cleaver", "pan").
func show_loadout(main_id: String, sub_id: String) -> void:
	_main_icon.texture = Icons.weapon_cur(main_id)
	_sub_icon.texture = Icons.weapon_cur(sub_id)
	_label.text = "Tool Rack\n%s + %s" % [Player.WEAPON_INFO[main_id].name, Player.WEAPON_INFO[sub_id].name]


func sparkle() -> void:
	FX.sparks(get_tree().current_scene, global_position + Vector3.UP * 1.4, Color(1, 0.9, 0.6), 14, 2.5, 0.4)
