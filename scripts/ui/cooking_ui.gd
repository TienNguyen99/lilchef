extends CanvasLayer
## Bếp nấu + Sổ Thực Đơn Thất Lạc.
## Nấu = sơ chế từng nguyên liệu nguy hiểm bằng mini-game canh thời điểm,
## sai một nhịp là nguyên liệu nổ tung / giật điện.

const PREP_SHADER := preload("res://shaders/prep_bar.gdshader")

enum Mode { BROWSE, PREP, RESULT }

var mode := Mode.BROWSE
var at_pot := false
var selected: RecipeData

var _panel: PanelContainer
var _list: VBoxContainer
var _icon: TextureRect
var _name: Label
var _region: Label
var _desc: Label
var _ing_box: VBoxContainer
var _effect: Label
var _cook_btn: Button
var _detail: VBoxContainer
var _prep_box: VBoxContainer
var _prep_title: Label
var _prep_hint: Label
var _prep_status: Label
var _bar: ColorRect
var _bar_mat: ShaderMaterial
var _flash: ColorRect

# trạng thái sơ chế
var _queue: Array[IngredientData] = []
var _cur: IngredientData
var _hits_left := 0
var _needle_t := 0.0
var _zone := Vector2(0.4, 0.6)
var _grace := 0.0
var _consumed: Array[StringName] = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"cooking_ui")
	_build()
	visible = false


func open(from_pot: bool) -> void:
	at_pot = from_pot
	visible = true
	get_tree().paused = true
	mode = Mode.BROWSE
	_prep_box.visible = false
	_detail.visible = true
	_rebuild_list()
	if selected == null:
		selected = GameState.recipes[0]
	_show_recipe(selected)


func close() -> void:
	visible = false
	get_tree().paused = false


func _process(delta: float) -> void:
	if not visible:
		if Input.is_action_just_pressed(&"recipe_book"):
			open(false)
		return
	match mode:
		Mode.BROWSE:
			if Input.is_action_just_pressed(&"recipe_book") or Input.is_action_just_pressed(&"ui_cancel"):
				close()
		Mode.PREP:
			_grace -= delta
			_needle_t += delta * _cur.prep_speed
			var needle := pingpong(_needle_t, 1.0)
			_bar_mat.set_shader_parameter("needle", needle)
			_bar_mat.set_shader_parameter("danger", float(_cur.danger_level) / 5.0 * (0.5 + 0.5 * needle))
			if _grace <= 0.0 and Input.is_action_just_pressed(&"prep_strike"):
				_strike(needle)
		Mode.RESULT:
			if Input.is_action_just_pressed(&"ui_accept") or Input.is_action_just_pressed(&"ui_cancel") \
					or Input.is_action_just_pressed(&"interact"):
				open(at_pot)


# ------------------------------------------------------------------ UI dựng bằng code
func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(980, 560)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.08, 0.96)
	sb.border_color = Color(0.75, 0.6, 0.35)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(22)
	_panel.add_theme_stylebox_override(&"panel", sb)
	center.add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 12)
	_panel.add_child(outer)
	var title := _label("📖  THE LOST COOKBOOK", 28, Color(1, 0.85, 0.5))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(title)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 22)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(hb)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(right)

	# --- chi tiết công thức
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override(&"separation", 8)
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_detail)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 16)
	_detail.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(96, 96)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(_icon)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	_name = _label("", 26, Color(1, 0.95, 0.85))
	hv.add_child(_name)
	_region = _label("", 16, Color(0.7, 0.8, 1.0))
	hv.add_child(_region)
	_desc = _label("", 17, Color(0.85, 0.82, 0.78))
	_detail.add_child(_desc)
	_detail.add_child(_label("Ingredients:", 18, Color(1, 0.8, 0.5)))
	_ing_box = VBoxContainer.new()
	_detail.add_child(_ing_box)
	_effect = _label("", 17, Color(0.6, 1, 0.7))
	_detail.add_child(_effect)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(spacer)
	_cook_btn = Button.new()
	_cook_btn.text = "🔥  COOK"
	_cook_btn.custom_minimum_size = Vector2(0, 52)
	_cook_btn.add_theme_font_size_override(&"font_size", 22)
	_cook_btn.pressed.connect(_start_cooking)
	_detail.add_child(_cook_btn)

	# --- mini-game sơ chế
	_prep_box = VBoxContainer.new()
	_prep_box.add_theme_constant_override(&"separation", 14)
	_prep_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_prep_box.visible = false
	right.add_child(_prep_box)
	_prep_title = _label("", 26, Color(1, 0.7, 0.4))
	_prep_box.add_child(_prep_title)
	_prep_hint = _label("", 17, Color(0.85, 0.82, 0.78))
	_prep_box.add_child(_prep_hint)
	_bar = ColorRect.new()
	_bar.custom_minimum_size = Vector2(560, 56)
	_bar_mat = ShaderMaterial.new()
	_bar_mat.shader = PREP_SHADER
	_bar.material = _bar_mat
	_prep_box.add_child(_bar)
	_prep_status = _label("", 22, Color(1, 1, 1))
	_prep_box.add_child(_prep_status)
	_prep_box.add_child(_label("Press Space / J / Left Click when the needle is in the green zone", 15, Color(0.6, 0.6, 0.6)))

	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 0.3, 0.1, 0.0)
	add_child(_flash)


func _rebuild_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	for r in GameState.recipes:
		var b := Button.new()
		var known := GameState.discovered.has(r.id)
		b.text = ("✔ " + r.display_name) if known else ("??? — " + r.region)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override(&"font_size", 17)
		if GameState.can_cook(r):
			b.add_theme_color_override(&"font_color", Color(0.6, 1, 0.6))
		b.pressed.connect(_show_recipe.bind(r))
		_list.add_child(b)
	_list.add_child(_label("— Uncharted lands —", 14, Color(0.55, 0.5, 0.5)))
	for m in GameState.LOCKED_MENUS:
		var b := Button.new()
		b.text = "🔒 ??? — " + m[1]
		b.disabled = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 40)
		_list.add_child(b)


func _show_recipe(r: RecipeData) -> void:
	selected = r
	var known := GameState.discovered.has(r.id)
	_icon.texture = r.icon
	_icon.modulate = Color.WHITE if known else Color(0.05, 0.05, 0.05)
	_name.text = r.display_name if known else "??? (lost recipe)"
	_region.text = "Region: " + r.region
	_desc.text = r.description if known else "A legendary dish lost to time. Gather every ingredient and cook it yourself to restore the recipe."
	for c in _ing_box.get_children():
		c.queue_free()
	for id in r.ingredients:
		var data: IngredientData = GameState.ingredients[id]
		var need := int(r.ingredients[id])
		var have := GameState.count(id)
		var h := HBoxContainer.new()
		var t := TextureRect.new()
		t.texture = data.icon
		t.custom_minimum_size = Vector2(36, 36)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(t)
		var danger := "☠".repeat(data.danger_level)
		var l := _label("%s  %d/%d   %s" % [data.display_name, have, need, danger], 18,
				Color(0.6, 1, 0.6) if have >= need else Color(1, 0.5, 0.5))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		_ing_box.add_child(h)
	_effect.text = ("Restores %d hearts. " % r.heal if r.heal < 99 else "Fully restores hearts. ") + (r.buff_text if known else "Effect: ???")
	if not at_pot:
		_cook_btn.disabled = true
		_cook_btn.text = "Stand next to a cooking pot to cook"
	else:
		_cook_btn.disabled = not GameState.can_cook(r)
		_cook_btn.text = "🔥  COOK" if not _cook_btn.disabled else "Not enough ingredients"


# ------------------------------------------------------------------ nấu & sơ chế
func _start_cooking() -> void:
	if not GameState.can_cook(selected):
		return
	_queue.clear()
	_consumed.clear()
	for id in selected.ingredients:
		for i in int(selected.ingredients[id]):
			_queue.append(GameState.ingredients[id])
	_detail.visible = false
	_prep_box.visible = true
	mode = Mode.PREP
	_next_ingredient()


func _next_ingredient() -> void:
	if _queue.is_empty():
		_finish()
		return
	_cur = _queue.pop_front()
	_hits_left = _cur.prep_hits
	_needle_t = 0.0
	_grace = 0.35
	_prep_title.text = "Prep: %s — %s" % [_cur.display_name, _cur.prep_name]
	_prep_hint.text = _cur.prep_hint
	_new_zone()
	_update_status()


func _new_zone() -> void:
	var s := randf_range(0.15, 0.85 - _cur.prep_zone_size)
	_zone = Vector2(s, s + _cur.prep_zone_size)
	_bar_mat.set_shader_parameter("zone_start", _zone.x)
	_bar_mat.set_shader_parameter("zone_end", _zone.y)


func _update_status() -> void:
	_prep_status.text = "%d strikes left  ·  %d ingredients waiting" % [_hits_left, _queue.size()]


func _strike(needle: float) -> void:
	if needle >= _zone.x and needle <= _zone.y:
		_hits_left -= 1
		_flash_color(Color(0.3, 1, 0.5, 0.25))
		if _hits_left <= 0:
			GameState.remove_item(_cur.id)
			_consumed.append(_cur.id)
			_next_ingredient()
		else:
			_needle_t = randf() # đổi nhịp cho khó đoán
			_new_zone()
			_update_status()
	else:
		_fail()


func _fail() -> void:
	GameState.remove_item(_cur.id)
	var msg := ""
	if _cur.fail_effect == &"explode":
		msg = "BOOM! The %s blew up in your hands!" % _cur.display_name
		_flash_color(Color(1, 0.45, 0.1, 0.8))
	else:
		msg = "ZAP! The %s discharged!" % _cur.display_name
		_flash_color(Color(0.4, 0.8, 1.0, 0.8))
	if GameState.hp > 1:
		GameState.damage_player(1)
	_shake_panel()
	mode = Mode.RESULT
	_prep_title.text = "Failed!"
	_prep_hint.text = msg + "\nThat ingredient is gone. Unprepped ingredients are still in your bag."
	_prep_status.text = "[E / Enter] back"
	GameState.say(msg, Color(1, 0.5, 0.3))


func _finish() -> void:
	var r := selected
	var first := not GameState.discovered.has(r.id)
	GameState.discover(r)
	GameState.heal(r.heal)
	GameState.add_buff(r.buff_id, r.buff_duration)
	mode = Mode.RESULT
	_flash_color(Color(1, 0.9, 0.5, 0.5))
	_prep_title.text = ("✨ LOST RECIPE RECOVERED! ✨\n" if first else "") + r.display_name
	_prep_hint.text = r.description + "\n\n" + r.buff_text
	_prep_status.text = "[E / Enter] continue"
	GameState.say("Cooked: %s" % r.display_name, Color(1, 0.9, 0.5))


func _flash_color(c: Color) -> void:
	_flash.color = c
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.4)


func _shake_panel() -> void:
	var tw := create_tween()
	for i in 6:
		tw.tween_property(_panel, "position:x", _panel.position.x + (12 if i % 2 == 0 else -12), 0.04)
	tw.tween_property(_panel, "position:x", _panel.position.x, 0.04)
