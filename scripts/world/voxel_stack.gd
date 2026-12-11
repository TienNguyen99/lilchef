@tool
class_name VoxelStack
extends MeshInstance3D
## Sprite stack (fake 3D, skill sprite-stacking) dựng thành mesh voxel thật trong cảnh 3D:
## dải lát PNG (lát mặt đất bên trái, mỗi lát nhìn từ trên xuống, phía trước hướng xuống ảnh)
## -> mỗi pixel đặc là một khối voxel_m, chỉ sinh mặt giáp ô trống. Camera xoay góc nào cũng đúng,
## nhận đèn và bóng đổ của cảnh (đèn lồng, ngày / đêm). Gốc node = tâm đáy khối.

@export var strip: Texture2D:
	set(v):
		strip = v
		_queue()
## Số lát trong dải (bề rộng ảnh chia đều)
@export var slices := 1:
	set(v):
		slices = maxi(v, 1)
		_queue()
@export var voxel_m := 0.036:
	set(v):
		voxel_m = v
		_queue()

const _FACES := [
	[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)]],
	[Vector3i(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)]],
	[Vector3i(0, 1, 0), [Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)]],
	[Vector3i(0, -1, 0), [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
	[Vector3i(0, 0, 1), [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)]],
	[Vector3i(0, 0, -1), [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)]],
]


var _queued := false


func _queue() -> void:
	if not _queued:
		_queued = true
		_build.call_deferred()


func _ready() -> void:
	_queue()


## Hướng nắng ngang (trái-trên màn hình ở góc camera iso yaw 45°): mặt +z sáng, mặt +x tối
const LIGHT := Vector3(-0.55, 0.0, 0.85)
const OUTLINE := Color8(20, 8, 19)

var _outline: MeshInstance3D
var _occ: PackedByteArray
var _sw := 0
var _sh := 0


func _at(x: int, y: int, z: int) -> int:
	if x < 0 or y < 0 or z < 0 or x >= _sw or y >= slices or z >= _sh:
		return 0
	return _occ[(y * _sh + z) * _sw + x]


func _build() -> void:
	_queued = false
	if not is_inside_tree() or strip == null:
		return
	var img := strip.get_image()
	if img.is_compressed():
		img.decompress()
	assert(img.get_width() % slices == 0, "VoxelStack: bề rộng dải không chia hết cho số lát")
	var sw := img.get_width() / slices
	var sh := img.get_height()
	# lưới chiếm chỗ: x = cột ảnh, y = lát (độ cao), z = hàng ảnh (phía trước +z)
	var occ := PackedByteArray()
	occ.resize(sw * slices * sh)
	for y in slices:
		for z in sh:
			for x in sw:
				if img.get_pixel(y * sw + x, z).a > 0.5:
					occ[(y * sh + z) * sw + x] = 1
	_occ = occ
	_sw = sw
	_sh = sh
	var org := Vector3(-sw * 0.5, 0.0, -sh * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in slices:
		for z in sh:
			for x in sw:
				if _at(x, y, z) == 0:
					continue
				var c := img.get_pixel(y * sw + x, z)
				var tone := Color()
				var shaded := false
				for f in _FACES:
					var n: Vector3i = f[0]
					if _at(x + n.x, y + n.y, z + n.z) == 1:
						continue
					if not shaded:
						tone = _tone(c, _smooth_normal(x, y, z))
						shaded = true
					st.set_color(tone)
					st.set_normal(Vector3(n))
					var p := Vector3(x, y, z) + org
					var q: Array = f[1]
					for i in [0, 1, 2, 0, 2, 3]:
						st.add_vertex((p + q[i]) * voxel_m)
	mesh = st.commit()
	if material_override == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = m
	_build_outline(sw, sh, org)


## Pháp tuyến làm mượt (gradient chiếm chỗ trong khối 5x5x5): mặt cong ra dải sáng / tối liền,
## không sọc răng cưa theo từng bậc voxel
func _smooth_normal(x: int, y: int, z: int) -> Vector3:
	var g := Vector3.ZERO
	for dy in range(-2, 3):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if _at(x + dx, y + dy, z + dz) == 0:
					g += Vector3(dx, dy, dz)
	return g.normalized() if g.length() > 0.01 else Vector3.UP


## Đổ bóng 3 sắc độ ngả màu: đỉnh sáng ấm, mặt hướng nắng giữ màu, mặt khuất tối ngả lạnh
func _tone(c: Color, n: Vector3) -> Color:
	if n.y > 0.6:
		return Color(minf(c.r * 1.12 + 0.03, 1.0), minf(c.g * 1.1 + 0.02, 1.0), minf(c.b * 1.04, 1.0))
	var h := Vector3(n.x, 0.0, n.z).normalized()
	var d := h.dot(LIGHT.normalized())
	if d > 0.3:
		return c
	if d > -0.35:
		return Color(c.r * 0.84, c.g * 0.85, c.b * 0.9)
	return Color(c.r * 0.64, c.g * 0.68, c.b * 0.8)


## Viền tối 1 voxel quanh cả khối: vỏ nở 1 ô, chỉ vẽ mặt sau (cull front), nên lộ ra đúng
## một vành quanh hình bóng và các mép trong, như viền 1 px của sprite stack
func _build_outline(sw: int, sh: int, org: Vector3) -> void:
	if is_instance_valid(_outline):
		_outline.queue_free()
	# vỏ = chiếm chỗ nở 1 ô (26 hướng), lưới lớn hơn 1 ô mỗi phía: tách 3 lượt theo x, z, y
	var ex := sw + 2
	var ez := sh + 2
	var ey := slices + 1
	var g := PackedByteArray()
	g.resize(ex * ey * ez)
	for y in slices:
		for z in sh:
			for x in sw:
				if _occ[(y * sh + z) * sw + x] == 1:
					g[(y * ez + z + 1) * ex + x + 1] = 1
	for axis in 3:
		var o := g.duplicate()
		var step: int = [1, ex, ex * ez][axis]
		var lim: int = [ex, ez, ey][axis]
		for i in g.size():
			if o[i] == 1:
				continue
			var c: int = [i % ex, (i / ex) % ez, i / (ex * ez)][axis]
			if (c > 0 and o[i - step] == 1) or (c < lim - 1 and o[i + step] == 1):
				g[i] = 1
	var sg := func(x: int, y: int, z: int) -> bool:
		if x < 0 or y < 0 or z < 0 or x >= ex or y >= ey or z >= ez:
			return false
		return g[(y * ez + z) * ex + x] == 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o2 := org - Vector3(1, 0, 1)
	for y in ey:
		for z in ez:
			for x in ex:
				if g[(y * ez + z) * ex + x] == 0:
					continue
				for f in _FACES:
					var n: Vector3i = f[0]
					if (n.y < 0 and y == 0) or sg.call(x + n.x, y + n.y, z + n.z):
						continue
					var p := Vector3(x, y, z) + o2
					var q: Array = f[1]
					st.set_normal(Vector3(n))
					for i in [0, 1, 2, 0, 2, 3]:
						st.add_vertex((p + q[i]) * voxel_m)
	_outline = MeshInstance3D.new()
	_outline.mesh = st.commit()
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = OUTLINE
	m.cull_mode = BaseMaterial3D.CULL_BACK   # mặt _FACES quấn ngược chiều Godot: BACK ở đây = bỏ mặt hướng ra
	_outline.material_override = m
	add_child(_outline, false, Node.INTERNAL_MODE_BACK)
