class_name RavineArena
extends Node3D
## Khu đánh nhau kiểu khe núi (concept docs/art_tests/arena_concept_ravine.png, user duyệt 2026-12-06):
## vách đá 3D bao quanh sân (bắc cao, đông/tây vừa, nam thấp cho camera nhìn vào), chừa khe ở lối ra,
## đồ trang trí sát chân vách, đèn lồng có ánh sáng ấm. Vách và nền bằng shader; đồ trang trí là sprite PixelLab.

const TEXEL := 0.036   # m mỗi điểm ảnh (luật mật độ chung)

@export var rock_material: ShaderMaterial   # shaders/ravine_rock.gdshader (vách + mặt trên), chỉnh màu trong editor
@export var decor: Array[Texture2D] = []
@export var lantern_tex: Texture2D
@export var half := Vector2(16.4, 12.5)   # nửa kích thước vòng vách (sát tường va chạm ±16.5 / ±12.6)
@export var corner_r := 3.5
@export var north_h := 3.6
@export var side_h := 2.8
@export var south_h := 0.9
@export var gap_half := 2.4
@export var lantern_color := Color(1.0, 0.68, 0.36)

var _mat: Material
var _top_mat: Material
var _built: Array[Node] = []


func _ready() -> void:
	_mat = rock_material
	_top_mat = rock_material   # shader tự tô mặt trên (pháp tuyến hướng lên) thành đất rêu


## gaps[d] = true: có lối ra hướng d (0 bắc, 1 đông, 2 nam, 3 tây). seed: mỗi khu một dáng.
func build(gaps: Array, seed_v: int) -> void:
	for n in _built:
		if is_instance_valid(n):
			n.queue_free()
	_built.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 0.18
	var pts := _ring(0.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_pts := pts.size()
	var P: Array[Vector3] = []
	var H: PackedFloat32Array = []
	var open: Array[bool] = []
	for i in n_pts:
		var p: Vector2 = pts[i][0]
		var nrm: Vector2 = pts[i][1]
		var o := 0.1 + 0.5 * (noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5)
		p += nrm * o
		var h := side_h + (north_h - side_h) * maxf(0.0, -nrm.y) - (side_h - south_h) * maxf(0.0, nrm.y)
		h *= 0.85 + 0.3 * (noise.get_noise_2d(p.x * 2.1 + 40.0, p.y * 2.1) * 0.5 + 0.5)
		h = snappedf(h, 0.18)   # bậc gờ đá
		P.append(Vector3(p.x, 0.0, p.y))
		H.append(h)
		open.append(_in_gap(p, gaps))
	for i in n_pts:
		var j := (i + 1) % n_pts
		if open[i] or open[j]:
			continue
		var a := P[i]
		var b := P[j]
		var at := a + Vector3.UP * H[i]
		var bt := b + Vector3.UP * H[j]
		var inward := -Vector3(pts[i][1].x, 0, pts[i][1].y)
		_quad(st, a, b, bt, at, inward)
		# nắp đỉnh: dải phẳng ra ngoài 9 m
		var ao := at + Vector3(pts[i][1].x, 0, pts[i][1].y) * 9.0
		var bo := bt + Vector3(pts[j][1].x, 0, pts[j][1].y) * 9.0
		_quad(top, at, bt, bo, ao, Vector3.UP)
	# hai mép khe: mặt cắt ngang để khỏi nhìn thấy vách mỏng như giấy
	for i in n_pts:
		var j := (i + 1) % n_pts
		if open[i] != open[j]:
			var k := i if not open[i] else j
			var a := P[k]
			var nn := Vector3(pts[k][1].x, 0, pts[k][1].y)
			_quad(st, a, a + nn * 9.0, a + nn * 9.0 + Vector3.UP * H[k], a + Vector3.UP * H[k],
					Vector3(-nn.z, 0, nn.x))
	_add_mesh(st, _mat)
	_add_mesh(top, _top_mat)
	_place_decor(P, open, pts, rng)


func _add_mesh(st: SurfaceTool, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)
	_built.append(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(v)


## Điểm trên vòng chữ nhật bo góc + pháp tuyến hướng ra ngoài, cách nhau ~step m.
func _ring(step: float) -> Array:
	var out := []
	var hx := half.x - corner_r
	var hz := half.y - corner_r
	var segs := [
		[Vector2(-hx, -half.y), Vector2(hx, -half.y), Vector2(0, -1)],
		[Vector2(half.x, -hz), Vector2(half.x, hz), Vector2(1, 0)],
		[Vector2(hx, half.y), Vector2(-hx, half.y), Vector2(0, 1)],
		[Vector2(-half.x, hz), Vector2(-half.x, -hz), Vector2(-1, 0)],
	]
	var corners := [Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz), Vector2(-hx, -hz)]
	for s in 4:
		var a: Vector2 = segs[s][0]
		var b: Vector2 = segs[s][1]
		var n := int(a.distance_to(b) / step)
		for k in n:
			out.append([a.lerp(b, float(k) / n), segs[s][2]])
		var c: Vector2 = corners[s]
		var a0 := atan2(segs[s][2].y, segs[s][2].x)
		var arc_n := int(corner_r * PI * 0.5 / step)
		for k in arc_n:
			var ang := a0 + PI * 0.5 * float(k) / arc_n
			var nn := Vector2.from_angle(ang)
			out.append([c + nn * corner_r, nn])
	return out


func _in_gap(p: Vector2, gaps: Array) -> bool:
	var dirs := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	for d in 4:
		if not gaps[d]:
			continue
		var n: Vector2 = dirs[d]
		if p.dot(n) > 0.0 and absf(p.dot(n.orthogonal())) < gap_half:
			return true
	return false


## Đồ trang trí sát chân vách (không lấn sân, không chắn khe), đèn lồng hai bên mỗi khe.
func _place_decor(P: Array[Vector3], open: Array[bool], pts: Array, rng: RandomNumberGenerator) -> void:
	if decor.is_empty():
		return
	var i := 0
	while i < P.size():
		i += rng.randi_range(3, 7)
		if i >= P.size() or open[i]:
			continue
		var nn := Vector3(pts[i][1].x, 0, pts[i][1].y)
		var sp := GroundSprite.make(decor[rng.randi() % decor.size()])
		add_child(sp)
		_built.append(sp)
		sp.position = P[i] - nn * rng.randf_range(0.3, 0.9)
	if lantern_tex == null:
		return
	for k in P.size():
		var j := (k + 1) % P.size()
		if open[k] != open[j]:
			var s := k if not open[k] else j
			var nn := Vector3(pts[s][1].x, 0, pts[s][1].y)
			var lp := P[s] - nn * 0.8
			var sp := GroundSprite.make(lantern_tex)
			add_child(sp)
			_built.append(sp)
			sp.position = lp
			var l := OmniLight3D.new()
			l.light_color = lantern_color
			l.light_energy = 1.6
			l.omni_range = 5.5
			l.shadow_enabled = false
			add_child(l)
			_built.append(l)
			l.position = lp + Vector3.UP * 1.0
