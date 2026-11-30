extends CanvasLayer
## Bảng nấu trong ván (phím C, chỉ khi phòng đã sạch quái). Bố cục ở scenes/ui/cook_panel.tscn,
## mỗi dòng món là scenes/ui/cook_row.tscn, mỗi ô là scenes/ui/icon_slot.tscn: chỉnh trong editor.
## Cùng luật giá với Hộp Cơm: 2 nguyên liệu cùng vị (+ thêm cho đĩa xịn, Đĩa Vàng cần 1 Sao).

signal cooked(dish: Dictionary, plate: int)

const ROW := preload("res://scenes/ui/cook_row.tscn")
const SLOT := preload("res://scenes/ui/icon_slot.tscn")

var build: RunBuild


func _ready() -> void:
	%Panel.add_theme_stylebox_override(&"panel", UISkin.ornate(18))
	%Header.add_child(UISkin.title("Camp Stove", 20))
	%Header.move_child(%Header.get_child(%Header.get_child_count() - 1), 0)
	%Close.pressed.connect(close_panel)


func toggle() -> void:
	if visible:
		close_panel()
	else:
		open()


func open() -> void:
	visible = true
	refresh()
	# mở ra: bảng nảy nhẹ từ 0.92
	var p: Control = %Panel
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2.ONE * 0.92
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.12)


func close_panel() -> void:
	visible = false


func refresh() -> void:
	for c in %List.get_children():
		c.queue_free()
	var rows := 0
	for d in DishDB.DISHES:
		if build and not build.can_offer(d):
			continue
		var any := false
		for pl in 4:
			if not GameState.cook_cost(d, pl, GameState.pantry).is_empty():
				any = true
		if not any and d.flavor != "" and int(GameState.pantry.get(d.flavor, 0)) == 0:
			continue   # chưa có nguyên liệu vị này: ẩn cho gọn
		%List.add_child(_row(d))
		rows += 1
	if rows == 0:
		var l := Label.new()
		l.text = "No ingredients. Monsters drop them."
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		%List.add_child(l)


func _row(d: Dictionary) -> Control:
	var r: PanelContainer = ROW.instantiate()
	r.add_theme_stylebox_override(&"panel", UISkin.slot(Color(0.4, 0.46, 0.58), 8))
	var lv := build.level_of(d.id) if build else -1
	var nx := mini(lv + 1, 2)
	var dish: IconSlot = r.get_node("%Dish")
	dish.tex = Icons.dish(d.id)
	dish.disabled = true
	dish.tint = DishDB.FLAVORS[d.flavor].color if d.flavor != "" else Color(0.62, 0.7, 0.8)
	(r.get_node("%Name") as Label).text = d.name + ("  " + "★".repeat(lv + 1) if lv >= 0 else "")
	(r.get_node("%Desc") as Label).text = String(DishDB.text(d, nx, float(d.lv[nx]))).get_slice("\n", 0)
	var plates: HBoxContainer = r.get_node("%Plates")
	for pl in 4:
		var cost := GameState.cook_cost(d, pl, GameState.pantry)
		var s: IconSlot = SLOT.instantiate()
		s.slot_size = 48
		s.icon_ratio = 0.5
		s.tex = Icons.flavor(d.flavor) if d.flavor != "" else Icons.ui("plus")
		s.tint = DishDB.PLATES[pl].color
		s.badge = str(2 + int(GameState.PLATE_EXTRA[pl])) + ("★" if pl == 3 else "")
		s.disabled = cost.is_empty()
		s.dim = cost.is_empty()
		s.tooltip_text = "%s · %s" % [DishDB.PLATES[pl].name, _cost_text(d, pl)]
		s.pressed.connect(func(): cooked.emit(d, pl))
		plates.add_child(s)
	return r


func _cost_text(d: Dictionary, pl: int) -> String:
	var n := 2 + int(GameState.PLATE_EXTRA[pl])
	var f: String = DishDB.FLAVORS[d.flavor].name if d.flavor != "" else "any flavor"
	return "%d %s%s" % [n, f, " + 1 Star" if pl == 3 else ""]


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()
