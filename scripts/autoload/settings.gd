extends CanvasLayer
## Cài đặt: độ phân giải, toàn màn hình, cỡ UI, đổi phím. Lưu ở user://settings.cfg.
## Esc mở/đóng ở mọi nơi; ở làng có thêm nút "Settings" góc phải trên.

const PATH := "user://settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"attack", &"dodge",
		&"guard", &"interact", &"recipe_book", &"prep_strike", &"lift"]

var resolution := Vector2i(1600, 900)
var fullscreen := false
var ui_scale := 1.0

var _cfg := ConfigFile.new()
var _defaults: Dictionary = {}  # action -> Array[int] mã phím vật lý mặc định
var _root: Control
var _keys_box: GridContainer
var _menu_btn: Button
var _waiting: StringName = &""
var _paused_before := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in ACTIONS:
		_defaults[a] = _key_codes(a)
	_cfg.load(PATH)
	resolution = _cfg.get_value("display", "resolution", resolution)
	fullscreen = _cfg.get_value("display", "fullscreen", fullscreen)
	ui_scale = _cfg.get_value("display", "ui_scale", ui_scale)
	for a in ACTIONS:
		var codes: Array = _cfg.get_value("keys", String(a), [])
		if not codes.is_empty():
			_set_key_codes(a, codes)
	_build_ui()
	if DisplayServer.get_name() != "headless" and not _has_arg("--capture"):
		apply_display()
	get_tree().scene_changed.connect(_update_menu_btn)
	_update_menu_btn.call_deferred()
	if "--open-settings" in OS.get_cmdline_user_args():  # kiểm thử
		open.call_deferred()
	if "--settings" in OS.get_cmdline_user_args():   # thử: mở sẵn bảng Settings
		open.call_deferred()


func _has_arg(prefix: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return true
	return false


func apply_display() -> void:
	var win := get_window()
	win.content_scale_factor = ui_scale
	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		win.size = resolution
		var scr := DisplayServer.window_get_current_screen()
		var area := DisplayServer.screen_get_usable_rect(scr)
		win.position = area.position + (area.size - resolution) / 2


func save() -> void:
	_cfg.set_value("display", "resolution", resolution)
	_cfg.set_value("display", "fullscreen", fullscreen)
	_cfg.set_value("display", "ui_scale", ui_scale)
	for a in ACTIONS:
		_cfg.set_value("keys", String(a), _key_codes(a))
	_cfg.save(PATH)


# ------------------------------------------------------------------ phím
func _key_codes(a: StringName) -> Array:
	var out: Array = []
	if not InputMap.has_action(a):
		return out
	for e in InputMap.action_get_events(a):
		if e is InputEventKey:
			out.append(int((e as InputEventKey).physical_keycode))
	return out


func _set_key_codes(a: StringName, codes: Array) -> void:
	if not InputMap.has_action(a):
		return
	for e in InputMap.action_get_events(a):
		if e is InputEventKey:
			InputMap.action_erase_event(a, e)
	for c in codes:
		var k := InputEventKey.new()
		k.physical_keycode = int(c) as Key
		InputMap.action_add_event(a, k)


## Phím chính (đầu tiên) của action được thay; các phím phụ giữ nguyên.
func _rebind(a: StringName, code: int) -> void:
	var codes := _key_codes(a)
	codes.erase(code)
	if codes.is_empty():
		codes.append(code)
	else:
		codes[0] = code
	_set_key_codes(a, codes)
	save()
	_fill_keys()


static func key_name(code: int) -> String:
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code as Key))


# ------------------------------------------------------------------ giao diện
func is_open() -> bool:
	return _root != null and _root.visible


func toggle() -> void:
	if is_open():
		close()
	else:
		open()


func open() -> void:
	_res_idx = maxi(RESOLUTIONS.find(resolution), 0)
	_refresh_values()
	_fill_keys()
	_root.visible = true
	_paused_before = get_tree().paused
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp is OfflineMultiplayerPeer:
		get_tree().paused = true
	_update_menu_btn()


func close() -> void:
	_waiting = &""
	_root.visible = false
	get_tree().paused = _paused_before
	_update_menu_btn()


func _input(event: InputEvent) -> void:
	if _waiting == &"" or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var pk := int((event as InputEventKey).physical_keycode)
	var a := _waiting
	_waiting = &""
	if pk == KEY_ESCAPE:
		_fill_keys()
	else:
		_rebind(a, pk)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		if not is_open() and get_tree().paused:
			return  # bảng khác (nấu ăn, lò rèn) đang mở và tự xử lý Esc
		toggle()
		get_viewport().set_input_as_handled()


func _update_menu_btn() -> void:
	var sc := get_tree().current_scene
	_menu_btn.visible = false   # HUD gọn: đã có gợi ý [Esc] + bánh răng ở góc dưới trái


# Giao diện cùng phong cách màn hình bắt đầu (Style 1A · Sứ Khắc Nét): nền đêm, chữ sứ LilchefSerif,
# không khung hộp; mục chưa chọn mờ 52%, rê chuột / focus sáng 100%.
const INK := Color("eae4d7")
const NIGHT := Color(0.082, 0.094, 0.149)
const SERIF := preload("res://assets/fonts/LilchefSerif.ttf")
const DIVIDER := preload("res://assets/ui/title/divider_saucer.svg")
var _res_val: Button
var _fs_val: Button
var _scale_val: Button
var _res_idx := 0


func _font(spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = SERIF
	f.spacing_glyph = spacing
	return f


func _small(text: String, size := 24, alpha := 0.72) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", _font(2))
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", Color(INK, alpha))
	return l


## Nút chữ không khung: mờ khi thường, sáng khi rê / focus (như menu màn hình bắt đầu).
func _ink_button(text: String, size := 24, spacing := 3) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	var empty := StyleBoxEmpty.new()
	for st in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed", &"disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_font_override(&"font", _font(spacing))
	b.add_theme_font_size_override(&"font_size", size)
	b.add_theme_color_override(&"font_color", Color(INK, 0.52))
	b.add_theme_color_override(&"font_hover_color", INK)
	b.add_theme_color_override(&"font_focus_color", INK)
	b.add_theme_color_override(&"font_hover_pressed_color", INK)
	b.add_theme_color_override(&"font_pressed_color", Color(INK, 0.85))
	return b


## Tiêu đề mục: chữ in hoa giãn cách, mờ, hai vạch mảnh hai bên.
func _section(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 16)
	for k in 3:
		if k == 1:
			var l := _small(text.to_upper(), 18, 0.52)
			l.add_theme_font_override(&"font", _font(6))
			h.add_child(l)
		else:
			var line := ColorRect.new()
			line.color = Color(INK, 0.22)
			line.custom_minimum_size = Vector2(0, 1)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(line)
	return h


## Hàng giá trị: "<  giá trị  >", bấm hai đầu để đổi; bấm giữa = bước tới.
func _stepper(on_step: Callable) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var l := _ink_button("<", 24, 0)
	var val := _ink_button("", 24, 2)
	val.custom_minimum_size = Vector2(190, 0)
	var r := _ink_button(">", 24, 0)
	l.pressed.connect(on_step.bind(-1))
	r.pressed.connect(on_step.bind(1))
	val.pressed.connect(on_step.bind(1))
	for c in [l, val, r]:
		row.add_child(c)
	return [row, val]


func _refresh_values() -> void:
	_res_val.text = "%d x %d" % [RESOLUTIONS[_res_idx].x, RESOLUTIONS[_res_idx].y]
	_fs_val.text = "ON" if fullscreen else "OFF"
	_scale_val.text = "%d%%" % roundi(ui_scale * 100.0)


func _build_ui() -> void:
	_menu_btn = Button.new()
	_menu_btn.visible = false
	_menu_btn.pressed.connect(open)
	add_child(_menu_btn)

	_root = ColorRect.new()
	_root.color = Color(NIGHT, 0.96)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(620, 0)
	v.add_theme_constant_override(&"separation", 14)
	center.add_child(v)
	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", _font(14))
	title.add_theme_font_size_override(&"font_size", 56)
	title.add_theme_color_override(&"font_color", INK)
	v.add_child(title)
	var div := TextureRect.new()
	div.texture = DIVIDER
	div.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	div.modulate = Color(1, 1, 1, 0.9)
	v.add_child(div)

	# màn hình
	v.add_child(_section("Display"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 40)
	grid.add_theme_constant_override(&"v_separation", 4)
	v.add_child(grid)
	grid.add_child(_small("Resolution"))
	var rs := _stepper(func(d: int):
		_res_idx = wrapi(_res_idx + d, 0, RESOLUTIONS.size())
		resolution = RESOLUTIONS[_res_idx]
		apply_display()
		save()
		_refresh_values())
	_res_val = rs[1]
	grid.add_child(rs[0])
	grid.add_child(_small("Fullscreen"))
	var fs := _stepper(func(_d: int):
		fullscreen = not fullscreen
		apply_display()
		save()
		_refresh_values())
	_fs_val = fs[1]
	grid.add_child(fs[0])
	grid.add_child(_small("UI scale"))
	var sc := _stepper(func(d: int):
		ui_scale = clampf(snappedf(ui_scale + d * 0.1, 0.1), 0.6, 1.6)
		get_window().content_scale_factor = ui_scale
		save()
		_refresh_values())
	_scale_val = sc[1]
	grid.add_child(sc[0])

	# phím: bấm tên phím rồi nhấn phím mới (Esc huỷ)
	v.add_child(_section("Controls"))
	_keys_box = GridContainer.new()
	_keys_box.columns = 2
	_keys_box.add_theme_constant_override(&"h_separation", 40)
	_keys_box.add_theme_constant_override(&"v_separation", 0)
	v.add_child(_keys_box)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	v.add_child(gap)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override(&"separation", 60)
	v.add_child(brow)
	var reset := _ink_button("RESET KEYS", 28, 5)
	reset.pressed.connect(func():
		for a in ACTIONS:
			_set_key_codes(a, _defaults[a])
		save()
		_fill_keys())
	brow.add_child(reset)
	var done := _ink_button("CLOSE", 28, 5)
	done.pressed.connect(close)
	brow.add_child(done)


func _fill_keys() -> void:
	for c in _keys_box.get_children():
		c.queue_free()
	for a in ACTIONS:
		if not InputMap.has_action(a):
			continue
		_keys_box.add_child(_small(String(a).capitalize(), 22))
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 22)
		var act := a
		var codes := _key_codes(a)
		if codes.is_empty():
			codes = [0]
		for c in codes:
			var cap := _ink_button("..." if _waiting == a else (key_name(int(c)) if int(c) != 0 else "-"), 22, 2)
			if _waiting == a:
				cap.add_theme_color_override(&"font_color", INK)
			cap.pressed.connect(func():
				_waiting = act
				_fill_keys())
			row.add_child(cap)
		_keys_box.add_child(row)
