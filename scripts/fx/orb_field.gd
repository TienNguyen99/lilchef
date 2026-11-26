class_name OrbField
extends MultiMeshInstance3D
## Hạt thưởng bay vào người (pha lê Cảm Hứng khi quái chết, xu vàng khi dọn phòng, hạt giống...).
## Mỗi hạt: bật tung ra -> rơi nảy trên đất một chút -> hút thẳng vào người chơi gần nhất -> "ting".
## Một MultiMesh duy nhất cho mọi hạt: hàng trăm hạt vẫn nhẹ. Chỉ là hiệu ứng (giá trị đã cộng ở chỗ khác).

const MAX := 320
const GROUND := 0.14

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _t := PackedFloat32Array()
var _delay := PackedFloat32Array()
var _size := PackedFloat32Array()
var _col := PackedColorArray()
var _n := 0
## chuỗi nhặt liên tục -> tiếng "ting" cao dần
var _streak := 0.0
var _tick := 0.0


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	# ngôi sao 4 cánh pixel (tools/gen_sprites.py build_star), giữ nét pixel
	m.albedo_texture = preload("res://assets/sprites/orb_star.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.no_depth_test = true
	q.material = m
	mm.mesh = q
	multimesh = mm
	for arr in [_pos, _vel]:
		arr.resize(MAX)
	for arr in [_t, _delay, _size]:
		arr.resize(MAX)
	_col.resize(MAX)


## n hạt màu col, cỡ size, bật ra từ at; spread = độ văng ngang; hover = thời gian nằm đất trước khi bay vào
func burst(at: Vector3, n: int, col: Color, size := 0.16, spread := 3.0, hover := 0.5) -> void:
	for k in n:
		var i := _n
		if _n >= MAX:
			i = randi() % MAX  # đầy thì thay hạt ngẫu nhiên
		else:
			_n += 1
		var a := randf() * TAU
		var sp := randf_range(0.4, 1.0) * spread
		_pos[i] = at + Vector3(0, 0.4, 0)
		_vel[i] = Vector3(cos(a) * sp, randf_range(4.0, 6.5), sin(a) * sp)
		_t[i] = 0.0
		_delay[i] = hover + randf_range(0.0, 0.25)
		_size[i] = size * randf_range(0.85, 1.15)
		_col[i] = col


func _nearest_player(p: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for pl in get_tree().get_nodes_in_group(&"player"):
		var n3 := pl as Node3D
		if n3 == null or n3.get(&"dead") == true:
			continue
		var d := n3.global_position.distance_squared_to(p)
		if d < bd:
			bd = d
			best = n3
	return best


func _process(delta: float) -> void:
	_streak = maxf(_streak - delta * 2.5, 0.0)
	_tick -= delta
	var mm := multimesh
	var i := 0
	while i < _n:
		_t[i] += delta
		var p := _pos[i]
		var v := _vel[i]
		if _t[i] < _delay[i]:
			# rơi + nảy trên đất
			v.y -= 20.0 * delta
			p += v * delta
			if p.y < GROUND:
				p.y = GROUND
				v.y = -v.y * 0.42
				v.x *= 0.7
				v.z *= 0.7
		else:
			var pl := _nearest_player(p)
			if pl == null:
				p += v * delta
			else:
				var tgt := pl.global_position + Vector3.UP * 0.8
				var to := tgt - p
				var speed := 6.0 + (_t[i] - _delay[i]) * 40.0
				v = v.lerp(to.normalized() * speed, minf(delta * 9.0, 1.0))
				p += v * delta
				if to.length() < 0.4:
					_collect(i, tgt)
					continue
		_pos[i] = p
		_vel[i] = v
		var pulse := 1.0 + sin(_t[i] * 14.0 + float(i)) * 0.18
		var s := _size[i] * pulse * 1.6
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s)), p))
		mm.set_instance_color(i, _col[i])
		i += 1
	mm.visible_instance_count = _n


func _collect(i: int, at: Vector3) -> void:
	if _tick <= 0.0:
		_tick = 0.04
		Sfx.play(&"step", -14.0, 1.6 + minf(_streak, 1.2), 0.02, 0.25)
		_streak += 0.06
		FX.sparks(get_parent(), at, _col[i], 4, 2.5, 0.18, false, 0.08)
	# xoá bằng cách đưa hạt cuối vào chỗ này
	_n -= 1
	if i != _n:
		_pos[i] = _pos[_n]
		_vel[i] = _vel[_n]
		_t[i] = _t[_n]
		_delay[i] = _delay[_n]
		_size[i] = _size[_n]
		_col[i] = _col[_n]
