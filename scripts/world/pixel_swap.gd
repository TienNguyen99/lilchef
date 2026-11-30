class_name PixelSwap
extends Node3D
## Thay khối 3D (MeshInstance3D con, đệ quy) bằng sprite pixel đứng tại cùng chỗ.
## Gắn vào node cha (cột đá, bụi, tường đá, đá vụn). Mỗi khối lấy 1 texture theo băm vị trí.
## Cùng mật độ pixel với chef (0.045 m/px): luật style "mọi thứ nhìn thấy đều là pixel".

@export var textures: Array[Texture2D] = []
@export var pixel_size := 0.045
## Bỏ bớt khối (tường có rất nhiều tảng chồng nhau): chỉ giữ 1 trên `keep_every`
@export var keep_every := 1


func _ready() -> void:
	if textures.is_empty():
		return
	var meshes: Array[MeshInstance3D] = []
	_collect(self, meshes)
	var n := 0
	for m in meshes:
		m.visible = false
		n += 1
		if keep_every > 1 and n % keep_every != 0:
			continue
		var p := m.global_position
		var h := absi(hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))))
		var tex := PixelSwap.seasonal(textures[h % textures.size()], self)
		var s := Sprite3D.new()
		s.texture = tex
		s.pixel_size = pixel_size   # đúng mật độ chef, không phóng to
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.shaded = false
		s.flip_h = (h >> 8) % 2 == 0
		# làm anh em của khối (cùng cha) để code dời/nới phòng xử lý y như khối;
		# chân sprite chạm đất = y của node gắn script
		var par := m.get_parent() as Node3D
		par.add_child(s)
		s.position = Vector3(m.position.x, 0.0, m.position.z)
		s.global_position.y = global_position.y + tex.get_height() * s.pixel_size * 0.5


## Bản theo mùa của texture (<tên>_winter.png...), chỉ trong làng: phòng chạy luôn là đồng cỏ mùa hè.
static func seasonal(tex: Texture2D, at: Node) -> Texture2D:
	if tex == null or not at.is_inside_tree():
		return tex
	var tree := at.get_tree()
	if tree.get_first_node_in_group(&"horde_game") or tree.get_first_node_in_group(&"arena"):
		return tex
	var gs := at.get_node_or_null(^"/root/GameState")
	if gs == null:
		return tex
	var p := tex.resource_path.get_basename() + "_" + str(gs.season()) + ".png"
	return load(p) if ResourceLoader.exists(p) else tex


func _collect(n: Node, out: Array[MeshInstance3D]) -> void:
	for c in n.get_children():
		if c is PixelSwap and c != self:
			continue   # con tự lo (vd bụi trong cột đá)
		if c is MeshInstance3D:
			out.append(c)
		_collect(c, out)
