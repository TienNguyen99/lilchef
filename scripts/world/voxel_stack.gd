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
		_build.call_deferred()
## Số lát trong dải (bề rộng ảnh chia đều)
@export var slices := 1:
	set(v):
		slices = maxi(v, 1)
		_build.call_deferred()
@export var voxel_m := 0.036:
	set(v):
		voxel_m = v
		_build.call_deferred()

const _FACES := [
	[Vector3i(1, 0, 0), [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)]],
	[Vector3i(-1, 0, 0), [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)]],
	[Vector3i(0, 1, 0), [Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)]],
	[Vector3i(0, -1, 0), [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
	[Vector3i(0, 0, 1), [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)]],
	[Vector3i(0, 0, -1), [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)]],
]


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_inside_tree() or strip == null:
		return
	var img := strip.get_image()
	if img.is_compressed():
		img.decompress()
	var sw := img.get_width() / slices
	var sh := img.get_height()
	assert(img.get_width() % slices == 0, "VoxelStack: bề rộng dải không chia hết cho số lát")
	var solid := func(x: int, y: int, z: int) -> bool:
		if x < 0 or y < 0 or z < 0 or x >= sw or z >= sh or y >= slices:
			return false
		return img.get_pixel(y * sw + x, z).a > 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var org := Vector3(-sw * 0.5, 0.0, -sh * 0.5)
	for y in slices:
		for z in sh:
			for x in sw:
				var c := img.get_pixel(y * sw + x, z)
				if c.a <= 0.5:
					continue
				for f in _FACES:
					var n: Vector3i = f[0]
					if solid.call(x + n.x, y + n.y, z + n.z):
						continue
					var q: Array = f[1]
					st.set_color(c)
					st.set_normal(Vector3(n))
					var p := Vector3(x, y, z) + org
					for i in [0, 1, 2, 0, 2, 3]:
						st.add_vertex((p + q[i]) * voxel_m)
	mesh = st.commit()
	if material_override == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = m
