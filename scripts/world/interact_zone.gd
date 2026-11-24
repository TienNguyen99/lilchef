class_name InteractZone
extends Area3D
## Vùng tương tác: người chơi bước vào thì báo cho màn chơi biết đang đứng gần node cha
## (nhà, cổng, giá dụng cụ...). Kéo thả, đổi kích thước CollisionShape3D con trong editor.

signal player_entered(target: Node)
signal player_exited(target: Node)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2   # lớp "player"
	monitorable = false
	body_entered.connect(func(b: Node):
		if b.is_in_group(&"player"):
			player_entered.emit(get_parent()))
	body_exited.connect(func(b: Node):
		if b.is_in_group(&"player"):
			player_exited.emit(get_parent()))
