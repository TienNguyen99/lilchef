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
	panel.offset_right = -24
	panel.offset_bottom = -24
	panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())   # HUD v3: không khung, nổi trên cảnh
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	_wheel = Control.new()
	_wheel.custom_minimum_size = Vector2(WHEEL_SIZE, WHEEL_SIZE)
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.draw.connect(_draw_wheel)
	v.add_child(_wheel)
	_tray_box = VBoxContainer.new()
	_tray_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	_tray_box.visible = false   # HUD gọn: món đang có xem trong Sổ Menu (B)
	v.add_child(_tray_box)
	# cụm kim cương: ô to = dụng cụ đang cầm (LMB), ô vừa bên trái = dụng cụ phụ (Q)
	_wpn_box = Control.new()
	_wpn_box.custom_minimum_size = Vector2(140, 112)
	_wpn_box.size_flags_horizontal = Control.SIZE_SHRINK_END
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
	_insp_label.text = "Inspiration · Chef Lv %d" % level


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
	for i in _weapons.size():
		if i != _held:
			continue   # mỗi nhân vật chỉ cầm 1 vũ khí
		var w: String = _weapons[i]
		var held := true
		var cell := UISkin.diamond("xl" if held else "big", Icons.weapon_cur(w), 32)
		cell.position = Vector2(30, 6)
		(cell.get_node(^"Icon") as Control).scale = Vector2.ONE   # icon giữ 1:1
		if not held:
			(cell.get_node(^"Icon") as CanvasItem).modulate = Color(0.75, 0.75, 0.8)
		var kc := UISkin.keycap("LMB" if held else "Q")
		kc.position = Vector2(70, 80)
		cell.add_child(kc)
		RichTip.attach(cell, func(): return Tips.weapon_tip(w, held, _build))
		if held and "--tip-test" in OS.get_cmdline_user_args():
			get_tree().create_timer(4.0).timeout.connect(func():
				if is_instance_valid(cell):
					RichTip.get_inst().pin = cell.global_position
					RichTip.get_inst().show_tip(cell, Tips.weapon_tip(w, true, _build)))
		_wpn_box.add_child(cell)
		if held:
			_wpn_box.move_child(cell, -1)


func refresh(build: RunBuild) -> void:
	_build = build
	_refresh_weapons()
	for c in _tray_box.get_children():
		c.queue_free()
	for c in _wheel.get_children():
		c.queue_free()
	# khay món: mỗi món một ô (viền theo màu nhóm món), ô trống mờ = còn chỗ
	for course in ["appetizer", "main", "drink", "dessert"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 3)
		var cc: Color = COURSE_COLOR[course]
		var cap: int = DishDB.COURSE_SLOTS[course]
		var n := 0
		for id in build.order:
			var d := DishDB.get_dish(id)
			if d.course != course:
				continue
			n += 1
			var lv: int = build.tray[id].level
			var tip: Dictionary = Tips.dish_tip(build, id)
			var cell := PanelContainer.new()
			cell.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
			var ov := Control.new()
			ov.custom_minimum_size = Vector2(32, 32)
			ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic := Icons.rect(Icons.dish(id), 32)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ov.add_child(ic)
			var st := _label("★".repeat(lv + 1), 10, Color(1, 0.85, 0.3))
			st.position = Vector2(-2, 18)
			ov.add_child(st)
			cell.add_child(ov)
			var did: String = id
			RichTip.attach(cell, func(): return Tips.dish_tip(build, did))
			row.add_child(cell)
		# ô trống không vẽ nữa: trông như ô vũ khí/đồ, gây hiểu nhầm. Chỉ món đã có mới hiện.
		for k in 0:
			var empty := PanelContainer.new()
			empty.add_theme_stylebox_override(&"panel", UISkin.slot(cc.darkened(0.55), 5))
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(26, 26)
			empty.add_child(sp)
			empty.modulate.a = 0.6
			var cn: String = course
			RichTip.attach(empty, func(): return {"title": "Empty %s slot" % cn.capitalize(), "rarity": 0,
					"body": "[color=#8a8070]Fill it from the Cloche when Inspiration is full[/color]"})
			row.add_child(empty)
		if n > 0:
			_tray_box.add_child(row)
		else:
			row.queue_free()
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
