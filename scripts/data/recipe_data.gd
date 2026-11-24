class_name RecipeData
extends Resource
## Một "thực đơn thất lạc" — tìm thấy bằng cách nấu thành công lần đầu.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Vùng đất nơi thực đơn này thất lạc
@export var region: String
@export var icon: Texture2D
## id nguyên liệu -> số lượng
@export var ingredients: Dictionary = {}
@export var heal: int = 0
## &"blast_step", &"thunder_blade" hoặc &"storm" (cả hai)
@export var buff_id: StringName
@export var buff_duration: float = 40.0
@export_multiline var buff_text: String
