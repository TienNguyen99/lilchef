extends Control
## Màn hình bắt đầu. Toàn bộ chuyển động nằm trong scenes/title.tscn:
## AnimationPlayer "Intro" (tối dần -> tia sáng -> nồi trồi lên -> chữ LILCHEF rơi đập -> nút hiện)
## và "Loop" (tia sáng xoay, chữ nhấp nhô, nguyên liệu bay ra từ nồi theo Path2D).
## Ảnh pixel cùng tỉ lệ x4, không phóng to riêng cái nào. Bấm phím bất kỳ để bỏ qua intro.

@export_file("*.tscn") var start_scene := "res://scenes/village.tscn"

@onready var _intro: AnimationPlayer = $Intro
@onready var _loop: AnimationPlayer = $Loop
@onready var _play: Button = %Play


func _ready() -> void:
	get_tree().paused = false
	%Play.pressed.connect(_on_play)
	%Options.pressed.connect(func(): Settings.open())
	%Quit.pressed.connect(func(): get_tree().quit())
	for b in [%Play, %Options, %Quit]:
		_skin(b, Color(1.0, 0.82, 0.4) if b == %Play else Color(0.55, 0.75, 1.0))
	_intro.play(&"intro")
	_intro.animation_finished.connect(func(_n): _play.grab_focus())


func _unhandled_input(event: InputEvent) -> void:
	# bỏ qua intro
	if _intro.is_playing() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_intro.seek(_intro.current_animation_length, true)
		start_loop()
		get_viewport().set_input_as_handled()


## Gọi từ track method của Intro khi chữ đập xuống
func slam() -> void:
	Sfx.play(&"boom", -4.0)


func start_loop() -> void:
	if not _loop.is_playing():
		_loop.play(&"loop")


func _on_play() -> void:
	Sfx.play(&"reward", -4.0)
	var tw := create_tween()
	tw.tween_property($Fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func(): get_tree().change_scene_to_file(start_scene))


func _skin(b: Button, col: Color) -> void:
	b.focus_mode = Control.FOCUS_ALL
	for st in [&"normal", &"hover", &"pressed", &"focus"]:
		var c := col
		match st:
			&"hover", &"focus": c = col.lerp(Color.WHITE, 0.35)
			&"pressed": c = col.lerp(Color.WHITE, 0.6)
		b.add_theme_stylebox_override(st, UISkin.slot(c, 6))
	b.add_theme_color_override(&"font_color", col.lerp(Color.WHITE, 0.5))
	b.add_theme_color_override(&"font_outline_color", Color(0.03, 0.04, 0.08))
	b.add_theme_constant_override(&"outline_size", 8)
