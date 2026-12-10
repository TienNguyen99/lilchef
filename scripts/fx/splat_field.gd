class_name SplatField
extends MultiMeshInstance3D
## Vết nước quả loang trên sàn khi quái chết, đọng lại cả trận rồi phai dần (sàn "kể chuyện" trận đánh).
## Một MultiMesh, vòng tròn MAX vết: vết cũ nhất bị thay khi đầy.

const MAX := 220
const LIFE := 40.0      # giây trước khi phai hết
const FADE := 8.0
const PX := 0.036

var _t := PackedFloat32Array()
var _cus := PackedColorArray()
var _next := 0


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.instance_count = MAX
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/fx/splat.gdshader")
	mat.render_priority = -2
	material_override = mat
	_t.resize(MAX)
	_cus.resize(MAX)
	for i in MAX:
		_t[i] = LIFE + 1.0
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## Thêm vết tại p (mặt đất x,z). size_px: cạnh vết tính bằng pixel (30 ~ quái nhỏ, 56+ quái to).
func add(p: Vector2, color: Color, size_px := 30) -> void:
	var i := _next
	_next = (_next + 1) % MAX
	var n := float(size_px)
	var side := n * PX
	var b := Basis.IDENTITY   # không xoay: giữ lưới pixel thẳng hàng với camera
	b = b.scaled(Vector3(side, 1.0, side))
	# đặt khớp lưới pixel để không nhoè
	var gx := snappedf(p.x, PX)
	var gz := snappedf(p.y, PX)
	multimesh.set_instance_transform(i, Transform3D(b, Vector3(gx, 0.012 + i * 0.00002, gz)))
	multimesh.set_instance_color(i, color)
	_cus[i] = Color(randf(), 1.0, n, 0.0)
	multimesh.set_instance_custom_data(i, _cus[i])
	_t[i] = 0.0


func _process(dt: float) -> void:
	for i in MAX:
		if _t[i] > LIFE:
			continue
		_t[i] += dt
		if _t[i] > LIFE - FADE:
			var a := clampf((LIFE - _t[i]) / FADE, 0.0, 1.0)
			a = floorf(a * 4.0) / 4.0     # phai theo bậc
			var c := _cus[i]
			if c.g != a:
				c.g = a
				_cus[i] = c
				multimesh.set_instance_custom_data(i, c)
			if _t[i] > LIFE:
				multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
