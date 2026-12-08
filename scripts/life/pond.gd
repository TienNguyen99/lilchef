class_name Pond
extends Node3D
## Hồ: cá, ếch, chuồn chuồn, vịt... (node trong pond.tscn, chạy bằng AnimationPlayer).
## Hồ trũng thật: mặt nước thấp hơn mặt đất (water_y), lòng chảo sâu dần vào giữa, bờ đất dựng đứng có cỏ rủ
## Bờ là bãi cát thoai thoải (cát ướt ở mép nước). Nền làng khoét lỗ đúng mép bãi (terrain_map.gdshader, hole).
## Mùa đông: hồ đóng băng (tuyết phủ), sự sống ẩn, đi lên mặt băng được.
## Đêm: chuồn chuồn, vịt về tổ. Âm thanh: thả file assets/audio/sfx/pond_ambience.(ogg|mp3|wav) là có.

@export var radius := 4.6
@export var water_y := -0.35
## sâu nhất ở giữa hồ (mét dưới mặt đất)
@export var center_depth := 1.4
## bãi cát dốc từ mép nước lên mặt đất (mét)
@export var beach_width := 1.1
@export var shape_amp := 0.3
@export var shape_seed := 1.3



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
		var p: String = "res://assets/audio/sfx/pond_ambience." + ext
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


## Lòng hồ + bãi cát: đáy cát sâu dần vào giữa, ra tới mép nước thì bằng mặt nước rồi dốc thoải lên
## mặt đất trong beach_width mét (cát ướt sẫm ở mép nước -> cát khô). Nền làng khoét đúng mép ngoài bãi.
func _build_basin() -> void:
	var fb := 1.0 + beach_width / radius
	var rings: Array[float] = [0.0, 0.3, 0.55, 0.75, 0.9, 1.0, lerpf(1.0, fb, 0.35), lerpf(1.0, fb, 0.7), fb]
	var n := 96
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var r0 := shore_r(a0)
		var r1 := shore_r(a1)
		for q in rings.size() - 1:
			var i0 := _bed_pt(d0, r0, rings[q], fb)
			var i1 := _bed_pt(d1, r1, rings[q], fb)
			var o0 := _bed_pt(d0, r0, rings[q + 1], fb)
			var o1 := _bed_pt(d1, r1, rings[q + 1], fb)
			for v in [i0, o0, o1, i0, o1, i1]:
				st.set_color(_sand_tint(v.y))
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	st.generate_normals()
	# vật liệu theo độ cao: cát khô -> cát ướt -> sỏi mép nước -> cát -> bùn (shaders/lakebed.gdshader)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/lakebed.gdshader")
	mat.set_shader_parameter(&"sand_tex", load("res://assets/world/textures/hd2d/sand.png"))
	mat.set_shader_parameter(&"pebble_tex", load("res://assets/world/textures/hd2d/tiles/pebbles.png"))
	mat.set_shader_parameter(&"water_y", global_position.y + water_y)
	var mi := $Bed as MeshInstance3D
	mi.position = Vector3.ZERO
	mi.mesh = st.commit()
	mi.material_override = mat
	# khoét nền làng đúng mép ngoài bãi cát
	var ground: ShaderMaterial = load("res://assets/world/materials/hd2d/terrain_village.tres")
	if ground:
		ground.set_shader_parameter(&"hole", Vector3(global_position.x, global_position.z, radius * fb))
		ground.set_shader_parameter(&"shape_amp", shape_amp)
		ground.set_shader_parameter(&"shape_seed", shape_seed)


## Cát khô (mặt đất) -> cát ướt sẫm (mép nước) -> đáy dưới nước nhạt dần theo độ sâu.
func _sand_tint(y: float) -> Color:
	if y >= water_y:
		return Color(0.72, 0.68, 0.66).lerp(Color.WHITE, smoothstep(water_y, water_y * 0.3, y))
	return Color(0.8, 0.82, 0.8).lerp(Color(0.6, 0.68, 0.7), clampf((water_y - y) / (center_depth + water_y), 0.0, 1.0))


func _bed_pt(d: Vector3, r: float, f: float, fb: float) -> Vector3:
	var y: float
	if f <= 1.0:
		y = water_y - 0.04 - (center_depth + water_y) * (1.0 - f * f)
	else:
		y = lerpf(water_y - 0.04, 0.0, (f - 1.0) / (fb - 1.0))
	return d * r * f + Vector3(0, y, 0)
