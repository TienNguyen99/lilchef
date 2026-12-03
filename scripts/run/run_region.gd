class_name RunRegion
extends Node3D
## Một vùng săn (vd. Rừng Pháo Hoa). Scene vùng chứa phần cảnh bao quanh mọi khu: rừng cây, bụi,
## thảm cỏ, phấn hoa, bầu trời. Bố cục giữa sân của từng khu nằm ở các scene trong "Layouts".
## Thêm bố cục mới: nhân bản một file trong scenes/run/layouts/, kéo cột đá, rồi thêm vào mảng Layouts.

@export var region_name := "Firework Grove"
## Trời + sương của vùng (thay cho bầu trời hầm bếp)
@export var environment: Environment
## Vật liệu nền cỏ (shader grass_ground) cho mặt đất giữa sân
@export var ground_material: ShaderMaterial
@export var sun_rotation := Vector3(-40, 148, 0)   # nắng từ sau cảnh: bóng đổ về phía camera
## Màu nắng theo loại khu (khu nào không có trong bảng dùng "default")
@export var sun_colors := {
	"default": Color(1.0, 0.88, 0.7), "boss": Color(1.0, 0.74, 0.58), "elite": Color(0.85, 0.7, 1.0),
	"camp": Color(1.0, 0.75, 0.45), "pantry": Color(0.85, 1.0, 0.8)}
## Các bố cục giữa sân (cột đá...), mỗi khu chọn một bố cục theo vị trí trên bản đồ
@export var layouts: Array[PackedScene] = []
@export var boss_arena: PackedScene
## Cây nguyên liệu có thể mọc trong vùng: mã -> scene
@export var ingredient_trees := {}
