extends Node
## Âm thanh hiệu ứng. Chỉ phát file âm thanh thật trong res://assets/sfx/ (không tự tổng hợp tiếng).
## Mỗi tên có thể có nhiều biến thể: swing.ogg, swing_2.ogg, swing_3.ogg... -> chọn ngẫu nhiên.
## Thiếu file thì im lặng, không lỗi.

const DIR := "res://assets/sfx/"
const EXTS := ["ogg", "wav", "mp3"]
const POOL := 16
## Không phát lại cùng một tiếng nhanh hơn khoảng này (tránh 20 quái trúng đòn = 20 tiếng chồng nhau)
const MIN_GAP_MS := 60
## Số tiếng cùng tên được kêu cùng lúc (mặc định)
const MAX_VOICES := 3
## Tiếng dài / to: giãn cách lớn hơn và ít tiếng chồng hơn. [gap ms, số tiếng cùng lúc]
const RULES := {
	&"boom": [260, 2],
	&"pop": [110, 2],
	&"tech_fire": [150, 2],
	&"tech_sizzle": [200, 1],
	&"chain_done": [200, 1],
}
## Thay tiếng: tên gọi -> các tiếng thật sẽ phát (chọn ngẫu nhiên). Không còn tiếng nổ:
## nổ to = va kim loại / vỡ băng; nổ nhỏ = leng keng kim loại. (Pixabay, xem CREDITS_pixabay.txt)
const ALIASES := {
	&"boom": [&"impact_metal", &"impact_ice"],
	&"pop": [&"impact_ting", &"impact_metal"],
	&"death_veg": [&"hit_veg", &"death_fruit"],
	&"tech_plate": [&"impact_ting"],
}
## File Pixabay có thể dài: mặc định chỉ phát tối đa chừng này giây rồi tắt dần
const DEFAULT_MAX_LEN := 1.6
const LONG_OK := {&"reward": 2.5, &"chain_done": 2.5, &"sparkle": 2.0, &"tech_sizzle": 2.5}
## Cùng tiếng lặp lại nhanh (trong khoảng này) thì nhỏ dần, tránh "spam" chói tai
const STREAK_MS := 500
const STREAK_DB := 3.0
const STREAK_MAX_DB := 9.0

var _bank: Dictionary = {}  # StringName -> Array[AudioStream]
var _last: Dictionary = {}  # StringName -> ms
var _streak: Dictionary = {}  # StringName -> số lần lặp nhanh liên tiếp
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)


func _variants(name: StringName) -> Array:
	if _bank.has(name):
		return _bank[name]
	var out: Array = []
	if ALIASES.has(name):
		for a in ALIASES[name]:
			out.append_array(_variants(a))
		_bank[name] = out
		return out
	for suffix in ["", "_2", "_3", "_4", "_5"]:
		for e in EXTS:
			var path := "%s%s%s.%s" % [DIR, name, suffix, e]
			if ResourceLoader.exists(path):
				out.append(load(path))
				break
	_bank[name] = out
	return out


## volume_db: âm lượng tương đối; pitch: cao độ gốc (thêm dao động ngẫu nhiên nhỏ)
## max_len > 0: chỉ phát chừng đó giây rồi tắt dần (file dài như tiếng chảo xèo)
func play(name: StringName, volume_db := 0.0, pitch := 1.0, jitter := 0.06, max_len := 0.0) -> void:
	var v := _variants(name)
	if v.is_empty():
		return
	var now := Time.get_ticks_msec()
	var rule: Array = RULES.get(name, [MIN_GAP_MS, MAX_VOICES])
	var since := now - int(_last.get(name, -100000))
	if since < int(rule[0]):
		return
	var voices := 0
	for q in _players:
		if q.playing and q.get_meta(&"sfx", &"") == name:
			voices += 1
	if voices >= int(rule[1]):
		return
	_streak[name] = int(_streak.get(name, 0)) + 1 if since < STREAK_MS else 0
	_last[name] = now
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.set_meta(&"sfx", name)
	volume_db -= minf(float(_streak[name]) * STREAK_DB, STREAK_MAX_DB)
	if p.has_meta(&"fade"):
		var old_tw: Tween = p.get_meta(&"fade")
		if old_tw and old_tw.is_valid():
			old_tw.kill()
		p.remove_meta(&"fade")
	p.stream = v[randi() % v.size()]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	p.play()
	if max_len <= 0.0:
		max_len = LONG_OK.get(name, DEFAULT_MAX_LEN)
	if p.stream.get_length() > max_len:
		var tw := p.create_tween()
		tw.tween_interval(max_len)
		tw.tween_property(p, "volume_db", -40.0, 0.25)
		tw.tween_callback(p.stop)
		p.set_meta(&"fade", tw)
