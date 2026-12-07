extends CanvasLayer
## HUD của build: thanh Cảm Hứng (Inspiration), khay thực đơn, Bánh Xe Vị (Ghép Vị).

var _insp_bar: ProgressBar
var _insp_label: Label
var _tray_box: VBoxContainer
var _wheel: Control
const COURSE_COLOR := {"appetizer": Color(1.0, 0.6, 0.3), "main": Color(1.0, 0.4, 0.35),
	"drink": Color(0.45, 0.75, 1.0), "dessert": Color(1.0, 0.6, 0.85)}
const WHEEL_SIZE := 150.0
const WHEEL_R := 54.0
const BOARD := 144.0   # plate.svg 72px x2
var _wpn_box: Control
var _build: RunBuild
var _weapons: Array = []
var _held := 0


func _ready() -> void:
	layer = 6
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 10
	top.custom_minimum_size = Vector2(360, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	top.visible = false   # Cảm Hứng đã nằm trong bảng trạng thái góc trên trái
	_insp_label = _label("Inspiration", 13, Color(1, 0.88, 0.55))
	_insp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_insp_label)
	_insp_bar = ProgressBar.new()
	_insp_bar.show_percentage = false
	_insp_bar.custom_minimum_size = Vector2(360, 10)
	_insp_bar.custom_minimum_size.y = 18
	_insp_bar.add_theme_stylebox_override(&"fill", UISkin.bar_fill(Color(1.0, 0.75, 0.3)))
	_insp_bar.add_theme_stylebox_override(&"background", UISkin.bar_bg())
	top.add_child(_insp_bar)

	# lượt dash + giáp (giữa đáy màn hình)
	var pips := DashPips.new()
	pips.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pips.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pips.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pips.offset_bottom = -100  # nằm trên thanh Chuỗi Nấu
	add_child(pips)
	pips.visible = false   # dash đã nằm trong bảng trạng thái góc trên trái

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -28
	panel.offset_bottom = -28
	panel.custom_minimum_size.x = 240   # HUD v4: cột 240, mọi thứ căn giữa cùng trục với đĩa bản đồ
	panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())   # HUD v3: không khung, nổi trên cảnh
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	_wheel = Control.new()
	_wheel.custom_minimum_size = Vector2(WHEEL_SIZE, WHEEL_SIZE)
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.draw.connect(_draw_wheel)
	v.add_child(_wheel)
	_wheel.visible = false   # user 2026-12-07: tắt Bánh Xe Vị trên HUD (không cần thiết)
	_tray_box = VBoxContainer.new()
	_tray_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tray_box.add_theme_constant_override(&"separation", 8)
	v.add_child(_tray_box)
	# chỗ tên vũ khí + thanh nhiệt (horde_test gắn vào đây)
	var ws := VBoxContainer.new()
	ws.size_flags_horizontal = Control.SIZE_FILL
	ws.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ws.add_to_group(&"weapon_slot")
	v.add_child(ws)
	# đĩa hoa văn (cùng kiểu đĩa Thực Đơn, x2 = ô 2px như icon): vũ khí đang cầm x2 giữa lòng, phím ở mép dưới
	_wpn_box = Control.new()
	_wpn_box.custom_minimum_size = Vector2(BOARD, BOARD)
	_wpn_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wpn_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wpn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_wpn_box)


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = Icons.strip(text)
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	l.add_theme_constant_override(&"outline_size", maxi(3, UISkin.fs(size) / 4))
	return l


func set_inspiration(value: float, need: float, level: int) -> void:
	get_tree().call_group(&"status_bars", &"set_inspiration", value, need, level)
	_insp_bar.value = value / need * 100.0
	# trong chuyến (Chảo Lửa): thanh Nếm, đầy thì E
	_insp_label.text = ("Taste · E!" if value >= need else "Taste") if level == 0 else "Inspiration · Chef Lv %d" % level


## Hai dụng cụ đang mang: ô vuông viền màu phẩm chất, ô đang cầm sáng + to hơn; rê chuột = tooltip.
func set_weapons(ws: Array, held: int) -> void:
	_weapons = ws.duplicate()
	_held = held
	_refresh_weapons()


func _refresh_weapons() -> void:
	if _wpn_box == null:
		return
	for c in _wpn_box.get_children():
		c.queue_free()
	if _held >= _weapons.size():
		return
	var w: String = _weapons[_held]   # mỗi nhân vật chỉ cầm 1 vũ khí
	for nm in ["plate", "plate_band"]:
		var t := TextureRect.new()
		t.texture = MenuUI.glyph(nm)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.scale = Vector2(2, 2)
		if nm == "plate_band":
			t.modulate = UISkin.GOLD
			t.material = MenuUI.wave_mat(72.0, 0.3)
			t.material.set_shader_parameter("strength", 0.9)
		_wpn_box.add_child(t)
	var ic := Icons.rect(Icons.weapon_cur(w), 64)
	ic.size = Vector2(64, 64)
	ic.position = Vector2(40, 40)
	_wpn_box.add_child(ic)
	var alt := w in ["pan", "spear", "ladle", "sushi", "rolling_pin", "whisk", "blowtorch", "pepper_mill"]
	var kc := UISkin.keycap("LMB · Shift" if alt else "LMB")
	_wpn_box.add_child(kc)
	kc.reset_size()
	kc.position = Vector2(roundf((BOARD - kc.size.x) * 0.5), BOARD - kc.size.y + 4.0)
	var hz := Control.new()
	hz.size = Vector2(BOARD, BOARD)
	RichTip.attach(hz, func(): return Tips.weapon_tip(w, true, _build))
	_wpn_box.add_child(hz)
	if "--tip-test" in OS.get_cmdline_user_args():
		get_tree().create_timer(4.0).timeout.connect(func():
			if is_instance_valid(hz):
				RichTip.get_inst().pin = hz.global_position
				RichTip.get_inst().show_tip(hz, Tips.weapon_tip(w, true, _build)))


func refresh(build: RunBuild) -> void:
	_build = build
	_refresh_weapons()
	for c in _tray_box.get_children():
		c.queue_free()
	for c in _wheel.get_children():
		c.queue_free()
	# khay món theo thứ tự ăn, mỗi món trên một đĩa lót; hàng 3 đĩa. Hai món kề nhau mà là cặp vị kề nhau
	# trên Bánh Xe Vị thì nối bằng chỉ vàng + hạt
	var row: HBoxContainer = null
	for k in build.order.size():
		var id: String = build.order[k]
		if k % 3 == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 0)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_tray_box.add_child(row)
		else:
			var prev: String = build.order[k - 1]
			var link := Control.new()
			link.custom_minimum_size = Vector2(21, 66)
			link.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if build.paired(id) and build.paired(prev) and RunBuild._wheel_neighbors(
					DishDB.get_dish(id).flavor, DishDB.get_dish(prev).flavor):
				link.draw.connect(func():
					link.draw_rect(Rect2(0, 32, 21, 2), UISkin.GOLD)
					UISkin.draw_bead(link, Vector2(10.5, 33)))
			row.add_child(link)
		var lv: int = build.tray[id].level
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(66, 66)
		cell.draw.connect(func():
			var c := Vector2(33, 33)
			cell.draw_circle(c, 33.0, UISkin.INK)
			cell.draw_circle(c, 31.0, UISkin.CREAM)
			cell.draw_circle(c, 28.0, UISkin.MIST)
			cell.draw_circle(c, 25.5, Color(0.149, 0.169, 0.267)))
		var ic := Icons.rect(Icons.dish(id), 32)
		ic.size = Vector2(32, 32)
		ic.position = Vector2(17, 15)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(ic)
		var st := _label("★".repeat(lv + 1), 10, UISkin.GOLD)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.position = Vector2(0, 42)
		st.size = Vector2(66, 14)
		cell.add_child(st)
		var did: String = id
		RichTip.attach(cell, func(): return Tips.dish_tip(build, did))
		row.add_child(cell)
	_fill_wheel(build)


static func _wheel_pos(k: int) -> Vector2:
	var ang := deg_to_rad(-90.0 + k * 60.0)
	return Vector2(WHEEL_SIZE / 2.0, WHEEL_SIZE / 2.0) + Vector2.from_angle(ang) * WHEEL_R


## Vẽ Bánh Xe Vị: cạnh lục giác = cặp kề, đường chéo (nét đứt) = cặp Tương Phản; cặp đang bật thì sáng.
func _draw_wheel() -> void:
	if _build == null:
		return
	var fus := _build.fusions()
	var fc := _build.flavor_counts()
	for f in DishDB.FUSIONS:
		var pa := _wheel_pos(DishDB.WHEEL.find(f.a))
		var pb := _wheel_pos(DishDB.WHEEL.find(f.b))
		var on: bool = fus.has(f.id)
		var col: Color = (DishDB.FLAVORS[f.a].color as Color).lerp(DishDB.FLAVORS[f.b].color, 0.5)
		if on:
			var w := 3.0 + 1.5 * mini(int(fus[f.id]), 3)
			if f.clash:
				_wheel.draw_dashed_line(pa, pb, col, w, 6.0)
			else:
				_wheel.draw_line(pa, pb, Color(col, 0.35), w + 6.0)
				_wheel.draw_line(pa, pb, col.lightened(0.25), w)
		else:
			if f.clash:
				_wheel.draw_dashed_line(pa, pb, Color(0.5, 0.5, 0.5, 0.18), 1.5, 5.0)
			else:
				_wheel.draw_line(pa, pb, Color(0.5, 0.5, 0.5, 0.25), 2.0)
	var dom := _build.dominant()
	for k in DishDB.WHEEL.size():
		var fl: String = DishDB.WHEEL[k]
		var p := _wheel_pos(k)
		var col: Color = DishDB.FLAVORS[fl].color
		var n: int = fc.get(fl, 0)
		_wheel.draw_circle(p, 15.0, Color(0.08, 0.06, 0.07, 0.95))
		_wheel.draw_arc(p, 15.0, 0.0, TAU, 24, col if n > 0 else Color(col, 0.3), 3.0 if fl == dom else 2.0)


## Biểu tượng vị, số nguồn và vùng rê chuột (tooltip) trên Bánh Xe Vị
func _fill_wheel(build: RunBuild) -> void:
	var fc := build.flavor_counts()
	var fus := build.fusions()
	var dom := build.dominant()
	for k in DishDB.WHEEL.size():
		var fl: String = DishDB.WHEEL[k]
		var info: Dictionary = DishDB.FLAVORS[fl]
		var n: int = fc.get(fl, 0)
		var l := Control.new()
		l.size = Vector2(34, 30)
		var fi := Icons.rect(Icons.flavor(fl), 22)
		fi.size = Vector2(22, 22)
		fi.position = Vector2(2, 4)
		fi.modulate = Color.WHITE if n > 0 else Color(0.45, 0.45, 0.45, 0.8)
		l.add_child(fi)
		if n > 0:
			var nl := _label(str(n), 12, info.color)
			nl.position = Vector2(22, 12)
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.add_child(nl)
		l.position = _wheel_pos(k) - l.size / 2.0
		var ff: String = fl
		RichTip.attach(l, func():
			var lines: Array[String] = ["%d source(s): tray appetizers + held tool style" % n]
			for f in DishDB.FUSIONS:
				if f.a == ff or f.b == ff:
					var on: bool = build.fusions().has(f.id)
					lines.append("%s %s %s" % ["[color=#ffffff]●[/color]" if on else "[color=#555555]○[/color]", f.icon,
							("[color=#ffd27a]%s[/color]" if on else "[color=#888888]%s[/color]") % f.name])
			return {"title": "%s %s" % [info.icon, info.name], "rarity": mini(n, 3), "body": "\n".join(lines)})
		_wheel.add_child(l)
	for f in DishDB.FUSIONS:
		var pa := _wheel_pos(DishDB.WHEEL.find(f.a))
		var pb := _wheel_pos(DishDB.WHEEL.find(f.b))
		var hz := Control.new()
		hz.size = Vector2(18, 18)
		hz.position = pa.lerp(pb, 0.32 if f.clash else 0.5) - hz.size / 2.0
		var fid: String = f.id
		RichTip.attach(hz, func(): return Tips.fusion_tip(build, fid))
		if fus.has(f.id):
			var spark := _label("✦", 14, Color(1, 0.85, 0.4))
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spark.position = Vector2(2, -4)
			hz.add_child(spark)
		_wheel.add_child(hz)
	if dom != "":
		var cr := Icons.rect(Icons.ui("crown"), 26)
		cr.size = Vector2(28, 28)
		cr.position = Vector2(WHEEL_SIZE, WHEEL_SIZE) / 2.0 - cr.size / 2.0
		var dd := dom
		RichTip.attach(cr, func(): return Tips.dominant_tip(dd))
		_wheel.add_child(cr)
	_wheel.queue_redraw()
