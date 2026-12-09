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
var _res_opt: OptionButton
var _fs_check: CheckBox
var _scale_slider: HSlider
var _time_slider: HSlider
var _time_label: Label
var _season_opt: OptionButton
var _climate_label: Label


func _refresh_world() -> void:
	if _time_label == null:
		return
	var h := GameState.hour()
	_time_label.text = "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]
	_season_opt.select(GameState.SEASONS.find(GameState.season()))
	_climate_label.text = "%d°C  ·  %s" % [roundi(GameState.temperature()), GameState.climate().capitalize()]
var _scale_label: Label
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
	_res_opt.select(maxi(RESOLUTIONS.find(resolution), 0))
	_fs_check.set_pressed_no_signal(fullscreen)
	_scale_slider.set_value_no_signal(ui_scale)
	_scale_label.text = "%d%%" % roundi(ui_scale * 100.0)
	_fill_keys()
	_time_slider.set_value_no_signal(GameState.hour())
	_refresh_world()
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
	v.add_child(_small("SETTINGS", 20, Color(1, 0.85, 0.5)))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	v.add_child(grid)
	grid.add_child(_small("Resolution"))
	_res_opt = OptionButton.new()
	for r in RESOLUTIONS:
		_res_opt.add_item("%d x %d" % [r.x, r.y])
	_res_opt.item_selected.connect(func(i: int):
		resolution = RESOLUTIONS[i]
		apply_display()
		save())
	grid.add_child(_res_opt)
	grid.add_child(_small("Fullscreen"))
	_fs_check = CheckBox.new()
	_fs_check.toggled.connect(func(on: bool):
		fullscreen = on
		apply_display()
		save())
	grid.add_child(_fs_check)
	grid.add_child(_small("UI scale"))
	var srow := HBoxContainer.new()
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.6
	_scale_slider.max_value = 1.6
	_scale_slider.step = 0.05
	_scale_slider.custom_minimum_size = Vector2(200, 0)
	_scale_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scale_label = _small("100%")
	_scale_slider.value_changed.connect(func(x: float):
		_scale_label.text = "%d%%" % roundi(x * 100.0))
	_scale_slider.drag_ended.connect(func(_changed: bool):
		ui_scale = _scale_slider.value
		get_window().content_scale_factor = ui_scale
		save())
	srow.add_child(_scale_slider)
	srow.add_child(_scale_label)
	grid.add_child(srow)

	# World: chỉnh giờ + mùa (cây cần đúng mùa/giờ/khí hậu mới lớn, thú ghét nóng/lạnh)
	v.add_child(HSeparator.new())
	v.add_child(_small("World", 13, Color(1, 0.8, 0.5)))
	var wg := GridContainer.new()
	wg.columns = 2
	wg.add_theme_constant_override(&"h_separation", 16)
	v.add_child(wg)
	wg.add_child(_small("Time"))
	var trow := HBoxContainer.new()
	_time_slider = HSlider.new()
	_time_slider.min_value = 0.0
	_time_slider.max_value = 24.0
	_time_slider.step = 0.25
	_time_slider.custom_minimum_size = Vector2(200, 0)
	_time_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time_label = _small("09:00")
	_time_slider.value_changed.connect(func(h: float):
		DayNight.set_time(h / 24.0)
		_refresh_world())
	trow.add_child(_time_slider)
	trow.add_child(_time_label)
	wg.add_child(trow)
	wg.add_child(_small("Season"))
	_season_opt = OptionButton.new()
	for se in GameState.SEASONS:
		_season_opt.add_item(str(se).capitalize())
	_season_opt.item_selected.connect(func(i: int):
		GameState.set_season(GameState.SEASONS[i])
		_refresh_world()
		# cây / nước / hiệu ứng mùa chọn lúc vào scene: nạp lại làng cho đổi ngay
		if not GameState.run_active:
			close()
			get_tree().reload_current_scene())
	wg.add_child(_season_opt)
	wg.add_child(_small("Weather"))
	_climate_label = _small("")
	wg.add_child(_climate_label)

	v.add_child(HSeparator.new())
	v.add_child(_small("Controls (click, then press a key · Esc cancels)", 13, Color(1, 0.8, 0.5)))
	_keys_box = GridContainer.new()
	_keys_box.columns = 2
	_keys_box.add_theme_constant_override(&"h_separation", 16)
	v.add_child(_keys_box)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override(&"separation", 12)
	v.add_child(brow)
	var reset := Button.new()
	reset.text = "Reset keys"
	reset.pressed.connect(func():
		for a in ACTIONS:
			_set_key_codes(a, _defaults[a])
		save()
		_fill_keys())
	brow.add_child(reset)
	var done := Button.new()
	done.text = "Close [Esc]"
	done.pressed.connect(close)
	brow.add_child(done)


func _fill_keys() -> void:
	for c in _keys_box.get_children():
		c.queue_free()
	for a in ACTIONS:
		if not InputMap.has_action(a):
			continue
		_keys_box.add_child(_small(String(a).capitalize()))
		var b := Button.new()
		b.custom_minimum_size = Vector2(180, 0)
		b.focus_mode = Control.FOCUS_NONE
		var names: Array[String] = []
		for c in _key_codes(a):
			names.append(key_name(int(c)))
		b.text = "..." if _waiting == a else " / ".join(names)
		var act := a
		b.pressed.connect(func():
			_waiting = act
			b.text = "press a key...")
		_keys_box.add_child(b)
