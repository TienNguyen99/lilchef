class_name MapFeatures
extends Node3D
## Dựng từ bản đồ pixel (assets/maps/village_map.png): mặt nước suối, cầu gỗ qua suối, va chạm cho nước
## (chấm cầu gỗ thì đi qua được). Hồ có cảnh riêng (scenes/life/pond.tscn) nên bỏ vùng tròn pond_exclude.

const WATER := preload("res://shaders/water_hd2d.gdshader")
const PLANKS := preload("res://assets/textures/hd2d/beam.png")
@export var map: Texture2D = preload("res://assets/maps/village_map.png")
@export var map_origin := Vector2(-20, -14)
@export var map_cell := 0.5
## hồ: x, z, bán kính (không phủ nước suối lên hồ)
@export var pond_exclude := Vector3(11.5, 8.6, 4.5)

const C_WATER := Color8(0, 153, 219)
const C_DEEP := Color8(18, 78, 137)
const C_DOCK := Color8(232, 183, 150)
const C_CLIFF := Color8(58, 68, 102)
const C_CTREE := Color8(90, 105, 136)
const CLIFF_SHADER := preload("res://shaders/cliff.gdshader")
const CLIFF_DIR := "res://assets/textures/hd2d/cliff/"
## Vách núi: độ cao nền + lượn theo cột (bậc thang như HD-2D). tools/apply_village_map.py dùng cùng công thức để đặt cây trên núi.
@export var cliff_height := 2.4


static func cliff_h(i: int, base: float) -> float:
	return base + snappedf(0.35 * sin(i * 0.9) + 0.2 * sin(i * 2.3 + 1.0), 0.036)


func _ready() -> void:
	var img := map.get_image()
	if img.is_compressed():
		img.decompress()
	_build_water(img)
	_build_collision(img)
	_build_bridges(img)
	_build_cliffs(img)


func _is(c: Color, k: Color) -> bool:
	return absf(c.r - k.r) + absf(c.g - k.g) + absf(c.b - k.b) < 0.06


func _cell_pos(i: int, j: int) -> Vector2:
	return map_origin + (Vector2(i, j) + Vector2(0.5, 0.5)) * map_cell


func _build_water(img: Image) -> void:
	var size := Vector2(img.get_width(), img.get_height()) * map_cell
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter(&"use_map", true)
	mat.set_shader_parameter(&"map_tex", map)
	mat.set_shader_parameter(&"map_origin", map_origin)
	mat.set_shader_parameter(&"map_cell", map_cell)
	mat.set_shader_parameter(&"exclude", pond_exclude)
	mat.set_shader_parameter(&"size_m", size.x)
	var plane := PlaneMesh.new()
	plane.size = size
	var mi := MeshInstance3D.new()
	mi.name = "StreamWater"
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(map_origin.x + size.x / 2, 0.03, map_origin.y + size.y / 2)
	add_child(mi)


## Mỗi hàng: gộp các chấm nước liền nhau thành một hộp va chạm.
func _build_collision(img: Image) -> void:
	var body := StaticBody3D.new()
	body.name = "WaterCollision"
	add_child(body)
	for j in img.get_height():
		var run := -1
		for i in img.get_width() + 1:
			var wet := false
			if i < img.get_width():
				var c := img.get_pixel(i, j)
				wet = (_is(c, C_WATER) or _is(c, C_DEEP)) and _cell_pos(i, j).distance_to(Vector2(pond_exclude.x, pond_exclude.y)) > pond_exclude.z
			if wet and run < 0:
				run = i
			elif not wet and run >= 0:
				var a := _cell_pos(run, j)
				var b := _cell_pos(i - 1, j)
				var sh := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3((i - run) * map_cell, 2.0, map_cell)
				sh.shape = box
				sh.position = Vector3((a.x + b.x) / 2, 1.0, a.y)
				body.add_child(sh)
				run = -1


## Chấm "cầu gỗ" ngoài hồ -> sàn ván.
func _build_bridges(img: Image) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = PLANKS
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * (1.0 / 1.152)
	for j in img.get_height():
		for i in img.get_width():
			if not _is(img.get_pixel(i, j), C_DOCK):
				continue
			var p := _cell_pos(i, j)
			if p.distance_to(Vector2(pond_exclude.x, pond_exclude.y)) < pond_exclude.z + 1.5:
				continue   # cầu câu của hồ do pond.tscn vẽ
			var box := BoxMesh.new()
			box.size = Vector3(map_cell, 0.08, map_cell)
			box.material = mat
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.position = Vector3(p.x, 0.07, p.y)
			add_child(mi)


func _cliff_at(img: Image, i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= img.get_width() or j >= img.get_height():
		return j < 0   # ngoài mép bắc vẫn là núi (không dựng mặt vách ở đó)
	var c := img.get_pixel(i, j)
	return _is(c, C_CLIFF) or _is(c, C_CTREE)


## Chấm "cao nguyên" -> khối núi: mặt trên cỏ, mặt đứng ở chỗ giáp đất thấp (hoặc cột thấp hơn bên cạnh).
func _build_cliffs(img: Image) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "CliffCollision"
	var any := false
	var w := img.get_width()
	var hgt := img.get_height()
	var cs := map_cell
	for j in hgt:
		for i in w:
			if not _cliff_at(img, i, j):
				continue
			any = true
			var h := cliff_h(i, cliff_height)
			var p := _cell_pos(i, j)
			var x0 := p.x - cs / 2
			var x1 := p.x + cs / 2
			var z0 := p.y - cs / 2
			var z1 := p.y + cs / 2
			var col := Color(h / 4.0, 0, 0)
			_quad(st, Vector3(x0, h, z0), Vector3(x1, h, z0), Vector3(x1, h, z1), Vector3(x0, h, z1), Vector3.UP, col)
			# 4 mặt bên: S (+z), N (-z), E (+x), W (-x)
			for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var ni: int = i + d.x
				var nj: int = j + d.y
				var lo := 0.0
				if _cliff_at(img, ni, nj):
					if nj < 0 or ni < 0 or ni >= w or nj >= hgt:
						continue
					lo = cliff_h(ni, cliff_height)
					if lo >= h:
						continue
				var n := Vector3(d.x, 0, d.y)
				match d:
					Vector2i(0, 1): _quad(st, Vector3(x0, h, z1), Vector3(x1, h, z1), Vector3(x1, lo, z1), Vector3(x0, lo, z1), n, col)
					Vector2i(0, -1): _quad(st, Vector3(x1, h, z0), Vector3(x0, h, z0), Vector3(x0, lo, z0), Vector3(x1, lo, z0), n, col)
					Vector2i(1, 0): _quad(st, Vector3(x1, h, z1), Vector3(x1, h, z0), Vector3(x1, lo, z0), Vector3(x1, lo, z1), n, col)
					Vector2i(-1, 0): _quad(st, Vector3(x0, h, z0), Vector3(x0, h, z1), Vector3(x0, lo, z1), Vector3(x0, lo, z0), n, col)
			var sh := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(cs, h, cs)
			sh.shape = box
			sh.position = Vector3(p.x, h / 2, p.y)
			body.add_child(sh)
	if not any:
		return
	var mat := ShaderMaterial.new()
	mat.shader = CLIFF_SHADER
	for k in ["rock", "rock_b", "moss", "dark", "lip"]:
		mat.set_shader_parameter(StringName(k + "_tex"), load(CLIFF_DIR + "cliff_%s.png" % k))
	mat.set_shader_parameter(&"top_tex", load("res://assets/textures/hd2d/tiles/grass.png"))
	mat.set_shader_parameter(&"snow_tex", load("res://assets/textures/hd2d/winter/snow_ground.png"))
	var gs := get_node_or_null(^"/root/GameState")
	if gs and gs.season() == "winter":
		mat.set_shader_parameter(&"snow", 1.0)
	var mi := MeshInstance3D.new()
	mi.name = "Cliffs"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	add_child(body)


## Quad a-b-c-d (theo chiều kim đồng hồ nhìn từ phía pháp tuyến).
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(v)
