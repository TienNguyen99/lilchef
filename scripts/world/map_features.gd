class_name MapFeatures
extends Node3D
## Dựng từ bản đồ pixel (assets/world/maps/village_map.png): mặt nước suối, cầu gỗ qua suối, va chạm cho nước
## (chấm cầu gỗ thì đi qua được). Hồ có cảnh riêng (scenes/life/pond.tscn) nên bỏ vùng tròn pond_exclude.

const WATER := preload("res://shaders/water_hd2d.gdshader")
const PLANKS := preload("res://assets/world/textures/hd2d/beam.png")
@export var map: Texture2D = preload("res://assets/world/maps/village_map.png")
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
const CLIFF_DIR := "res://assets/world/textures/hd2d/cliff/"
## Vách núi: độ cao nền, lượn mềm theo x. tools/apply_village_map.py dùng cùng công thức để đặt cây trên núi.
@export var cliff_height := 2.4
## bước lưới dựng vách (mét): nhỏ hơn = mép cong mịn hơn
@export var cliff_step := 0.25
## độ uốn lượn mép vách (mét, nhiễu) để không bám theo ô bản đồ
@export var cliff_meander := 0.6


static func cliff_h(x: float, base: float) -> float:
	return base + 0.3 * sin(x * 0.6) + 0.15 * sin(x * 1.7 + 1.0)


func _ready() -> void:
	var img := map.get_image()
	if img.is_compressed():
		img.decompress()
	_build_water(img)
	_build_collision(img)
	_build_bridges(img)
	_build_cliffs(img)
	_build_lake()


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
	mat.set_shader_parameter(&"stop_at_lake", true)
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
			# cầu câu trên hồ lớn: cọc gỗ cắm xuống đáy
			if p.y > lake_z(p.x) - 0.3 and (i + j) % 3 == 0:
				var post := BoxMesh.new()
				post.size = Vector3(0.12, 2.0, 0.12)
				post.material = mat
				var pm := MeshInstance3D.new()
				pm.mesh = post
				pm.position = Vector3(p.x + map_cell * 0.42, -0.95, p.y)
				add_child(pm)


func _cliff_occ(img: Image, i: int, j: int) -> float:
	i = clampi(i, 0, img.get_width() - 1)
	j = clampi(j, 0, img.get_height() - 1)
	var c := img.get_pixel(i, j)
	return 1.0 if _is(c, C_CLIFF) or _is(c, C_CTREE) else 0.0


func _h21(p: Vector2) -> float:
	return fposmod(sin(p.dot(Vector2(127.1, 311.7))) * 43758.5453, 1.0)


func _n2(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	return lerpf(lerpf(_h21(i), _h21(i + Vector2(1, 0)), f.x), lerpf(_h21(i + Vector2(0, 1)), _h21(i + Vector2(1, 1)), f.x), f.y)


## Vách núi bo cong: trường "độ núi" = bản đồ làm mờ + nội suy + uốn lượn nhiễu; mép vách = đường đồng mức 0.5
## (marching squares trên lưới cliff_step). Mặt trên cỏ ở độ cao cliff_h(x), mặt đứng chạy theo đường cong.
func _build_cliffs(img: Image) -> void:
	var w := img.get_width()
	var hgt := img.get_height()
	# làm mờ 3x3 -> góc tròn
	var occ := PackedFloat32Array()
	occ.resize(w * hgt)
	var any := false
	for j in hgt:
		for i in w:
			var s := 0.0
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					s += _cliff_occ(img, i + di, j + dj)
			occ[j * w + i] = s / 9.0
			any = any or s > 0.0
	if not any:
		return
	var size := Vector2(w, hgt) * map_cell
	var nx := int(size.x / cliff_step) + 1
	var nz := int(size.y / cliff_step) + 1
	var val := PackedFloat32Array()
	val.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			var p := map_origin + Vector2(ix, iz) * cliff_step
			var m := (Vector2(_n2(p * 0.45), _n2(p * 0.45 + Vector2(17.3, 5.1))) - Vector2(0.5, 0.5)) * 2.0 * cliff_meander
			var q := (p + m - map_origin) / map_cell - Vector2(0.5, 0.5)
			var q0 := q.floor()
			var t := q - q0
			var a := occ[clampi(int(q0.y), 0, hgt - 1) * w + clampi(int(q0.x), 0, w - 1)]
			var b := occ[clampi(int(q0.y), 0, hgt - 1) * w + clampi(int(q0.x) + 1, 0, w - 1)]
			var c := occ[clampi(int(q0.y) + 1, 0, hgt - 1) * w + clampi(int(q0.x), 0, w - 1)]
			var d := occ[clampi(int(q0.y) + 1, 0, hgt - 1) * w + clampi(int(q0.x) + 1, 0, w - 1)]
			val[iz * nx + ix] = lerpf(lerpf(a, b, t.x), lerpf(c, d, t.x), t.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz - 1:
		for ix in nx - 1:
			var cs := [Vector2i(ix, iz), Vector2i(ix + 1, iz), Vector2i(ix + 1, iz + 1), Vector2i(ix, iz + 1)]
			var vs: Array[float] = []
			var inside := 0
			for c in cs:
				var v := val[c.y * nx + c.x]
				vs.append(v)
				if v >= 0.5:
					inside += 1
			if inside == 0:
				continue
			# đa giác phần "núi" trong ô: đi quanh 4 góc, chèn điểm cắt trên cạnh
			var poly: Array[Vector2] = []
			var is_cut: Array[bool] = []
			for k in 4:
				var c0: Vector2i = cs[k]
				var c1: Vector2i = cs[(k + 1) % 4]
				var v0 := vs[k]
				var v1 := vs[(k + 1) % 4]
				var p0 := map_origin + Vector2(c0) * cliff_step
				var p1 := map_origin + Vector2(c1) * cliff_step
				if v0 >= 0.5:
					poly.append(p0)
					is_cut.append(false)
				if (v0 >= 0.5) != (v1 >= 0.5):
					poly.append(p0.lerp(p1, (0.5 - v0) / (v1 - v0)))
					is_cut.append(true)
			var cen := Vector2.ZERO
			for p in poly:
				cen += p
			cen /= poly.size()
			# mặt trên (quạt tam giác)
			for k in range(1, poly.size() - 1):
				_tri(st, _top(poly[0]), _top(poly[k]), _top(poly[k + 1]), Vector3.UP)
			# mặt đứng: hai điểm cắt liền nhau = một đoạn mép vách
			if inside == 4:
				continue
			for k in poly.size():
				var k2 := (k + 1) % poly.size()
				if not (is_cut[k] and is_cut[k2]):
					continue
				var a2 := poly[k]
				var b2 := poly[k2]
				var e := b2 - a2
				var n := Vector2(-e.y, e.x).normalized()
				if n.dot((a2 + b2) / 2.0 - cen) < 0.0:
					n = -n
				var n3 := Vector3(n.x, 0, n.y)
				var at := _top(a2)
				var bt := _top(b2)
				var ab := Vector3(a2.x, -0.02, a2.y)
				var bb := Vector3(b2.x, -0.02, b2.y)
				_tri(st, at, bt, bb, n3, at.y)
				_tri(st, at, bb, ab, n3, at.y)
	var mat := ShaderMaterial.new()
	mat.shader = CLIFF_SHADER
	for k in ["rock", "rock_b", "moss", "dark", "lip"]:
		mat.set_shader_parameter(StringName(k + "_tex"), load(CLIFF_DIR + "cliff_%s.png" % k))
	mat.set_shader_parameter(&"top_tex", load("res://assets/world/textures/hd2d/tiles/grass.png"))
	mat.set_shader_parameter(&"snow_tex", load("res://assets/world/textures/hd2d/winter/snow_ground.png"))
	var gs := get_node_or_null(^"/root/GameState")
	if gs and gs.season() == "winter":
		mat.set_shader_parameter(&"snow", 1.0)
	var mi := MeshInstance3D.new()
	mi.name = "Cliffs"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	mi.create_trimesh_collision()   # va chạm đúng theo mặt cong


func _top(p: Vector2) -> Vector3:
	return Vector3(p.x, cliff_h(p.x, cliff_height), p.y)


## Tam giác quay mặt theo n (mặt trước Godot: pháp tuyến tay phải ngược hướng nhìn).
## top_y: độ cao mép trên của vách (cliff shader đọc COLOR.r = top / 4); bỏ trống = theo đỉnh.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, top_y := -1.0) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var tmp := b
		b = c
		c = tmp
	for v in [a, b, c]:
		var ty: float = cliff_h(v.x, cliff_height) if top_y >= 0.0 else v.y   # mép trên ngay phía trên điểm này
		st.set_color(Color(ty / 4.0, 0, 0))
		st.set_normal(n)
		st.add_vertex(v)


# ---------------- hồ lớn phía nam ----------------
## mặt nước hồ lớn (thấp hơn mặt đất), sâu nhất (dưới mặt đất), đảo + mũi đá (khớp tools/gen_village_map.py)
@export var lake_water_y := -0.35
@export var lake_depth := 1.9
@export var island := Vector3(8.5, 18.8, 1.5)
@export var rock_point := Vector3(-13.5, 15.2, 1.6)
const LAKE_BEACH := 1.1
const POND_R := 4.6
const POND_AMP := 0.3
const POND_SEED := 1.3


static func lake_z(x: float) -> float:
	return 13.4 + 0.9 * sin(x * 0.33 + 0.5) + 0.4 * sin(x * 0.95 + 2.0)


## mép ngoài bãi cát của hồ câu nhỏ (giống Pond.shore_r * fb)
func _pond_rim(p: Vector2) -> float:
	if pond_exclude.z <= 0.0:   # làng 2D: không còn hồ câu
		return -1e9
	var d := p - Vector2(pond_exclude.x, pond_exclude.y)
	var a := atan2(d.y, d.x)
	var s := 0.5 + 0.5 * (0.5 * sin(2.0 * a + POND_SEED) + 0.3 * sin(3.0 * a + 1.7 * POND_SEED) + 0.2 * sin(5.0 * a + 2.3 * POND_SEED))
	return POND_R * (1.0 - POND_AMP * s) * (1.0 + LAKE_BEACH / POND_R) - d.length()   # > 0: trong hồ nhỏ


## độ cao lòng hồ lớn tại p: bãi dốc -> đáy sâu dần; đảo và mũi đá nhô lên; gờ cát quanh hồ nhỏ
func _lake_y(p: Vector2) -> float:
	var d := p.y - lake_z(p.x)
	var y: float
	if d < -LAKE_BEACH:
		y = -0.01
	elif d < 0.0:
		y = lerpf(-0.01, lake_water_y - 0.04, (d + LAKE_BEACH) / LAKE_BEACH)
	else:
		y = lake_water_y - 0.04 - (lake_depth + lake_water_y) * smoothstep(0.0, 5.0, d)
	var ri := p.distance_to(Vector2(island.x, island.y))
	y = maxf(y, 0.12 - maxf(ri - island.z, 0.0) * 0.55)
	var rr := p.distance_to(Vector2(rock_point.x, rock_point.y))
	y = maxf(y, 0.1 - maxf(rr - rock_point.z, 0.0) * 0.5)
	var t := -_pond_rim(p)   # ngoài hồ nhỏ: gờ cát dốc dần ra hồ lớn
	if t > -0.01:
		y = maxf(y, -t * 0.35)
	return y


func _build_lake() -> void:
	var step := 0.25
	var x0 := map_origin.x - 6.0
	var x1 := -map_origin.x + 6.0
	var z0 := 9.5
	var z1 := 30.0
	var nx := int((x1 - x0) / step) + 1
	var nz := int((z1 - z0) / step) + 1
	var ys := PackedFloat32Array()
	ys.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			ys[iz * nx + ix] = _lake_y(Vector2(x0 + ix * step, z0 + iz * step))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz - 1:
		for ix in nx - 1:
			var cx := x0 + (ix + 0.5) * step
			var cz := z0 + (iz + 0.5) * step
			if cz < lake_z(cx) - LAKE_BEACH - step or _pond_rim(Vector2(cx, cz)) > 0.0:
				continue   # còn là mặt đất / trong hồ nhỏ (có lòng riêng)
			var v := [Vector3(x0 + ix * step, ys[iz * nx + ix], z0 + iz * step),
				Vector3(x0 + (ix + 1) * step, ys[iz * nx + ix + 1], z0 + iz * step),
				Vector3(x0 + (ix + 1) * step, ys[(iz + 1) * nx + ix + 1], z0 + (iz + 1) * step),
				Vector3(x0 + ix * step, ys[(iz + 1) * nx + ix], z0 + (iz + 1) * step)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(v[k])
	st.generate_normals()
	var bed := ShaderMaterial.new()
	bed.shader = load("res://shaders/lakebed.gdshader")
	bed.set_shader_parameter(&"sand_tex", load("res://assets/world/textures/hd2d/sand.png"))
	bed.set_shader_parameter(&"pebble_tex", load("res://assets/world/textures/hd2d/tiles/pebbles.png"))
	bed.set_shader_parameter(&"grass_tex", load("res://assets/world/textures/hd2d/tiles/grass.png"))
	bed.set_shader_parameter(&"stone_tex", load("res://assets/world/textures/hd2d/tiles/flagstone.png"))
	bed.set_shader_parameter(&"rocks", rock_point)
	bed.set_shader_parameter(&"water_y", lake_water_y)
	bed.set_shader_parameter(&"silt_depth", 0.9)
	var mi := MeshInstance3D.new()
	mi.name = "LakeBed"
	mi.mesh = st.commit()
	mi.material_override = bed
	add_child(mi)
	# mặt nước mở
	var wm := ShaderMaterial.new()
	wm.shader = WATER
	wm.set_shader_parameter(&"open_water", true)
	wm.set_shader_parameter(&"size_m", x1 - x0)
	var gs := get_node_or_null(^"/root/GameState")
	if gs and gs.season() == "winter":
		wm.set_shader_parameter(&"frozen", 1.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(x1 - x0, z1 - z0)
	var w := MeshInstance3D.new()
	w.name = "LakeWater"
	w.mesh = plane
	w.material_override = wm
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.position = Vector3((x0 + x1) / 2.0, lake_water_y, (z0 + z1) / 2.0)
	add_child(w)
