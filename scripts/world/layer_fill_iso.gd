@tool
class_name LayerFillIso
extends Node3D
## Layer fill bản iso / sprite stacking. Chỉ tô vùng (đường / nước / đá); máy tự dựng:
## mặt đất cỏ + đường, lòng sông trũng có vách bờ, sân đá nhô có vách, cầu ở chỗ đường cắt sông,
## cây / bụi / đá là khối VoxelStack rải theo luật, bóng đổ bằng nắng thật.
## 1 ô bản đồ = 1 texel = 0.036 m (bằng voxel của stack). Gốc node = góc trên-trái bản đồ.
## Trong editor: chọn node, kéo chuột trái trên viewport 3D để tô (brush chọn ở Inspector),
## chuột phải xoá về cỏ, [ ] đổi cỡ brush, Ctrl+Z hoàn tác. Khi chạy: 1-4 đổi brush, lăn chuột đổi cỡ.

@export_file("*.png") var mask_path := "res://assets/world/maps/layer_fill_iso_mask.png"
@export var map_size := Vector2i(400, 300)
@export var brush: FillMask.Brush = FillMask.Brush.WATER:
	set(v):
		brush = v
		if _mask: _mask.brush = v
@export_range(2, 40) var brush_radius := 10:
	set(v):
		brush_radius = v
		if _mask: _mask.brush_radius = v
@export var scatter_seed := 3:
	set(v):
		scatter_seed = v
		if is_inside_tree() and _cells: rescatter()
@export var runtime_paint := true

const TEXEL := 0.036
const WATER_Y := -0.14     # mặt nước
const BED_Y := -0.40       # đáy vách bờ (khuất dưới mặt nước)
const STONE_Y := 0.18      # mặt sân đá
const BRIDGE_Y := 0.02
const EDGE_Y := -0.9       # đáy khối đất ở mép bản đồ
const GROUND := preload("res://shaders/fill_iso_ground.gdshader")
const WALL := preload("res://shaders/fill_iso_wall.gdshader")
const STACKS := "res://assets/world/stacks/"

## Luật rải: stack, số lát, bán kính tán (texel), khoảng cách cùng loại, tỉ lệ giữ,
## clear = khoảng trống tới đường/nước/đá tính từ tâm (texel), near = [kênh, xa nhất].
var rules := [
	{ "strip": "oak_slices.png", "slices": 94, "r": 34, "gap": 90, "clear": 26, "chance": 0.3, "per": 2400 },
	{ "strip": "oak_small_slices.png", "slices": 58, "r": 22, "gap": 60, "clear": 16, "chance": 0.35, "per": 1100 },
	{ "strip": "bush_slices.png", "slices": 16, "r": 12, "gap": 40, "clear": 8, "chance": 0.25, "per": 500 },
	{ "strip": "rock_slices.png", "slices": 10, "r": 8, "gap": 34, "clear": 3, "near": [1, 10], "chance": 0.6, "per": 300 },
]

var _mask: FillMask
var _cells: Image
var _cells_tex: ImageTexture
var _mats: Array[ShaderMaterial] = []
var _walls: MeshInstance3D
var _props: Node3D
var _templates := {}
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_mask = FillMask.new()
	add_child(_mask, false, Node.INTERNAL_MODE_BACK)
	_mask.setup(map_size, 8, mask_path)
	_mask.brush = brush
	_mask.brush_radius = brush_radius
	_mask.changed.connect(_rebuild)
	_noise.frequency = 0.06
	_noise.seed = 5
	var size_m := Vector2(map_size) * TEXEL
	for layer in 4:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = size_m
		mi.mesh = pm
		mi.position = Vector3(size_m.x * 0.5, [0.0, WATER_Y, STONE_Y, BRIDGE_Y][layer], size_m.y * 0.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if layer != 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var m := ShaderMaterial.new()
		m.shader = GROUND
		m.set_shader_parameter("layer", layer)
		m.set_shader_parameter("map_px", Vector2(map_size))
		m.set_shader_parameter("texel", TEXEL)
		m.set_shader_parameter("stroke_tex", _mask.stroke_texture())
		mi.material_override = m
		_mats.append(m)
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
	_walls = MeshInstance3D.new()
	var wm := ShaderMaterial.new()
	wm.shader = WALL
	wm.set_shader_parameter("texel", TEXEL)
	_walls.material_override = wm
	add_child(_walls, false, Node.INTERNAL_MODE_BACK)
	_props = Node3D.new()
	add_child(_props, false, Node.INTERNAL_MODE_BACK)
	for rule in rules:   # mỗi loại stack dựng mesh một lần, các cây sau dùng chung
		var vs := VoxelStack.new()
		vs.slices = rule.slices
		vs.strip = load(STACKS + rule.strip)
		vs.visible = false
		add_child(vs, false, Node.INTERNAL_MODE_BACK)
		_templates[rule.strip] = vs
	await get_tree().process_frame
	await get_tree().process_frame
	_rebuild()


func _process(_d: float) -> void:
	for m in _mats:
		m.set_shader_parameter("origin", global_position)


# ---------- phân loại ô + dựng hình ----------

## Ô bản đồ đọc mask tại tâm ô, lệch theo nhiễu để mép vùng lượn tự nhiên.
func _classify() -> void:
	var img := _mask.image
	var data := img.get_data()
	var mw := map_size.x * _mask.sub
	var mh := map_size.y * _mask.sub
	var sub := _mask.sub
	_cells = Image.create(map_size.x, map_size.y, false, Image.FORMAT_RGBA8)
	var out := PackedByteArray()
	out.resize(map_size.x * map_size.y * 4)
	for y in map_size.y:
		for x in map_size.x:
			var wx := _noise.get_noise_2d(x, y) * 2.2
			var wy := _noise.get_noise_2d(x + 300.0, y) * 2.2
			var sx := clampi(int((x + 0.5 + wx) * sub), 0, mw - 1)
			var sy := clampi(int((y + 0.5 + wy) * sub), 0, mh - 1)
			var i := (sy * mw + sx) * 4
			var o := (y * map_size.x + x) * 4
			out[o] = 255 if data[i] > 127 else 0
			out[o + 1] = 255 if data[i + 1] > 127 else 0
			out[o + 2] = 255 if data[i + 2] > 127 else 0
			out[o + 3] = 255
	_cells.set_data(map_size.x, map_size.y, false, Image.FORMAT_RGBA8, out)
	if _cells_tex:
		_cells_tex.update(_cells)
	else:
		_cells_tex = ImageTexture.create_from_image(_cells)
	for m in _mats:
		m.set_shader_parameter("cells", _cells_tex)


func _h(data: PackedByteArray, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= map_size.x or y >= map_size.y:
		return EDGE_Y   # ngoài bản đồ: vách đất bao quanh như một khối diorama
	var o := (y * map_size.x + x) * 4
	if data[o + 1] > 0:
		return BED_Y
	if data[o + 2] > 0:
		return STONE_Y
	return 0.0


## Vách đứng ở mọi cạnh ô mà hai bên khác độ cao, quay về phía ô thấp.
func _build_walls() -> void:
	var data := _cells.get_data()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := [[Vector2i(1, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)], [Vector2i(-1, 0), Vector3(0, 0, 1), Vector3(0, 0, 0)],
		[Vector2i(0, 1), Vector3(1, 0, 1), Vector3(0, 0, 1)], [Vector2i(0, -1), Vector3(0, 0, 0), Vector3(1, 0, 0)]]
	for y in map_size.y:
		for x in map_size.x:
			var h := _h(data, x, y)
			for sd in sides:
				var n: Vector2i = sd[0]
				var hn := _h(data, x + n.x, y + n.y)
				if hn >= h:
					continue
				# ô này cao hơn: vách từ hn lên h, mặt quay ra phía ô thấp
				var a: Vector3 = (Vector3(x, 0, y) + sd[1]) * TEXEL
				var b: Vector3 = (Vector3(x, 0, y) + sd[2]) * TEXEL
				var u0 := float(x + y)
				st.set_color(Color.WHITE)
				st.set_normal(Vector3(n.x, 0, n.y))
				var quad := [[a, hn, u0], [b, hn, u0 + 1.0], [b, h, u0 + 1.0], [a, h, u0]]
				for i in [0, 1, 2, 0, 2, 3]:
					var q: Array = quad[i]
					st.set_uv(Vector2(q[2], q[1]))
					st.add_vertex(q[0] + Vector3(0, q[1], 0))
				if h == BED_Y and hn == EDGE_Y:   # sông chảy ra mép: mặt nước đứng từ đáy lên mặt nước
					st.set_color(Color.BLACK)
					var wq := [[a, BED_Y], [b, BED_Y], [b, WATER_Y], [a, WATER_Y]]
					for i in [0, 1, 2, 0, 2, 3]:
						var q: Array = wq[i]
						st.set_uv(Vector2(u0 + (1.0 if i in [1, 2] else 0.0), q[1]))
						st.add_vertex(q[0] + Vector3(0, q[1], 0))
	_walls.mesh = st.commit()


func _rebuild() -> void:
	if _mats.is_empty():
		return
	_classify()
	_build_walls()
	rescatter()


# ---------- rải stack theo luật ----------

func _cell(x: float, y: float, ch: int) -> bool:
	var xi := int(x)
	var yi := int(y)
	if xi < 0 or yi < 0 or xi >= map_size.x or yi >= map_size.y:
		return false
	return _cells.get_pixel(xi, yi)[ch] > 0.5


func _hit(p: Vector2, r: float, ch: int) -> bool:
	for s in [0.0, r * 0.5, r]:
		var n: int = 1 if s == 0.0 else 12
		for i in n:
			var q: Vector2 = p + Vector2.from_angle(TAU * i / n) * float(s)
			if ch >= 0:
				if _cell(q.x, q.y, ch):
					return true
			elif _cell(q.x, q.y, 0) or _cell(q.x, q.y, 1) or _cell(q.x, q.y, 2):
				return true
	return false


func rescatter() -> void:
	if _props == null or _cells == null:
		return
	for c in _props.get_children():
		c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed
	var placed: Array = []
	for rule: Dictionary in rules:
		var tries := int(map_size.x * map_size.y / float(rule.per))
		for t in tries:
			var p := Vector2(rng.randf_range(6, map_size.x - 6), rng.randf_range(6, map_size.y - 6)).floor()
			if rng.randf() > float(rule.chance):
				continue
			if _hit(p, rule.clear, -1):
				continue
			if rule.has("near") and not _hit(p, rule.r + rule.near[1], rule.near[0]):
				continue
			var ok := true
			for q in placed:
				if p.distance_to(q[0]) < maxf((rule.r + q[1]) * 0.75, rule.gap if q[2] == rule.strip else 0.0):
					ok = false
					break
			if not ok:
				continue
			placed.append([p, rule.r, rule.strip])
			_place(rule.strip, p)


func _place(strip: String, p: Vector2) -> void:
	var tpl: VoxelStack = _templates[strip]
	var mi := MeshInstance3D.new()
	mi.mesh = tpl.mesh
	mi.material_override = tpl.material_override
	mi.position = Vector3(p.x + 0.5, 0, p.y + 0.5) * TEXEL
	for c in tpl.get_children(true):   # viền tối của stack
		if c is MeshInstance3D:
			var o := MeshInstance3D.new()
			o.mesh = c.mesh
			o.material_override = c.material_override
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.add_child(o)
	_props.add_child(mi)


# ---------- tô ----------

func mask() -> FillMask:
	return _mask


## Điểm chuột trên mặt đất (y = 0) -> toạ độ bản đồ (texel).
func ray_to_map(from: Vector3, dir: Vector3) -> Variant:
	var hit: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(from, dir)
	if hit == null:
		return null
	var l: Vector3 = (hit as Vector3) - global_position
	return Vector2(l.x, l.z) / TEXEL


func set_cursor(p: Vector2, show: bool) -> void:
	for m in _mats:
		m.set_shader_parameter("cursor", Vector3(p.x, p.y, brush_radius if show else 0.0))


func _unhandled_input(e: InputEvent) -> void:
	if Engine.is_editor_hint() or not runtime_paint or _mask == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or not (e is InputEventMouse):
		if e is InputEventKey and e.pressed and not e.echo:
			var k := (e as InputEventKey).keycode
			if k >= KEY_1 and k <= KEY_4:
				brush = (k - KEY_1) as FillMask.Brush
		return
	var mp := (e as InputEventMouse).position
	var hit: Variant = ray_to_map(cam.project_ray_origin(mp), cam.project_ray_normal(mp))
	if hit == null:
		return
	var p: Vector2 = hit
	set_cursor(p, true)
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			brush_radius = mini(brush_radius + 1, 40)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			brush_radius = maxi(brush_radius - 1, 2)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if mb.pressed:
				_mask.begin_stroke(p, mb.button_index == MOUSE_BUTTON_RIGHT)
			else:
				_mask.end_stroke()
	elif e is InputEventMouseMotion:
		_mask.continue_stroke(p)
