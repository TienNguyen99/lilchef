class_name PixelTree
extends Node3D
## Cây vẽ pixel (PixelLab). Ẩn mesh cũ, hiện Sprite3D đứng thay.
## Variant -1 = tự chọn theo vị trí (mỗi cây một kiểu, không đổi giữa các lần chơi).

const TEXTURES: Array[Texture2D] = [
	preload("res://assets/world/village/sprites/oak_a.png"),
	preload("res://assets/world/village/sprites/oak_b.png"),
	preload("res://assets/world/village/sprites/pine_a.png"),
	preload("res://assets/world/village/sprites/pine_b.png"),
	preload("res://assets/world/village/sprites/oak_a.png"),
	preload("res://assets/world/village/sprites/blossom.png"),
	preload("res://assets/world/village/sprites/oak_b.png"),
	preload("res://assets/world/village/sprites/autumn.png"),
]

@export_range(-1, 7) var variant := -1


func _ready() -> void:
	for n in get_children():
		if n is MeshInstance3D:
			n.visible = false
	var i := variant
	if i < 0:
		var p := global_position
		i = absi(int(p.x * 7.13 + p.z * 3.71)) % TEXTURES.size()
	var s := Sprite3D.new()
	s.set_meta(&"sway", 1.0)   # đung đưa theo gió (world_sprite)
	s.texture = TEXTURES[i]
	# theo mùa: xuân cây nào cũng ra hoa, thu lá vàng đỏ, đông chỉ còn thông
	var gs := get_node_or_null(^"/root/GameState")
	var season: String = gs.season() if gs else "summer"
	match season:
		"spring":
			if i % 2 == 0:
				s.texture = TEXTURES[5]
		"autumn":
			if i != 2 and i != 3:
				s.texture = TEXTURES[7]
		"winter":
			s.texture = PixelSwap.seasonal(TEXTURES[2 + i % 2], self)
	# cây 84px ở 0.036 cao ~3 m, chân chạm đất (GroundSprite)
	GroundSprite.apply(s, s.texture)
	add_child(s)
