extends Node
## Nhịp một khu rừng (docs/region1_design.md): các đợt thú, dọn xong thì mở khe ra phía bắc.
## Bản thử khu 1 Bìa Rừng: 2 đợt lợn; bước qua khe ra thì báo dọn khu rồi tải lại cảnh (chưa nối khu kế).
## IsoRoom thêm node này khi chạy -- --iso --glade=bia_rung.

## Số lợn mỗi đợt
const WAVES := [10, 13]
## Nghỉ giữa hai đợt (s)
const WAVE_GAP := 2.5

var _hg: Node
var _horde: HordeManager
var _wave := -1
var _gap := 1.0
var _open := false
var _done := false
var _started := false


func _ready() -> void:
	_hg = get_parent()
	_horde = _hg.get_node(^"Horde") as HordeManager
	_horde.endless = false
	_horde.target_count = 0
	_horde.kind_pool = PackedInt32Array([0])


func _process(delta: float) -> void:
	if not _started:   # chờ cảnh dựng xong: đặt người chơi ở lối vào phía nam
		var p: Node3D = _hg.call(&"local_player") as Node3D
		if p == null:
			return
		_started = true
		_horde.clear_all()
		p.global_position = Vector3(0.0, p.global_position.y, IsoRoom.HALF.y - 2.0)
	if not _horde.stun_events.is_empty():
		print("[glade] stun x%d" % _horde.stun_events.size())
	for sp in _horde.stun_events:   # lợn húc lăn đâm vào gỗ: choáng
		var at := Vector3(sp.x, 0.6, sp.y)
		FX.impact_star(_hg, at, Color(1.0, 0.9, 0.6), 1.3, 0.18)
		FX.sparks(_hg, at, Color(1.0, 0.8, 0.45), 14, 4.0)
		FX.debris(_hg, Vector3(sp.x, 0.2, sp.y), 6, 1.4, Color(0.42, 0.34, 0.25))
	_horde.stun_events.clear()
	if _done:
		return
	if _horde.alive_count > 0:
		return
	if _wave + 1 < WAVES.size():
		_gap -= delta
		if _gap <= 0.0:
			_wave += 1
			_gap = WAVE_GAP
			print("[glade] wave %d: %d boars" % [_wave + 1, WAVES[_wave]])
			var pl0: Node3D = _hg.call(&"local_player") as Node3D
			var pp := Vector2(pl0.global_position.x, pl0.global_position.z) if pl0 else Vector2.ZERO
			var ah := _horde.arena_half
			for i in _horde.spawn_group(WAVES[_wave], 0.0):
				# lợn lao ra từ bìa rừng phía bắc / đông / tây, xa người chơi (không mọc ngay cạnh)
				var q := pp
				for t in 8:
					match randi() % 3:
						0: q = Vector2(randf_range(-ah.x + 2.0, ah.x - 2.0), -ah.y)
						1: q = Vector2(-ah.x, randf_range(-ah.y + 2.0, 1.0))
						_: q = Vector2(ah.x, randf_range(-ah.y + 2.0, 1.0))
					if q.distance_to(pp) > 9.0:
						break
				_horde.pos[i] = q
				_horde.target[i] = q
		return
	if not _open:
		_open = true
		IsoRoom.open_exit()
		print("[glade] exit open")
		FX.sparkle(_hg, Vector3(0.0, 0.8, -IsoRoom.HALF.y), Color(1.0, 0.85, 0.5), 18, 1.6)
	var pl: Node3D = _hg.call(&"local_player") as Node3D
	if pl and pl.global_position.z < -IsoRoom.HALF.y - 0.6:
		_done = true
		print("[glade] bia_rung clear")
		get_tree().create_timer(0.8).timeout.connect(get_tree().reload_current_scene)
