extends Control
## Màn hình bắt đầu Style 1A (Sứ Khắc Nét · Đêm) theo docs/title_screen_1a_spec.md.
## Chuyển động chính nằm trong AnimationPlayer của scenes/title.tscn:
## Intro (hiện dần đĩa -> chữ -> menu), Loop (3 sợi khói lệch pha), Exit (mờ chữ, đĩa phóng nhẹ, tối dần).
## Đĩa sứ xoay siêu chậm; con trỏ nĩa / muỗng lướt theo mục đang chọn. Bấm phím bất kỳ để bỏ qua intro.
## plate_crest.svg được import ở svg/scale 1.14 để lúc Exit phóng đĩa lên 1.14 vẫn đúng 1:1, không phóng to ảnh.

@export_file("*.tscn") var start_scene := "res://scenes/village.tscn"

const PLATE_ROT_SPEED := 0.014   # rad / giây: 1 vòng ~7.5 phút
const CURSOR_GAP := 42.0

@onready var _intro: AnimationPlayer = $Intro
@onready var _loop: AnimationPlayer = $Loop
@onready var _exit: AnimationPlayer = $Exit
@onready var _center: Control = $Center
@onready var _plate: TextureRect = $Center/Emblem/PlateCrest
@onready var _fork: TextureRect = $Center/CursorFork
@onready var _spoon: TextureRect = $Center/CursorSpoon
@onready var _buttons: Array[Button] = [%Play, %Options, %Quit]

const INK := Color("eae4d7")

var _active: Button
var _exiting := false
var _cursor_y := 0.0
var _cursor_spread := 120.0


func _ready() -> void:
	get_tree().paused = false
	%Play.pressed.connect(_on_play)
	%Options.pressed.connect(func(): Settings.open())
	%Quit.pressed.connect(func(): get_tree().quit())
	for b in _buttons:
		b.add_theme_color_override(&"font_color", Color(INK, 0.52))
		b.add_theme_color_override(&"font_hover_color", INK)
		b.add_theme_color_override(&"font_focus_color", INK)
		b.add_theme_color_override(&"font_hover_pressed_color", INK)
		b.add_theme_color_override(&"font_pressed_color", Color(INK, 0.85))
		b.mouse_entered.connect(_select.bind(b, true))
		b.focus_entered.connect(_select.bind(b, false))
	_active = %Play
	get_viewport().size_changed.connect(_fit)
	_fit()
	_snap_cursors.call_deferred()
	_intro.play(&"intro")
	_intro.animation_finished.connect(func(_n):
		if not _exiting:
			%Play.grab_focus())


func _process(dt: float) -> void:
	_plate.rotation += dt * PLATE_ROT_SPEED
	if _active == null or _exiting:
		return
	var k := minf(1.0, dt * 14.0)
	_cursor_y = lerpf(_cursor_y, _target_y(_active), k)
	_cursor_spread = lerpf(_cursor_spread, _text_half_width(_active) + CURSOR_GAP, k)
	_place_cursors()


func _unhandled_input(event: InputEvent) -> void:
	# bỏ qua intro
	if _intro.is_playing() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_intro.seek(_intro.current_animation_length, true)
		start_loop()
		%Play.grab_focus()
		get_viewport().set_input_as_handled()


## Gọi từ track method của Intro (0.0s): khói chuyển động ngay từ lúc hiện lên.
func start_loop() -> void:
	if not _loop.is_playing():
		_loop.play(&"loop")


func _select(b: Button, from_mouse: bool) -> void:
	if _exiting:
		return
	var changed := _active != b
	_active = b
	if from_mouse and not b.has_focus():
		b.grab_focus()
	if changed:
		Sfx.play(&"impact_ting", -16.0, 1.35, 0.04, 0.25)


func _target_y(b: Button) -> float:
	return (b.global_position.y + b.size.y * 0.5 * _center.scale.y - _center.global_position.y) / _center.scale.y


## Cả cụm (đĩa cao 436 px trên tâm, menu xuống tới ~362 px dưới tâm) luôn lọt màn hình,
## kể cả khi tăng UI scale hoặc màn thấp: thu cả cụm lại, không bao giờ phóng to.
func _fit() -> void:
	var h := get_viewport_rect().size.y
	var k := minf(1.0, (h * 0.5 - 16.0) / 436.0)
	_center.scale = Vector2(k, k)


func _snap_cursors() -> void:
	if _active == null:
		return
	_cursor_y = _target_y(_active)
	_cursor_spread = _text_half_width(_active) + CURSOR_GAP
	_place_cursors()


func _place_cursors() -> void:
	_fork.position = Vector2(-_cursor_spread - _fork.size.x * 0.5, _cursor_y - _fork.size.y * 0.5)
	_spoon.position = Vector2(_cursor_spread - _spoon.size.x * 0.5, _cursor_y - _spoon.size.y * 0.5)


func _text_half_width(b: Button) -> float:
	var f: Font = b.get_theme_font(&"font")
	var sz: int = b.get_theme_font_size(&"font_size")
	return f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, -1, sz).x * 0.5


func _on_play() -> void:
	if _exiting:
		return
	_exiting = true
	Sfx.play(&"reward", -6.0)
	_exit.play(&"exit")
	_exit.animation_finished.connect(func(_n): get_tree().change_scene_to_file(start_scene), CONNECT_ONE_SHOT)
