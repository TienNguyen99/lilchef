class_name DialogueBox
extends CanvasLayer
## Khung thoại ngắn (story_design mục 9): dưới màn hình, tối đa 2 dòng, bấm để qua.
## Vẽ bằng code như HUD v4: giấy kem, viền mực, chỉ vàng có hạt, chân dung tạm (vòng tròn màu + chữ cái đầu).
## Dùng: DialogueBox.play(node, StoryData.lines("0.1")).finished.connect(...)

signal finished
## Câu cuối có lựa chọn: phát chỉ số lựa chọn (trước finished)
signal chosen(idx: int)

const W := 980.0
const H := 132.0
const PORT := 92.0

var _lines: Array = []
var _i := 0
var _t := 0.0
var _box: Control
var _text: Label
var _auto_t := 0.0
var _choices: Array = []
var _pick := 0
var _choice_rects: Array[Rect2] = []


## auto > 0: tự qua câu sau chừng đó giây (ký ức chớp, không chặn tay khi đang đánh)
static func play(owner: Node, lines: Array, auto := 0.0, choices: Array = []) -> DialogueBox:
	var d := DialogueBox.new()
	d._lines = lines
	d._choices = choices
	d._auto_t = auto
	owner.get_tree().current_scene.add_child(d)
	return d


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = -W * 0.5
	_box.offset_right = W * 0.5
	_box.offset_top = -H - 40.0
	_box.offset_bottom = -40.0
	_box.draw.connect(_draw_box)
	_box.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if _choosing():
				for i in _choice_rects.size():
					if _choice_rects[i].has_point(e.position):
						_pick = i
						_choose()
				return
			_next()
		elif e is InputEventMouseMotion and _choosing():
			for i in _choice_rects.size():
				if _choice_rects[i].has_point(e.position):
					_pick = i)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_box)
	_text = Label.new()
	_text.position = Vector2(PORT + 44.0, 34.0)
	_text.size = Vector2(W - PORT - 80.0, H - 48.0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.max_lines_visible = 2
	_text.add_theme_font_size_override(&"font_size", UISkin.fs(22))
	_text.add_theme_color_override(&"font_color", UISkin.INK)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_text)
	if _lines.is_empty():
		queue_free.call_deferred()
		finished.emit.call_deferred()
		return
	_show()
	if "--auto-talk" in OS.get_cmdline_user_args() and _choices.is_empty():
		_auto_t = 1.6
	if not _choices.is_empty():
		var ap := Array(OS.get_cmdline_user_args()).filter(func(a): return String(a).begins_with("--auto-choice="))
		if not ap.is_empty():
			_auto_choice(int(String(ap[0]).get_slice("=", 1)))
	if _auto_t > 0.0:
		_auto()


func _auto() -> void:
	while is_inside_tree():
		await get_tree().create_timer(_auto_t, true).timeout
		if is_inside_tree() and _text.visible_ratio < 1.0:
			_text.visible_ratio = 1.0
		if is_inside_tree():
			_next()


func _show() -> void:
	_text.text = String(_lines[_i][1])
	_text.visible_ratio = 0.0
	_t = 0.0
	_box.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = minf(1.0, _t * 40.0 / maxf(_text.text.length(), 1.0))
	_box.queue_redraw()


## Thử: tự qua hết các câu rồi chọn lựa chọn idx
func _auto_choice(idx: int) -> void:
	while is_inside_tree() and not _choosing():
		await get_tree().create_timer(1.4, true).timeout
		if is_inside_tree() and not _choosing():
			_next()
	await get_tree().create_timer(1.2, true).timeout
	if is_inside_tree():
		_pick = idx
		_choose()


## Đang ở câu cuối, chữ đã hiện hết, có lựa chọn
func _choosing() -> bool:
	return not _choices.is_empty() and _i == _lines.size() - 1 and _text.visible_ratio >= 1.0


func _choose() -> void:
	var idx := _pick
	_i = _lines.size()
	chosen.emit(idx)
	finished.emit()
	queue_free()


## Bấm lần đầu: hiện hết chữ. Lần sau: câu tiếp theo.
func _next() -> void:
	if _choosing():
		_choose()
		return
	if _i >= _lines.size():
		return   # đã xong, đang chờ xoá: không phát finished lần nữa
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
		return
	_i += 1
	if _i >= _lines.size():
		finished.emit()
		queue_free()
		return
	_show()


func _input(e: InputEvent) -> void:
	if _choosing() and (e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_right") \
			or e.is_action_pressed(&"ui_up") or e.is_action_pressed(&"ui_down")):
		var dir := -1 if (e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_up")) else 1
		_pick = posmod(_pick + dir, _choices.size())
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed(&"interact") or e.is_action_pressed(&"ui_accept"):
		_next()
		get_viewport().set_input_as_handled()


func _draw_box() -> void:
	if _i < 0 or _i >= _lines.size():
		return   # câu cuối đã qua, hộp đang chờ queue_free: không vẽ nữa
	var sp: Dictionary = StoryData.SPEAKERS.get(String(_lines[_i][0]), StoryData.SPEAKERS.memory)
	var r := Rect2(Vector2.ZERO, Vector2(W, H))
	_box.draw_rect(r.grow(4.0), UISkin.INK)
	_box.draw_rect(r, UISkin.CREAM)
	UISkin.draw_rule(_box, Vector2(18, 10), W - 36.0)
	# chân dung tạm: đĩa sứ màu theo người nói + chữ cái đầu
	var c := Vector2(22.0 + PORT * 0.5, H * 0.5 + 6.0)
	_box.draw_circle(c, PORT * 0.5 + 4.0, UISkin.INK)
	_box.draw_circle(c, PORT * 0.5, sp.color)
	_box.draw_circle(c, PORT * 0.5 - 8.0, Color(sp.color.lightened(0.25)))
	var f := UISkin.serif()
	var fsz := UISkin.fs(40)
	var ini := String(sp.name).substr(0, 1)
	var iw := f.get_string_size(ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	_box.draw_string(f, c + Vector2(-iw * 0.5, fsz * 0.35), ini, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UISkin.INK)
	# tên người nói trên nhãn mực
	var nsz := UISkin.fs(18)
	var nw := f.get_string_size(sp.name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz).x
	var nr := Rect2(PORT + 40.0, -16.0, nw + 28.0, 30.0)
	_box.draw_rect(nr, UISkin.INK)
	_box.draw_string(f, nr.position + Vector2(14, 22), sp.name, HORIZONTAL_ALIGNMENT_LEFT, -1, nsz, UISkin.GOLD)
	# lựa chọn: chữ mực, cái đang chọn đậm + gạch chân vàng, xếp phải dưới hộp
	_choice_rects.clear()
	if _choosing():
		var csz := UISkin.fs(20)
		var x := W - 28.0
		for i in range(_choices.size() - 1, -1, -1):
			var t := String(_choices[i])
			var cw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, csz).x
			x -= cw
			var on := i == _pick
			_box.draw_string(f, Vector2(x, H - 16.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, csz, Color(UISkin.INK, 1.0 if on else 0.45))
			if on:
				_box.draw_rect(Rect2(x, H - 10.0, cw, 2.0), UISkin.GOLD)
			_choice_rects.push_front(Rect2(x - 8.0, H - 16.0 - csz, cw + 16.0, csz + 14.0))
			x -= 44.0
		return
	# hạt nhấp nháy: bấm để qua
	if _text.visible_ratio >= 1.0:
		var a := 0.5 + 0.5 * sin(_t * 6.0)
		var p := Vector2(W - 30.0, H - 22.0)
		_box.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -5), p + Vector2(8, -5), p + Vector2(0, 5)]), Color(UISkin.INK, a))
