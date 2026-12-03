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
@export var pond_exclude := Vector3(10.5, 7.5, 3.3)

const C_WATER := Color8(0, 153, 219)
const C_DEEP := Color8(18, 78, 137)
const C_DOCK := Color8(232, 183, 150)


func _ready() -> void:
	var img := map.get_image()
	if img.is_compressed():
		img.decompress()
	_build_water(img)
	_build_collision(img)
	_build_bridges(img)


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
