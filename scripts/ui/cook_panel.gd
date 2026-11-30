extends CanvasLayer
## Bảng nấu trong ván (phím C, chỉ khi phòng đã sạch quái): nấu món từ nguyên liệu quái rơi
## (GameState.pantry) rồi ăn ngay. Cùng luật giá với Hộp Cơm: 2 nguyên liệu cùng vị (+ thêm cho đĩa xịn,
## Đĩa Vàng cần 1 Sao). Món không vị dùng vị đang có nhiều nhất.

signal cooked(dish: Dictionary, plate: int)

var build: RunBuild
var _root: PanelContainer
var _list: VBoxContainer


func _ready() -> void:
	layer = 20
	visible = false
	_root = PanelContainer.new()
	_root.add_theme_stylebox_override(&"panel", UISkin.ornate(18))
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.custom_minimum_size = Vector2(620, 0)
	_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_root)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	_root.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(UISkin.title("Camp Stove", 20))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := Button.new()
	close.text = "Close [C]"
	close.pressed.connect(close_panel)
	head.add_child(close)
	v.add_child(head)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 380)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	sc.add_child(_list)


func toggle() -> void:
	if visible:
		close_panel()
	else:
		open()


func open() -> void:
	visible = true
	refresh()


func close_panel() -> void:
	visible = false


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var rows := 0
	for d in DishDB.DISHES:
		if build and not build.can_offer(d):
			continue
		var best := -1
		for pl in 4:
			if not GameState.cook_cost(d, pl, GameState.pantry).is_empty():
				best = pl
		if best < 0 and d.flavor != "" and int(GameState.pantry.get(d.flavor, 0)) == 0:
			continue   # chưa có nguyên liệu vị này: ẩn cho gọn
		_list.add_child(_row(d, best))
		rows += 1
	if rows == 0:
		var l := Label.new()
		l.text = "No ingredients. Monsters drop them."
		_list.add_child(l)


func _row(d: Dictionary, best: int) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", UISkin.slot(Color(0.4, 0.46, 0.58), 6))
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	p.add_child(h)
	h.add_child(Icons.rect(Icons.dish(d.id), 36))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lv := build.level_of(d.id) if build else -1
	var name := Label.new()
	name.text = d.name + ("  " + "★".repeat(lv + 1) if lv >= 0 else "")
	name.add_theme_font_size_override(&"font_size", 16)
	col.add_child(name)
	var ds := Label.new()
	ds.text = String(DishDB.text(d, mini(lv + 1, 2), float(d.lv[mini(lv + 1, 2)]))).get_slice("\n", 0)
	ds.add_theme_font_size_override(&"font_size", 12)
	ds.add_theme_color_override(&"font_color", Color(0.8, 0.8, 0.75))
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ds.custom_minimum_size = Vector2(260, 0)
	col.add_child(ds)
	h.add_child(col)
	# một nút mỗi hạng đĩa: giá ghi bằng icon vị
	for pl in 4:
		var cost := GameState.cook_cost(d, pl, GameState.pantry)
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 44)
		b.tooltip_text = "%s\n%s" % [DishDB.PLATES[pl].name, _cost_text(d, pl)]
		b.disabled = cost.is_empty()
		b.icon = Icons.flavor(d.flavor) if d.flavor != "" else Icons.ui("plus")
		b.text = str(2 + int(GameState.PLATE_EXTRA[pl])) + ("+★" if pl == 3 else "")
		b.add_theme_font_size_override(&"font_size", 12)
		b.modulate = DishDB.PLATES[pl].color.lerp(Color.WHITE, 0.5) if not b.disabled else Color(0.5, 0.5, 0.5)
		b.pressed.connect(func(): cooked.emit(d, pl))
		h.add_child(b)
	return p


func _cost_text(d: Dictionary, pl: int) -> String:
	var n := 2 + int(GameState.PLATE_EXTRA[pl])
	var f: String = DishDB.FLAVORS[d.flavor].name if d.flavor != "" else "any flavor"
	return "%d %s%s" % [n, f, " + 1 Star" if pl == 3 else ""]


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()
