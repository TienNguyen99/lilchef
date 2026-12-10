class_name DmgNumbers
extends CanvasLayer
## Số sát thương trên màn hình.
## Ít quái trúng đòn: số bay lên ngay trên đầu từng con.
## Nhiều quái cùng lúc: số gom thành vài "hạt", bay vòng về bộ đếm TỔNG ở góc phải (dưới bản đồ),
## mỗi hạt tới nơi thì bộ đếm nảy lên + hiện "+N". Ngừng đánh 3 giây thì bộ đếm mờ đi và về 0.

const MANY := 8            # số đòn trúng trong WINDOW giây coi là "nhiều"
const WINDOW := 0.3
const MAX_FLOAT := 24      # tối đa số bay trên đầu cùng lúc
const IDLE_RESET := 3.0

var _recent: Array[float] = []
var _t := 0.0
var _total := 0.0
var _shown := 0.0
var _idle := 99.0
var _pop := 0.0
var _floating := 0
var _merged := false   # đã vào chế độ gộp (nhiều quái) thì mới hiện bộ đếm tổng
var _box: VBoxContainer
var _cap: Label
var _num: Label
var _plus: Label


func _ready() -> void:
	layer = 8
	_box = VBoxContainer.new()
	# góc trái, ngay dưới hàng tim: chỗ trống, không đè quái / bản đồ / sổ công thức bên phải
	_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_box.offset_left = 24
	_box.offset_top = 172   # dưới bảng máu/giáp/dash (StatusBars, HUD v4)
	_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override(&"separation", -4)
	add_child(_box)
	_box.visible = FX.SHOW_TEXT
	_cap = _mk("TOTAL DMG", 22, Color(1, 0.8, 0.5))
	_box.add_child(_cap)
	_num = _mk("0", 64, Color(1, 0.95, 0.8))
	_box.add_child(_num)
	_plus = _mk("", 28, Color(1, 0.85, 0.3))
	_box.add_child(_plus)
	_box.modulate.a = 0.0


func _mk(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.06, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", maxi(4, UISkin.fs(size) / 3))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Màu số của đồng đội (theo peer id), số của mình giữ trắng/vàng/cam
const ALLY_COL := [Color(0.45, 0.9, 1.0), Color(0.6, 1.0, 0.45), Color(1.0, 0.55, 0.85), Color(0.75, 0.6, 1.0)]


## Nhận các đòn trúng của frame này: mỗi phần tử [Vector2 vị trí, float sát thương, int peer gây ra].
## me = peer của máy này. Chỉ sát thương của mình mới bay về / cộng vào bộ đếm TỔNG;
## của đồng đội hiện số nhỏ trên đầu quái theo màu người đó.
func feed(all_events: Array, me: int) -> void:
	if not FX.SHOW_TEXT:   # số sát thương + bộ đếm TOTAL tắt cùng chữ nổi
		return
	var events: Array = []
	var allies := 0
	var cam0 := get_viewport().get_camera_3d()
	for e in all_events:
		var owner_id: int = int(e[2]) if e.size() > 2 else me
		if owner_id == me or owner_id == 0:
			events.append(e)
		elif allies < 4 and cam0 and _floating < MAX_FLOAT:
			allies += 1
			var w0 := Vector3(e[0].x, 1.6, e[0].y)
			if not cam0.is_position_behind(w0):
				_float_over(cam0.unproject_position(w0), float(e[1]), ALLY_COL[owner_id % ALLY_COL.size()], 10)
	if events.is_empty():
		return
	_idle = 0.0
	for e in events:
		_recent.append(_t)
	while not _recent.is_empty() and _t - _recent[0] > WINDOW:
		_recent.pop_front()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _recent.size() <= MANY:
		for e in events.slice(0, 10):
			var p: Vector2 = e[0]
			var w := Vector3(p.x, 1.6, p.y)
			# user 2026-12-06: quái theo đợt ít khi tới ngưỡng gom -> số nảy trên đầu quái rồi bay về TOTAL (bộ đếm nảy +N)
			if cam.is_position_behind(w) or _floating >= MAX_FLOAT:
				_total += float(e[1])
				continue
			var sp := cam.unproject_position(w)
			var crit: bool = e.size() > 4 and e[4]   # chí mạng / trúng điểm yếu sơ chế: số to vàng cam
			_float_over(sp, float(e[1]), Color(1.0, 0.62, 0.2) if crit else Color(0, 0, 0, 0), 48 if crit else 0)
			get_tree().create_timer(0.45).timeout.connect(_fly_to_total.bind(sp + Vector2(0, -30), float(e[1])))
		return
	_merged = true
	# nhiều quái: gom thành tối đa 3 hạt bay về bộ đếm
	var sum := 0.0
	for e in events:
		sum += float(e[1])
	var n := mini(3, events.size())
	for k in n:
		var e: Array = events[randi() % events.size()]
		var p: Vector2 = e[0]
		var w := Vector3(p.x, 1.6, p.y)
		var sp := cam.unproject_position(w) if not cam.is_position_behind(w) else get_viewport().get_visible_rect().size / 2.0
		_fly_to_total(sp, sum / n)


## Số bay lên trên đầu quái: nảy to rồi nhỏ, càng đau càng to và càng vàng/cam
func _float_over(at: Vector2, dmg: float, tint := Color(0, 0, 0, 0), force_size := 0) -> void:
	var size := 26 if dmg < 30.0 else (34 if dmg < 100.0 else 46)
	var col := Color(1, 1, 1) if dmg < 30.0 else (Color(1, 0.88, 0.35) if dmg < 100.0 else Color(1, 0.55, 0.2))
	if tint.a > 0.0:
		col = tint
	if force_size > 0:
		size = force_size
	var l := _mk(str(roundi(dmg)), size, col)
	add_child(l)
	l.reset_size()
	l.pivot_offset = l.size / 2.0
	l.position = at - l.size / 2.0 + Vector2(randf_range(-22, 22), randf_range(-8, 8))
	l.scale = Vector2.ONE * 1.8
	_floating += 1
	var tw := l.create_tween().set_parallel(true)
	# nảy to -> đứng yên đọc được ~0.6s -> trôi lên và mờ dần
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 60.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.75)
	tw.chain().tween_callback(func():
		_floating -= 1
		l.queue_free())


## Hạt số bay theo đường cong về bộ đếm tổng, tới nơi thì cộng + bộ đếm nảy
func _fly_to_total(from: Vector2, amount: float) -> void:
	var l := _mk(str(roundi(amount)), 26, Color(1, 0.85, 0.35))
	add_child(l)
	l.reset_size()
	var target := _num.get_global_rect().get_center() - l.size / 2.0
	var start := from - l.size / 2.0
	var ctrl := start.lerp(target, 0.35) + Vector2(randf_range(-160, 160), -220.0)
	l.position = start
	l.scale = Vector2.ONE * 1.3
	var tw := l.create_tween()
	tw.tween_method(func(t: float):
		var a := start.lerp(ctrl, t)
		var b := ctrl.lerp(target, t)
		l.position = a.lerp(b, t)
		l.scale = Vector2.ONE * lerpf(1.3, 0.7, t), 0.0, 1.0, randf_range(0.65, 0.85)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		_total += amount
		_pop = 1.0
		_plus.text = "+%d" % roundi(amount)
		_plus.modulate.a = 1.0
		l.queue_free())


func _process(delta: float) -> void:
	_t += delta
	_idle += delta
	_pop = maxf(_pop - delta * 4.0, 0.0)
	# số chạy dần lên tổng thật
	_shown = move_toward(_shown, _total, maxf(absf(_total - _shown) * delta * 8.0, 1.0))
	_num.text = _fmt(roundi(_shown))
	_num.pivot_offset = Vector2(0.0, _num.size.y / 2.0)
	_num.scale = Vector2.ONE * (1.0 + _pop * 0.35)
	_num.add_theme_color_override(&"font_color", Color(1, 0.95, 0.8).lerp(Color(1, 0.7, 0.2), _pop))
	_plus.modulate.a = maxf(_plus.modulate.a - delta * 1.5, 0.0)
	var want := 1.0 if _total > 0.0 and _idle < IDLE_RESET else 0.0
	_box.modulate.a = move_toward(_box.modulate.a, want, delta * (6.0 if want > 0.0 else 1.5))
	if want == 0.0 and _box.modulate.a <= 0.0:
		_total = 0.0
		_shown = 0.0
		_merged = false


static func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
