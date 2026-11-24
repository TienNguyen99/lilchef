class_name RoomLayout
extends Node3D
## Bố cục giữa sân của một khu: các cột đá (con của node "Pillars") và đồ trang trí tuỳ ý.
## Quái tự né các cột đá; kéo cột đi đâu thì quái né ở đó.

## Bán kính né của mỗi cột (mét)
@export var pillar_radius := 0.75


## Vị trí các cột cho bầy quái: (x, z, bán kính)
func pillar_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var root := get_node_or_null("Pillars")
	if root:
		for p in root.get_children():
			var n := p as Node3D
			out.append(Vector3(n.global_position.x, n.global_position.z, pillar_radius * n.scale.x))
	return out
