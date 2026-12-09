extends CanvasLayer
## Cài đặt: độ phân giải, toàn màn hình, cỡ UI, đổi phím. Lưu ở user://settings.cfg.
## Esc mở/đóng ở mọi nơi; ở làng có thêm nút "Settings" góc phải trên.

const PATH := "user://settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"attack", &"dodge",
		&"guard", &"interact", &"recipe_book", &"prep_strike"]

var resolution := Vector2i(1600, 900)
var fullscreen := false
var ui_scale := 1.0

var _cfg := ConfigFile.new()
var _defaults: Dictionary = {}  # action -> Array[int] mã phím vật lý mặc định
var _root: Control
var _res_step: PxUI.Stepper
var _fs_toggle: PxUI.Toggle
var _scale_beads: PxUI.Beads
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
	_res_step.idx = maxi(RESOLUTIONS.find(resolution), 0)
	_fs_toggle.set_on(fullscreen)
	_scale_beads.value = roundi((ui_scale - 0.6) / 0.1)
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
	_menu_btn.visible = not is_open() and sc != null and sc.scene_file_path.ends_with("village.tscn")


func _small(text: String, size := 14, color := Color(0.85, 0.82, 0.78)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", color)
	return l


func _build_ui() -> void:
	_menu_btn = Button.new()
	_menu_btn.text = "Settings [Esc]"
	_menu_btn.add_theme_font_size_override(&"font_size", UISkin.fs(13))
	_menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_menu_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu_btn.offset_right = -12
	_menu_btn.offset_top = 12
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.pressed.connect(open)
	add_child(_menu_btn)

	_root = ColorRect.new()
	_root.color = Color(0, 0, 0, 0.55)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UISkin.ornate())
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(460, 0)
	v.add_theme_constant_override(&"separation", 8)
	panel.add_child(v)
	v.add_child(UISkin.title("SETTINGS"))

	# màn hình: ◀ độ phân giải ▶ · công tắc toàn màn hình · dãy hạt cỡ giao diện
	v.add_child(PxUI.Rule.new("Display"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 10)
	v.add_child(grid)
	var res_names: Array = []
	for r in RESOLUTIONS:
		res_names.append("%d x %d" % [r.x, r.y])
	grid.add_child(_small("Resolution", 16, UISkin.CREAM))
	_res_step = PxUI.Stepper.new(res_names, maxi(RESOLUTIONS.find(resolution), 0))
	_res_step.changed.connect(func(i: int):
		resolution = RESOLUTIONS[i]
		apply_display()
		save())
	grid.add_child(_res_step)
	grid.add_child(_small("Fullscreen", 16, UISkin.CREAM))
	_fs_toggle = PxUI.Toggle.new(fullscreen)
	_fs_toggle.toggled.connect(func(on: bool):
		fullscreen = on
		apply_display()
		save())
	grid.add_child(_fs_toggle)
	grid.add_child(_small("UI scale", 16, UISkin.CREAM))
	_scale_beads = PxUI.Beads.new(11, roundi((ui_scale - 0.6) / 0.1))
	_scale_beads.picked.connect(func(i: int):
		ui_scale = 0.6 + i * 0.1
		get_window().content_scale_factor = ui_scale
		save())
	grid.add_child(_scale_beads)

	# phím: tên hành động + phím nổi, bấm phím nổi rồi nhấn phím mới (Esc huỷ)
	v.add_child(PxUI.Rule.new("Controls"))
	_keys_box = GridContainer.new()
	_keys_box.columns = 2
	_keys_box.add_theme_constant_override(&"h_separation", 18)
	_keys_box.add_theme_constant_override(&"v_separation", 6)
	v.add_child(_keys_box)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override(&"separation", 28)
	v.add_child(brow)
	var reset := PxUI.Button2.new("Reset keys")
	reset.pressed.connect(func():
		for a in ACTIONS:
			_set_key_codes(a, _defaults[a])
		save()
		_fill_keys())
	brow.add_child(reset)
	var done := PxUI.Button2.new("Close")
	done.pressed.connect(close)
	brow.add_child(done)


func _fill_keys() -> void:
	for c in _keys_box.get_children():
		c.queue_free()
	for a in ACTIONS:
		if not InputMap.has_action(a):
			continue
		_keys_box.add_child(_small(String(a).capitalize(), 16, UISkin.CREAM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		var act := a
		var codes := _key_codes(a)
		if codes.is_empty():
			codes = [0]
		for c in codes:
			var cap := PxUI.KeyCap.new(key_name(int(c)) if int(c) != 0 else "-")
			cap.waiting = _waiting == a
			cap.pressed.connect(func():
				_waiting = act
				_fill_keys())
			row.add_child(cap)
		_keys_box.add_child(row)
