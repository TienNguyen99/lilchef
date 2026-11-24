class_name IngredientData
extends Resource
## Một loại nguyên liệu săn được từ quái vật.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D
## Độ nguy hiểm 1..5 sao
@export_range(1, 5) var danger_level: int = 1
@export var color: Color = Color.WHITE

@export_group("Sơ chế")
## Tên thao tác sơ chế hiện trong UI nấu ăn
@export var prep_name: String = "Prep"
@export_multiline var prep_hint: String
## Tốc độ kim chạy (vòng/giây)
@export var prep_speed: float = 1.0
## Độ rộng vùng an toàn (0..1)
@export_range(0.05, 0.6) var prep_zone_size: float = 0.2
## Số lần phải bấm trúng liên tiếp
@export_range(1, 5) var prep_hits: int = 1
## Hậu quả khi sơ chế hỏng: &"explode" hoặc &"shock"
@export var fail_effect: StringName = &"explode"
