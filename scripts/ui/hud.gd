extends CanvasLayer
## HUD: tim máu, đợt quái, túi nguyên liệu, buff đang có, thông báo, viền tối + nháy đỏ.

const HEART := preload("res://assets/ui/hud/heart.png")
const HEART_EMPTY := preload("res://assets/ui/hud/heart_empty.png")
const VIGNETTE := preload("res://shaders/vignette.gdshader")

const BUFF_NAMES := {
	&"blast_step": ["Firework Step", Color(1, 0.55, 0.3)],
	&"thunder_blade": ["Thunder Blade", Color(0.5, 0.85, 1)],
	&"storm": ["Feast Storm", Color(1, 0.9, 0.5)],
}

var _hearts: HBoxContainer
var _last_hp := -1
var _wave_label: Label
var _left_label: Label
var _inv_box: HBoxContainer
var _buff_box: VBoxContainer
var _toast_box: VBoxContainer
var _menu_label: Label
var _vignette_mat: ShaderMaterial


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	GameState.hp_changed.connect(_on_hp)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.buffs_changed.connect(_refresh_buffs)
	GameState.toast.connect(_on_toast)
	GameState.icon_toast.connect(_on_icon_toast)
	GameState.recipe_discovered.connect(func(_r): _refresh_menu())
	GameState.player_hurt.connect(_on_hurt)
	# Sổ Menu (sách lật trang): phím B hoặc bấm dòng Menu
	var book := CanvasLayer.new()
	book.set_script(load("res://scripts/ui/menu_book.gd"))
	book.add_to_group(&"menu_book")
	add_child(book)
	_menu_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_menu_label.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			book.open())
	var arena := get_tree().get_first_node_in_group(&"arena")
	if arena:
		arena.wave_started.connect(func(w, _n): _wave_label.text = "WAVE %d" % w)
		arena.enemies_left_changed.connect(func(n): _left_label.text = "%d left" % n if n > 0 else "All clear")
	_on_hp(GameState.hp, GameState.max_hp)
	_refresh_inventory()
	_refresh_buffs()
	_refresh_menu()


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = Icons.strip(text)
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", 8)
	return l


func _build() -> void:
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = VIGNETTE
	vig.material = _vignette_mat
	add_child(vig)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 16)
	add_child(root)

	# góc trên trái: tim + buff
	var tl := VBoxContainer.new()
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	root.add_child(tl)
	_hearts = HBoxContainer.new()
	_hearts.add_theme_constant_override(&"separation", 2)
	_hearts.visible = false   # thay bằng bảng thanh máu/giáp/dash
	tl.add_child(_hearts)
	tl.add_child(StatusBars.new())
	_buff_box = VBoxContainer.new()
	tl.add_child(_buff_box)

	# giữa trên: đợt
	var tc := VBoxContainer.new()
	tc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tc)
	_wave_label = _label("", 30, Color(1, 0.85, 0.55))
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_wave_label)
	_left_label = _label("", 18, Color(0.9, 0.9, 0.9))
	_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_left_label)

	# trên phải: đồng hồ ngày đêm (dưới nút Settings; trong ván nằm bên trái bản đồ tròn)
	var dm := MarginContainer.new()
	dm.size_flags_horizontal = Control.SIZE_SHRINK_END
	dm.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var in_run := GameState.run_active or "--run" in OS.get_cmdline_user_args()
	dm.add_theme_constant_override(&"margin_top", 66 if in_run else 40)
	dm.add_theme_constant_override(&"margin_right", 244 if in_run else 0)
	root.add_child(dm)
	var clock := ClockDial.new(true)   # kéo mặt trời để chỉnh giờ, nút nhỏ = sang mùa kế
	clock.season_picked.connect(func(se: String):
		GameState.set_season(se)
		if not GameState.run_active:
			get_tree().reload_current_scene())
	dm.add_child(clock)
	if not in_run:   # trong làng: dời nút Settings cho thẳng tâm đồng hồ bên dưới
		_clock = clock
		get_tree().process_frame.connect(_align_settings_btn, CONNECT_ONE_SHOT)

	# trên phải: sổ thực đơn
	_menu_label = _label("", 20, UISkin.CREAM)
	_menu_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_menu_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_menu_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# nằm dưới bản đồ tròn trên dải tối mờ dần (không viền)
	var mm := MarginContainer.new()
	mm.size_flags_horizontal = Control.SIZE_SHRINK_END
	mm.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.add_theme_constant_override(&"margin_top", 236)
	mm.add_theme_constant_override(&"margin_right", -16)
	root.add_child(mm)
	var strip := PanelContainer.new()
	var ssb := UISkin.fade(true)
	ssb.content_margin_left = 120
	ssb.content_margin_right = 30
	ssb.content_margin_top = 6
	ssb.content_margin_bottom = 8
	strip.add_theme_stylebox_override(&"panel", ssb)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.add_child(strip)
	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_END
	mrow.add_theme_constant_override(&"separation", 8)
	mrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(mrow)
	var bk := TextureRect.new()   # icon sổ (svg trắng đặc), căn giữa dọc theo chữ
	var bt: Texture2D = load("res://assets/ui/svg/clock/book.svg")
	bk.texture = ImageTexture.create_from_image(bt.get_image())
	bk.custom_minimum_size = Vector2(22, 22)
	bk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mrow.add_child(bk)
	_menu_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mrow.add_child(_menu_label)

	# đáy trái (HUD v4): túi nguyên liệu ở trên, dải phím ở dưới, cùng lề 28, không nền
	var run := GameState.run_active or "--run" in OS.get_cmdline_user_args()
	mm.visible = not run   # trong ván: Menu nằm trên phiếu gọi món dưới bản đồ (floor_run)
	var bl := VBoxContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bl.offset_left = 28
	bl.offset_bottom = -28
	bl.add_theme_constant_override(&"separation", 12)
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bl)
	_inv_box = HBoxContainer.new()
	_inv_box.add_theme_constant_override(&"separation", 14)
	bl.add_child(_inv_box)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 18)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl.add_child(hb)
	var keys := [["B", "Journal" if run else "Menu"], ["Esc", "Settings"]]
	if run:
		keys.push_front(["C", "Cook"])
	for k in keys:
		var kh := HBoxContainer.new()
		kh.add_theme_constant_override(&"separation", 6)
		kh.add_child(UISkin.keycap(k[0]))
		var kl := Label.new()
		kl.text = k[1]
		kl.add_theme_font_size_override(&"font_size", 20)
		kl.add_theme_color_override(&"font_color", UISkin.MIST)
		kl.add_theme_color_override(&"font_outline_color", UISkin.INK)
		kl.add_theme_constant_override(&"outline_size", 5)
		kh.add_child(kl)
		hb.add_child(kh)

	# thông báo giữa màn hình
	_toast_box = VBoxContainer.new()
	_toast_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toast_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.custom_minimum_size = Vector2(0, 260)
	_toast_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(_toast_box)


var _clock: Control


func _align_settings_btn() -> void:
	var mb: Control = Settings.get(&"_menu_btn")
	if mb == null or _clock == null:
		return
	var d := roundf(_clock.get_global_rect().get_center().x - mb.get_global_rect().get_center().x)
	mb.offset_left += d
	mb.offset_right += d


func _on_hp(hp: int, max_hp: int) -> void:
	var prev := _last_hp
	_last_hp = hp
	for c in _hearts.get_children():
		c.queue_free()
	for i in max_hp:
		var t := TextureRect.new()
		t.texture = HEART if i < hp else HEART_EMPTY
		t.custom_minimum_size = Vector2(36, 36)
		t.pivot_offset = Vector2(18, 18)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hearts.add_child(t)
		if prev > hp and i >= hp and i < prev:
			_break_heart(t, float(i - hp) * 0.06)


## Tim vừa mất: nháy trắng, phồng lên rồi vỡ thành mảnh pixel bay ra, còn lại vỏ tim rỗng.
func _break_heart(t: TextureRect, delay: float) -> void:
	t.texture = HEART
	t.modulate = Color(3.0, 3.0, 3.0)
	var tw := t.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(t, "scale", Vector2(1.35, 1.35), 0.08)
	tw.tween_property(t, "modulate", Color(1.6, 0.6, 0.6), 0.12)
	tw.tween_callback(func():
		t.texture = HEART_EMPTY
		t.modulate = Color.WHITE
		for k in 6:
			var sh := ColorRect.new()
			sh.color = Color(0.95, 0.2, 0.25) if k % 2 == 0 else Color(1.0, 0.75, 0.75)
			sh.size = Vector2(6, 6)
			sh.position = Vector2(15, 15)
			sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.add_child(sh)
			var dir := Vector2.from_angle(k * TAU / 6.0 + 0.4)
			var st := sh.create_tween().set_parallel()
			st.tween_property(sh, "position", sh.position + dir * 26.0 + Vector2(0, 10), 0.45).set_ease(Tween.EASE_OUT)
			st.tween_property(sh, "modulate:a", 0.0, 0.45)
			st.chain().tween_callback(sh.queue_free))
	tw.tween_property(t, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK)


func _refresh_inventory() -> void:
	for c in _inv_box.get_children():
		c.queue_free()
	for id in GameState.ingredients:
		var data: IngredientData = GameState.ingredients[id]
		if GameState.count(id) <= 0:
			continue
		var h := HBoxContainer.new()
		var t := TextureRect.new()
		t.texture = data.icon
		t.custom_minimum_size = Vector2(40, 40)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(t)
		h.add_child(_label("x%d" % GameState.count(id), 22))
		RichTip.attach(h, func(): return Tips.ingredient_tip(data, GameState.count(data.id)))
		if id == GameState.ingredients.keys()[0] and "--tip-test=inv" in OS.get_cmdline_user_args():
			var hw: WeakRef = weakref(h)
			get_tree().create_timer(4.5).timeout.connect(func():
				var hn: Control = hw.get_ref()
				if hn:
					RichTip.get_inst().pin = hn.global_position + Vector2(0, -300)
					RichTip.get_inst().show_tip(hn, Tips.ingredient_tip(data, GameState.count(data.id))))
		_inv_box.add_child(h)


func _refresh_buffs() -> void:
	for c in _buff_box.get_children():
		c.queue_free()
	for id in GameState.buffs:
		var info: Array = BUFF_NAMES.get(id, [str(id), Color.WHITE])
		_buff_box.add_child(_label("✦ %s  %ds" % [info[0], ceili(GameState.buffs[id])], 18, info[1]))


func _refresh_menu() -> void:
	_menu_label.text = "Menu %d / %d" % [MenuBookData.found_count(), MenuBookData.total_recipes()]


func _on_icon_toast(icons: Array, text: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 6)
	for t in icons:
		if t is Texture2D:
			row.add_child(Icons.rect(t, 40))
	if text != "":
		row.add_child(_label(text, 24, color))
	_fade_toast(row)


func _on_toast(text: String, color: Color) -> void:
	var l := _label(text, 22, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade_toast(l)


func _fade_toast(l: Control) -> void:
	_toast_box.add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	while _toast_box.get_child_count() > 3:
		_toast_box.get_child(0).free()


func _on_hurt() -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float): _vignette_mat.set_shader_parameter("hurt", v), 0.8, 0.0, 0.5)
