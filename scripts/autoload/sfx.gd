extends Node
## Âm thanh hiệu ứng. Chọn tiếng cho từng hiệu ứng trong assets/audio/sfx/sfx_bank.tres
## (mở file đó trong Inspector: kéo mp3 vào, bấm "Nghe thử", chỉnh dB / độ dài / giãn cách).
## Tên không có trong bảng thì im lặng, không lỗi.

const BANK := preload("res://assets/audio/sfx/sfx_bank.tres")
const POOL := 16
## Cùng tiếng lặp lại nhanh (trong khoảng này) thì nhỏ dần, tránh "spam" chói tai
const STREAK_MS := 500
const STREAK_DB := 3.0
const STREAK_MAX_DB := 9.0

var _entries: Dictionary = {}  # StringName -> SfxEntry
var _last: Dictionary = {}  # StringName -> ms
var _streak: Dictionary = {}  # StringName -> số lần lặp nhanh liên tiếp
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for e in BANK.entries:
		if e:
			_entries[e.id] = e
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)


## volume_db: cộng thêm vào âm lượng trong bảng; pitch: cao độ gốc (thêm dao động ngẫu nhiên nhỏ)
## max_len > 0: ghi đè độ dài tối đa trong bảng
func play(name: StringName, volume_db := 0.0, pitch := 1.0, jitter := 0.06, max_len := 0.0) -> void:
	var e: SfxEntry = _entries.get(name)
	if e == null or e.sounds.is_empty():
		return
	var now := Time.get_ticks_msec()
	var since := now - int(_last.get(name, -100000))
	if since < e.gap_ms:
		return
	var voices := 0
	for q in _players:
		if q.playing and q.get_meta(&"sfx", &"") == name:
			voices += 1
	if voices >= e.voices:
		return
	_streak[name] = int(_streak.get(name, 0)) + 1 if since < STREAK_MS else 0
	_last[name] = now
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.set_meta(&"sfx", name)
	if p.has_meta(&"fade"):
		var old_tw: Tween = p.get_meta(&"fade")
		if old_tw and old_tw.is_valid():
			old_tw.kill()
		p.remove_meta(&"fade")
	p.stream = e.sounds.pick_random()
	p.volume_db = e.volume_db + volume_db - minf(float(_streak[name]) * STREAK_DB, STREAK_MAX_DB)
	p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	p.play()
	var len := max_len if max_len > 0.0 else e.max_len
	if len > 0.0 and p.stream.get_length() > len:
		var tw := p.create_tween()
		tw.tween_interval(len)
		tw.tween_property(p, "volume_db", -40.0, 0.25)
		tw.tween_callback(p.stop)
		p.set_meta(&"fade", tw)
