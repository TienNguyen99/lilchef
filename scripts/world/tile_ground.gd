@tool
class_name TileGround
extends Node3D
## Nền tô bằng TileMap: mở ground_scene (Node2D có các TileMapLayer) trong editor, tô bằng cọ Terrain,
## nền 3D tự cập nhật. TileMap vẽ vào SubViewport rồi trải lên mặt đất, 1 px = texel_m mét (không phóng to).
## Trục z kéo giãn 1/sin(góc camera) để ô vuông trên ảnh vẫn vuông trên màn hình (camera nghiêng 52°),
## nhờ vậy mỗi pixel nền đúng n x n pixel màn hình, hết rung khi camera trượt.
## Ô ở lớp water_layer (tô bằng terrain Water) được chặn bằng hộp va chạm.

@export var ground_scene: PackedScene:
	set(v):
		ground_scene = v
		_rebuild.call_deferred()
## Góc trên trái của ảnh nền (x, z) mét
@export var origin := Vector2(-20.16, -18.27)
@export var texel_m := 0.036
## 1 / sin(góc nghiêng camera): 1 / 0.788 cho camera làng
@export var z_stretch := 1.269
@export var water_layer := "Water"
## -1 = mọi ô của lớp nước
@export var water_source := -1
## Vẽ lại nền theo phong cách Grim (đá lát, bùn rêu; shaders/grim_village_ground.gdshader): ảnh TileMap
## chỉ còn là bản đồ vùng. Tắt để thấy ô tile gốc.
@export var grim := true:
	set(v):
		grim = v
		_rebuild.call_deferred()

var _vp: SubViewport
var _mesh: MeshInstance3D
var _body: StaticBody3D


func _ready() -> void:
	_rebuild()


## Mét theo trục z của một pixel nền
func z_m() -> float:
	return texel_m * z_stretch


## Ô (cột, hàng) -> tâm ô trong thế giới
func cell_to_world(c: Vector2i, tile := 32) -> Vector3:
	return Vector3(origin.x + (c.x + 0.5) * tile * texel_m, 0.0, origin.y + (c.y + 0.5) * tile * z_m())


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for n in [_vp, _mesh, _body]:
		if is_instance_valid(n):
			n.queue_free()
	if ground_scene == null:
		return
	var g := ground_scene.instantiate() as Node2D
	var rect := Rect2i()
	var first := true
	for l in g.get_children():
		if l is TileMapLayer and not (l as TileMapLayer).get_used_cells().is_empty():
			var r := (l as TileMapLayer).get_used_rect()
			rect = r if first else rect.merge(r)
			first = false
	var tile := 32
	if first:
		g.free()
		return
	var px := Vector2i(rect.end.x * tile, rect.end.y * tile)   # luôn tính từ ô (0, 0)
	_vp = SubViewport.new()
	_vp.size = px
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.add_child(g)
	add_child(_vp)
	_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(px.x * texel_m, px.y * z_m())
	_mesh.mesh = pm
	_mesh.position = Vector3(origin.x + pm.size.x * 0.5, 0.0, origin.y + pm.size.y * 0.5)
	if grim:
		var gm := ShaderMaterial.new()
		gm.shader = preload("res://shaders/grim_village_ground.gdshader")
		gm.set_shader_parameter(&"region", _vp.get_texture())
		_mesh.material_override = gm
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _vp.get_texture()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		mat.roughness = 1.0
		_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	if not Engine.is_editor_hint():
		_water_walls(g.get_node_or_null(water_layer) as TileMapLayer, tile)
		for n in g.find_children("*", "", true, false):
			if n.has_method(&"water_outline"):
				_outline_walls(n.call(&"water_outline"))


## Hộp va chạm cho nước: gộp các ô nước liền nhau trên một hàng thành một hộp
func _water_walls(layer: TileMapLayer, tile: int) -> void:
	if layer == null:
		return
	_body = StaticBody3D.new()
	add_child(_body)
	var rows := {}
	for c in (layer.get_used_cells() if water_source < 0 else layer.get_used_cells_by_id(water_source)):
		if not rows.has(c.y):
			rows[c.y] = []
		rows[c.y].append(c.x)
	for y in rows:
		var xs: Array = rows[y]
		xs.sort()
		var s: int = xs[0]
		var p: int = s
		for i in range(1, xs.size() + 1):
			if i < xs.size() and xs[i] == p + 1:
				p = xs[i]
				continue
			var a := cell_to_world(Vector2i(s, y), tile)
			var b := cell_to_world(Vector2i(p, y), tile)
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			# lùi 0.3 m hai đầu hàng để đứng sát mép bờ được (giữa các hàng liền nhau, không hở)
			box.size = Vector3((p - s + 1) * tile * texel_m - 0.6, 2.0, tile * z_m())
			cs.shape = box
			cs.position = (a + b) * 0.5 + Vector3(0, 1.0, 0)
			_body.add_child(cs)
			if i < xs.size():
				s = xs[i]
				p = s


## Tường mỏng dọc mép hồ vẽ theo pixel (LakeShape): mỗi đoạn mép là một hộp
func _outline_walls(px: PackedVector2Array) -> void:
	if px.size() < 3:
		return
	if not is_instance_valid(_body):
		_body = StaticBody3D.new()
		add_child(_body)
	var w := PackedVector3Array()
	for p in px:
		w.append(Vector3(origin.x + p.x * texel_m, 0.0, origin.y + p.y * z_m()))
	for i in w.size():
		var a := w[i]
		var b := w[(i + 1) % w.size()]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b) + 0.1, 2.0, 0.3)
		cs.shape = box
		cs.position = (a + b) * 0.5 + Vector3(0, 1.0, 0)
		cs.rotation.y = -atan2(b.z - a.z, b.x - a.x)
		_body.add_child(cs)
