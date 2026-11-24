extends CanvasLayer
## "Cloche Reveal": 3 đĩa úp nắp chuông bạc. Nắp nhấc lên lần lượt, đĩa càng quý càng loé sáng.
## Không dừng game (chơi coop): người chọn được khiên bảo vệ, hết 8 giây tự ăn đĩa bên trái.

signal picked(dish: Dictionary, plate: int)

const AUTO_PICK_TIME := 8.0

var build: RunBuild
var _offer: Array = []
var _cards: Array[Control] = []
var _root: Control
var _row: HBoxContainer
var _timer_bar: ProgressBar
var _reroll_btn: Button
var _title: Label
var _time_left := 0.0
var _open := false
## Bỏ qua cú bấm chuột trong khoảnh khắc đầu (người chơi đang bấm chuột để chém)
var _click_guard := 0.0


func _ready() -> void:
	layer = 15
	_build()
	visible = false


func is_open() -> bool:
	return _open


func open(b: RunBuild) -> void:
	build = b
	_offer = build.roll_offer()
	if _offer.is_empty():
		return
	_open = true
	visible = true
	_time_left = AUTO_PICK_TIME
	_click_guard = 0.7
	_show_offer()


func _process(delta: float) -> void:
	if not _open:
		return
	_time_left -= delta
	_click_guard -= delta
	_timer_bar.value = _time_left / AUTO_PICK_TIME * 100.0
	if _time_left <= 0.0:
		_choose(0)
		return
	for i in 3:
		if Input.is_key_pressed((KEY_1 + i) as Key) and i < _offer.size():
			_choose(i)
			return
	if Input.is_action_just_pressed(&"recipe_book") or Input.is_key_pressed(KEY_R):
		_reroll()


func _choose(i: int) -> void:
	if not _open:
		return
	_open = false
	var o: Dictionary = _offer[i]
	var card := _cards[i]
	var tw := create_tween()
	tw.tween_property(card, "scale", Vector2.ONE * 1.12, 0.12)
	tw.tween_interval(0.15)
	tw.tween_callback(func():
		visible = false
		picked.emit(o.dish, o.plate))


func _reroll() -> void:
	if build.rerolls <= 0 or not _open:
		return
	build.rerolls -= 1
	_offer = build.roll_offer()
	_time_left = AUTO_PICK_TIME
	_show_offer()


# ------------------------------------------------------------------ dựng giao diện
func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(820, 0)
	v.add_theme_constant_override(&"separation", 14)
	center.add_child(v)
	_title = _label("✨ INSPIRATION! Choose a dish ✨", 30, Color(1, 0.88, 0.55))
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(_title)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 22)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_row)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 8)
	v.add_child(_timer_bar)
	var hint := HBoxContainer.new()
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	hint.add_theme_constant_override(&"separation", 18)
	v.add_child(hint)
	var hl := _label("[1] [2] [3] or click to eat · shielded while choosing", 15, Color(0.8, 0.8, 0.8))
	hl.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.add_child(hl)
	_reroll_btn = Button.new()
	_reroll_btn.pressed.connect(_reroll)
	hint.add_child(_reroll_btn)


func _show_offer() -> void:
	for c in _row.get_children():
		_row.remove_child(c)  # gỡ ngay để thẻ cũ không chồng lên thẻ mới
		c.queue_free()
	_cards.clear()
	_reroll_btn.text = "🔄 Order again [R] (%d)" % build.rerolls
	_reroll_btn.disabled = build.rerolls <= 0
	for i in _offer.size():
		var card := _make_card(i, _offer[i])
		_row.add_child(card)
		_cards.append(card)


func _make_card(i: int, o: Dictionary) -> Control:
	var dish: Dictionary = o.dish
	var plate: Dictionary = DishDB.PLATES[o.plate]
	var lv := build.level_of(dish.id) + 1
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(250, 330)
	card.pivot_offset = Vector2(125, 165)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.08, 0.96)
	sb.border_color = plate.color
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(plate.color, 0.0)
	sb.shadow_size = 18
	card.add_theme_stylebox_override(&"panel", sb)
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if _click_guard <= 0.0:
				_choose(i))

	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	v.add_child(_label("[%d]  %s" % [i + 1, plate.name], 14, plate.color))
	# đĩa + món (ẩn dưới nắp chuông lúc đầu)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 120)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(stage)
	var plate_lbl := _label("◯", 96, plate.color)
	plate_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_child(plate_lbl)
	var food := _label(dish.icon, 58)
	food.set_anchors_preset(Control.PRESET_FULL_RECT)
	food.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_child(food)
	var cloche := _label("🛎", 92, Color(0.85, 0.88, 0.95))
	cloche.set_anchors_preset(Control.PRESET_FULL_RECT)
	cloche.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_child(cloche)

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.modulate.a = 0.0
	v.add_child(info)
	info.add_child(_label(dish.name, 20, Color(1, 0.96, 0.88)))
	var tag: String = str(dish.course).capitalize()
	if dish.flavor != "":
		var f: Dictionary = DishDB.FLAVORS[dish.flavor]
		tag += "  ·  %s %s" % [f.icon, f.name]
	info.add_child(_label(tag, 14, DishDB.FLAVORS[dish.flavor].color if dish.flavor != "" else Color(0.75, 0.75, 0.8)))
	var lv_text: String = ("NEW · " if lv == 0 else "UPGRADE → ") + DishDB.LEVEL_NAMES[lv]
	info.add_child(_label(lv_text, 14, Color(0.6, 1, 0.6) if lv == 0 else Color(1, 0.85, 0.4)))
	info.add_child(_label(RunBuild.preview_text(dish, lv, o.plate), 16, Color(0.88, 0.85, 0.8)))

	# nhấc nắp lần lượt từng đĩa; đĩa quý loé sáng và nảy lên
	var tw := card.create_tween()
	tw.tween_interval(0.25 + i * 0.22)
	tw.tween_property(cloche, "position:y", -70.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(cloche, "modulate:a", 0.0, 0.28)
	tw.parallel().tween_property(info, "modulate:a", 1.0, 0.3)
	if o.plate >= 2:
		tw.parallel().tween_method(func(a: float): sb.shadow_color = Color(plate.color, a), 0.0, 0.8, 0.3)
		tw.tween_property(card, "scale", Vector2.ONE * 1.08, 0.1)
		tw.tween_property(card, "scale", Vector2.ONE, 0.15)
		tw.tween_callback(func(): GameState.shake(0.25 if o.plate == 2 else 0.5))
	return card
