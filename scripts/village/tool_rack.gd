extends Node3D
## Giá dụng cụ: chọn 2 dụng cụ mang theo đi săn ([E] dụng cụ chính, [R] dụng cụ phụ).

@onready var _label: Label3D = $Label


func show_loadout(main_text: String, sub_text: String) -> void:
	_label.text = "🗡 Tool Rack\n%s + %s" % [main_text, sub_text]


func sparkle() -> void:
	FX.sparks(get_tree().current_scene, global_position + Vector3.UP * 1.4, Color(1, 0.9, 0.6), 14, 2.5, 0.4)
