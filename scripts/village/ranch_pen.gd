extends Node3D
## Con vật đang nuôi (GameState.ranch) đi lang thang quanh chuồng cạnh Bếp.

const RADIUS := 2.2
var _pets: Array = []   # {node, target, wait}


func _ready() -> void:
	GameState.garden_changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for p in _pets:
		(p.node as Node).queue_free()
	_pets.clear()
	for id in GameState.ranch():
		var sp := Sprite3D.new()
		sp.texture = GameState.animal_tex(id)
		sp.pixel_size = 0.035
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.offset.y = 16
		add_child(sp)
		sp.position = _rand_spot()
		_pets.append({"node": sp, "target": _rand_spot(), "wait": randf() * 2.0})


func _rand_spot() -> Vector3:
	var v := Vector2.from_angle(randf() * TAU) * randf() * RADIUS
	return Vector3(v.x, 0, v.y)


func _process(delta: float) -> void:
	for p in _pets:
		var sp: Sprite3D = p.node
		if p.wait > 0.0:
			p.wait -= delta
			continue
		var d: Vector3 = p.target - sp.position
		if d.length() < 0.05:
			p.target = _rand_spot()
			p.wait = randf_range(1.0, 3.5)
			continue
		sp.position += d.normalized() * minf(0.6 * delta, d.length())
		sp.flip_h = d.x > 0.0   # hình gốc quay trái
		sp.position.y = absf(sin(Time.get_ticks_msec() * 0.012)) * 0.04
