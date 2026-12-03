class_name Pond
extends Node3D
## Hồ: cá, ếch, chuồn chuồn, vịt... (node trong pond.tscn, chạy bằng AnimationPlayer).
## Hồ trũng thật: mặt nước thấp hơn mặt đất (water_y), lòng chảo sâu dần vào giữa, bờ đất dựng đứng có cỏ rủ
## (dùng shaders/cliff.gdshader). Nền làng khoét lỗ đúng hình bờ (terrain_map.gdshader, hole_*).
## Mùa đông: hồ đóng băng (tuyết phủ), sự sống ẩn, đi lên mặt băng được.
## Đêm: chuồn chuồn, vịt về tổ. Âm thanh: thả file assets/sfx/pond_ambience.(ogg|mp3|wav) là có.

@export var radius := 4.6
@export var water_y := -0.35
## sâu nhất ở giữa hồ (mét dưới mặt đất)
@export var center_depth := 1.4
## đáy sát bờ (mét dưới mặt đất)
@export var edge_depth := 0.6
@export var shape_amp := 0.3
@export var shape_seed := 1.3

const CLIFF_DIR := "res://assets/textures/hd2d/cliff/"


func _ready() -> void:
	_build_basin()
	var gs := get_node_or_null(^"/root/GameState")
	var season: String = gs.season() if gs else "summer"
	if season == "winter":
		$Life.visible = false
		$Life.process_mode = Node.PROCESS_MODE_DISABLED
		$Collider/Shape.disabled = true
		# mặt băng phủ kín miệng hồ, nằm trên lớp tuyết (SnowField y 0.07)
		$Water.position.y = 0.09
		($Water.material_override as ShaderMaterial).set_shader_parameter(&"frozen", 1.0)
		return
	for ext in ["ogg", "mp3", "wav"]:
		var p: String = "res://assets/sfx/pond_ambience." + ext
		if ResourceLoader.exists(p):
			var st: AudioStream = load(p)
			if "loop" in st:
				st.set(&"loop", true)
			$Ambience.stream = st
			$Ambience.play()
			break


func _process(_dt: float) -> void:
	# đêm: chuồn chuồn + vịt ẩn
	var night: float = DayNight.current_night
	var day := night < 0.5
	for n in [$Life/Dragonfly0, $Life/Dragonfly1, $Life/Ducks]:
		n.visible = day


## Bán kính bờ theo góc (giống hệt blob_shape.gdshaderinc và tools/gen_life.py blob()).
func shore_r(a: float) -> float:
	var s := 0.5 + 0.5 * (0.5 * sin(2.0 * a + shape_seed) + 0.3 * sin(3.0 * a + 1.7 * shape_seed) + 0.2 * sin(5.0 * a + 2.3 * shape_seed))
	return radius * (1.0 - shape_amp * s)


## Lòng chảo cát + vách bờ đất (mesh dựng lúc chạy, theo đúng hình bờ).
func _build_basin() -> void:
	var n := 96
	var rings: Array[float] = [0.0, 0.3, 0.55, 0.75, 0.9, 1.0]
	var bed := SurfaceTool.new()
	bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank := SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var r0 := shore_r(a0)
		var r1 := shore_r(a1)
		for q in rings.size() - 1:
			var fi := rings[q]
			var fo := rings[q + 1]
			var i0 := _bed_pt(d0, r0, fi)
			var i1 := _bed_pt(d1, r1, fi)
			var o0 := _bed_pt(d0, r0, fo)
			var o1 := _bed_pt(d1, r1, fo)
			for v in [i0, o0, o1, i0, o1, i1]:
				var depth: float = clampf(-v.y / center_depth, 0.0, 1.0)
				bed.set_color(Color.WHITE.lerp(Color(0.62, 0.7, 0.72), depth))
				bed.set_normal(Vector3.UP)
				bed.add_vertex(v)
		# vách bờ: nhìn từ trong hồ (pháp tuyến hướng vào tâm)
		var t0 := d0 * r0
		var t1 := d1 * r1
		var b0 := t0 + Vector3.DOWN * (edge_depth + 0.05)
		var b1 := t1 + Vector3.DOWN * (edge_depth + 0.05)
		var nrm := -(d0 + d1).normalized()
		for v in [t0, t1, b1, t0, b1, b0]:
			bank.set_color(Color(0, 0, 0))   # đỉnh vách ở y 0 (cliff shader: COLOR.r = top / 4)
			bank.set_normal(nrm)
			bank.add_vertex(v)
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_texture = load("res://assets/textures/hd2d/sand.png")
	bed_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bed_mat.uv1_triplanar = true
	bed_mat.uv1_world_triplanar = true
	bed_mat.uv1_scale = Vector3.ONE * (1.0 / 1.152)
	bed_mat.vertex_color_use_as_albedo = true
	bed_mat.roughness = 1.0
	var bed_mi := $Bed as MeshInstance3D
	bed_mi.position = Vector3.ZERO
	bed_mi.mesh = bed.commit()
	bed_mi.material_override = bed_mat
	var bank_mat := ShaderMaterial.new()
	bank_mat.shader = load("res://shaders/cliff.gdshader")
	for t in ["rock", "rock_b", "moss", "dark", "lip"]:
		bank_mat.set_shader_parameter(StringName(t + "_tex"), load(CLIFF_DIR + "cliff_%s.png" % t))
	bank_mat.set_shader_parameter(&"base_y", global_position.y - edge_depth)
	bank_mat.set_shader_parameter(&"lip_rows", 9.0)
	bank_mat.set_shader_parameter(&"moss_amount", 0.5)
	var bank_mi := MeshInstance3D.new()
	bank_mi.name = "Bank"
	bank_mi.mesh = bank.commit()
	bank_mi.material_override = bank_mat
	add_child(bank_mi)


func _bed_pt(d: Vector3, r: float, f: float) -> Vector3:
	var y := -edge_depth - (center_depth - edge_depth) * (1.0 - f * f)
	return d * r * f + Vector3(0, y, 0)
