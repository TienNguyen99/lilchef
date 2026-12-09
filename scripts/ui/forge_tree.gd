class_name ForgeTree
extends Control
## Bảng Cây Lò Rèn (mở ở Lò Rèn bằng [F]). Ô vuông là ForgeCell đặt sẵn trong forge_tree.tscn,
## script này chỉ nối dây giữa các ô, tô trạng thái, hiện bảng thông tin khi rê chuột và mở dụng cụ.

signal closed
signal forged(id: String)

const NATIVES: Dictionary = preload("res://scripts/horde/horde_test.gd").NATIVES
const ALT := {"pan": "Guard", "spear": "Throw skewer", "ladle": "Stir", "sushi": "Dash slice",
		"rolling_pin": "Pin bowl", "whisk": "Whipped vortex", "blowtorch": "Flame sweep",
		"pepper_mill": "Pepper cloud"}
const TECH: Dictionary = ChainCook.TECH

@onready var _tree: Control = %TreeArea
@onready var _lines: Control = %Lines
@onready var _points: Label = %Points
@onready var _tip: PanelContainer = %Tip
@onready var _tip_text: RichTextLabel = %TipText

var _cells := {}          # id -> ForgeCell
var _hovered := ""
var _flow := 0.0   # chạy dòng kim loại nóng trên dây đã rèn
var _hover_style := -1    # ô trường phái đang rê (-1 = không)
var _selected := "cleaver"   # dụng cụ đang xem trường phái
@onready var _style_title: Label = %StyleTitle
@onready var _style_cells: Array[ForgeCell] = [%Style0, %Style1]
@onready var _style_texts: Array[RichTextLabel] = [%StyleText0, %StyleText1]
## Hàng Tẩm (GameState.INFUSE): nút vị dựng bằng code trong %InfuseRow
@onready var _infuse_row: HBoxContainer = %InfuseRow
var _infuse_label: RichTextLabel
var _infuse_btns := {}


func _ready() -> void:
	for c in _tree.find_children("*", "ForgeCell", true, false):
		_cells[c.weapon_id] = c
		c.mouse_entered.connect(_on_hover.bind(c.weapon_id))
		c.focus_entered.connect(_on_hover.bind(c.weapon_id))
		c.mouse_exited.connect(_on_unhover.bind(c.weapon_id))
		c.pressed.connect(_on_press.bind(c.weapon_id))
	for i in 2:
		var sc := _style_cells[i]
		sc.mouse_entered.connect(_on_style_hover.bind(i))
		sc.focus_entered.connect(_on_style_hover.bind(i))
		sc.mouse_exited.connect(_on_style_unhover.bind(i))
		sc.pressed.connect(_on_style_press.bind(i))
	_lines.draw.connect(_draw_lines)
	# mỗi cột là bộ dụng cụ của một nhân vật: ghi tên nhân vật dưới cột
	for i in MenuBookData.ROLE_ORDER.size():
		var r: Dictionary = MenuBookData.ROLES[MenuBookData.ROLE_ORDER[i]]
		var l := Label.new()
		l.text = r.name
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override(&"font_size", UISkin.fs(20))
		l.add_theme_color_override(&"font_color", r.color)
		l.add_theme_color_override(&"font_outline_color", Color(0.04, 0.05, 0.08))
		l.add_theme_constant_override(&"outline_size", 5)
		l.position = Vector2(i * 345, 312)
		l.size = Vector2(345, 30)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree.add_child(l)
	_build_infuse_row()
	%Close.pressed.connect(close)
	_tip.visible = false
	hide()


func open() -> void:
	refresh()
	show()
	var first: ForgeCell = _cells.get("cleaver")
	if first:
		first.grab_focus()


func close() -> void:
	hide()
	_tip.visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or
			(event is InputEventKey and event.pressed and event.physical_keycode == KEY_F)):
		close()
		get_viewport().set_input_as_handled()


func refresh() -> void:
	for id in _cells:
		var c: ForgeCell = _cells[id]
		c.state = _state_of(id)
		c.selected = id == _selected
		var sty := GameState.active_style(id)
		c.badge = DishDB.FLAVORS[sty.flavor].color if not sty.is_empty() else Color(0, 0, 0, 0)
		c.set_icon(Icons.weapon_cur(id))
	_refresh_styles()
	_points.text = "Forge points: %d   (Forge Lv%d · +1 point per level)" % [
		GameState.forge_points(), GameState.building_level("forge")]
	_lines.queue_redraw()
	if _hovered != "":
		_show_tip(_hovered)
	elif _hover_style >= 0:
		_show_style_tip(_hover_style)


# ---------------------------------------------------------------- trường phái
func _refresh_styles() -> void:
	_refresh_infuse()
	var owned := GameState.has_weapon(_selected)
	_style_title.text = "%s styles%s" % [Player.WEAPON_INFO[_selected].name,
			"" if owned else "  (forge it first)"]
	var cur := GameState.style_of(_selected)
	for i in 2:
		var s: Dictionary = GameState.STYLES[_selected][i]
		var f: Dictionary = DishDB.FLAVORS[s.flavor]
		var sc := _style_cells[i]
		sc.weapon_id = _selected
		sc.style_idx = i
		sc.accent = f.color
		sc.set_icon(Icons.weapon(_selected))   # vũ khí thật (SVG), đồ rèn chỉ khác tên
		if not owned:
			sc.state = ForgeCell.State.LOCKED
		elif cur == i:
			sc.state = ForgeCell.State.OWNED
			sc.mastered = GameState.is_mastered(_selected, i)
		elif GameState.can_choose_style(_selected, i):
			sc.state = ForgeCell.State.AVAILABLE
		else:
			sc.state = ForgeCell.State.BLOCKED
		_style_texts[i].text = "[b][color=#%s]%s[/color][/b]  [color=#%s]%s[/color]%s
[font_size=16]%s[/font_size]" % [
			f.color.to_html(false), _gear_name(i), f.color.lerp(Color.WHITE, 0.4).to_html(false),
			"%s · %s" % [s.name, f.name],
			"  [color=#ffffff]+ active[/color]" if cur == i else "",
			Tips.colorize(s.desc) + ("  [color=#ffd27a]★ %s[/color]" % s.sig_desc if s.has("sig_desc") else "")]


func _build_infuse_row() -> void:
	var t := Label.new()
	t.text = "Infuse"
	t.add_theme_font_size_override(&"font_size", UISkin.fs(20))
	t.add_theme_color_override(&"font_color", Color(0.85, 0.9, 0.97))
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_infuse_row.add_child(t)
	for fl in GameState.INFUSE:
		var b := Button.new()
		b.custom_minimum_size = Vector2(72, 72)
		b.icon = Icons.flavor(fl)
		b.expand_icon = true
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(_on_infuse.bind(fl))
		b.mouse_entered.connect(_show_infuse_desc.bind(fl))
		b.focus_entered.connect(_show_infuse_desc.bind(fl))
		b.mouse_exited.connect(_show_infuse_desc.bind(""))
		_infuse_row.add_child(b)
		_infuse_btns[fl] = b
	_infuse_label = RichTextLabel.new()
	_infuse_label.bbcode_enabled = true
	_infuse_label.fit_content = true
	_infuse_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_infuse_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_infuse_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_infuse_label.add_theme_font_size_override(&"normal_font_size", UISkin.fs(17))
	_infuse_row.add_child(_infuse_label)


func _refresh_infuse() -> void:
	var owned := GameState.has_weapon(_selected)
	var cur := GameState.infuse_of(_selected)
	for fl in _infuse_btns:
		var b: Button = _infuse_btns[fl]
		var ok := owned and GameState.infuse_unlocked(fl)
		b.disabled = not ok
		b.button_pressed = cur == fl
		b.modulate = Color.WHITE if ok else Color(0.35, 0.4, 0.5, 0.7)
	_show_infuse_desc("")


func _show_infuse_desc(fl: String) -> void:
	if fl == "":
		fl = GameState.infuse_of(_selected)
	if not GameState.INFUSE.has(fl):
		_infuse_label.text = "[color=#8a96a8]Pick a flavor to infuse this tool. Oil burns, brine conducts shock.[/color]"
		return
	var d: Dictionary = GameState.INFUSE[fl]
	var c: Color = DishDB.FLAVORS[fl].color
	var line: String = d[GameState.infuse_kind(_selected)].desc
	if not GameState.infuse_unlocked(fl):
		line = "Find a page in %s to unlock" % MenuBookData.CHAPTERS[d.chapter].region
	_infuse_label.text = "[b][color=#%s]%s[/color][/b]  %s" % [c.to_html(false), d.name, line]


func _on_infuse(fl: String) -> void:
	GameState.set_infuse(_selected, fl)
	Sfx.play(&"pop", -4.0, 1.1)
	_refresh_infuse()


func _on_style_hover(i: int) -> void:
	_hover_style = i
	_show_style_tip(i)


func _on_style_unhover(i: int) -> void:
	if _hover_style == i:
		_hover_style = -1
		_tip.visible = false


func _on_style_press(i: int) -> void:
	var sc := _style_cells[i]
	if GameState.master_style(_selected, i):
		sc.scale = Vector2.ONE * 1.5
		create_tween().tween_property(sc, "scale", Vector2.ONE * 1.08, 0.35).set_trans(Tween.TRANS_BACK)
		sc.flash()
		GameState.say("Mastered! %s" % GameState.STYLES[_selected][i].gear3, Color(1, 0.82, 0.48))
		forged.emit(_selected)
		refresh()
	elif GameState.choose_style(_selected, i):
		sc.scale = Vector2.ONE * 1.35
		create_tween().tween_property(sc, "scale", Vector2.ONE * 1.08, 0.25).set_trans(Tween.TRANS_BACK)
		GameState.say("%s: %s style" % [Player.WEAPON_INFO[_selected].name, GameState.STYLES[_selected][i].name],
				DishDB.FLAVORS[GameState.STYLES[_selected][i].flavor].color)
		forged.emit(_selected)
		refresh()
	elif GameState.style_of(_selected) != i:
		var x := sc.position.x
		var tw := create_tween()
		for d in [6.0, -6.0, 3.0, 0.0]:
			tw.tween_property(sc, "position:x", x + d, 0.04)


## Tên đồ rèn của trường phái: T2 khi mới chọn, T3 khi đã tinh thông
func _gear_name(i: int) -> String:
	var s: Dictionary = GameState.STYLES[_selected][i]
	return s.gear3 if GameState.is_mastered(_selected, i) else s.gear


func _show_style_tip(i: int) -> void:
	var s: Dictionary = GameState.STYLES[_selected][i]
	var f: Dictionary = DishDB.FLAVORS[s.flavor]
	var t := "[b][color=#%s]%s[/color][/b]   %s style · %s flavor" % [f.color.to_html(false), _gear_name(i), s.name, f.name]
	t += "
" + Tips.colorize(s.desc)
	if s.has("sig_desc"):
		t += "
[color=#ffd27a]★ Signature: %s[/color]" % s.sig_desc
	t += "
[color=#bbaa88]While held, counts as 1 %s flavor source on the Flavor Wheel.[/color]" % f.name
	var cur := GameState.style_of(_selected)
	if not GameState.has_weapon(_selected):
		t += "
[color=#ff8866]Forge %s first[/color]" % Player.WEAPON_INFO[_selected].name
	elif cur == i and GameState.is_mastered(_selected, i):
		t += "\n[color=#ffd27a]★★ Mastered (T3): %s[/color]" % GameState.SIG3_DESC[s.sig]
	elif cur == i:
		t += "\n[color=#ffffff]Active (T2)[/color]   [color=#bbaa88]Master into %s: %s[/color]" % [s.gear3, GameState.SIG3_DESC[s.sig]]
		if GameState.can_master(_selected, i):
			t += "\n[color=#ffd24d]Click to master: %d forge points[/color]" % GameState.MASTERY_COST
		else:
			t += "\n[color=#ff8866]Mastery needs %d forge points[/color]" % GameState.MASTERY_COST
	elif cur >= 0:
		t += "
[color=#ffd24d]Click to switch (free)[/color]"
	elif GameState.forge_points() >= 1:
		t += "
[color=#ffd24d]Click to learn: 1 forge point[/color]"
	else:
		t += "
[color=#ff8866]Needs 1 forge point — upgrade the Forge[/color]"
	_place_tip(t, _style_cells[i])


func _state_of(id: String) -> int:
	if GameState.has_weapon(id):
		return ForgeCell.State.OWNED
	if not GameState.forge_requirements_met(id):
		return ForgeCell.State.LOCKED
	if GameState.can_forge(id):
		return ForgeCell.State.AVAILABLE
	return ForgeCell.State.BLOCKED     # đủ điều kiện nhưng thiếu điểm


# ---------------------------------------------------------------- dây nối
func _center(id: String) -> Vector2:
	var c: ForgeCell = _cells[id]
	return c.position + c.size * 0.5


func _parents(id: String) -> Array:
	var out := []
	if GameState.WEAPON_TREE.has(id):
		for group in GameState.WEAPON_TREE[id].requires:
			out.append_array(group)
	return out


## Các ô nằm trên đường từ gốc tới ô đang rê (để tô sáng)
func _path_to(id: String, acc: Dictionary) -> void:
	acc[id] = true
	for p in _parents(id):
		if GameState.has_weapon(p) or not GameState.has_weapon(id):
			_path_to(p, acc)


func _draw_lines() -> void:
	var lit := {}
	if _hovered != "":
		_path_to(_hovered, lit)
	for id in GameState.WEAPON_TREE:
		if not _cells.has(id):
			continue
		for p in _parents(id):
			if not _cells.has(p):
				continue
			var a := _center(p)
			var b := _center(id)
			var owned := GameState.has_weapon(p) and GameState.has_weapon(id)
			var hot := lit.has(id) and lit.has(p)
			# dây gấp khúc vuông góc: xuống - ngang - xuống
			var mid := (a.y + b.y) * 0.5
			var pts := PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b])
			if owned or hot:
				# ống kim loại nóng: viền tối + lõi cam, giọt sáng chạy từ cha xuống con
				var core := Color(1, 0.82, 0.4) if hot else Color(1.0, 0.5, 0.18)
				_lines.draw_polyline(pts, Color(0.1, 0.06, 0.05, 0.9), 7.0)
				_lines.draw_polyline(pts, core, 3.0)
				_flow_dots(pts, core.lerp(Color.WHITE, 0.6))
			else:
				# chưa rèn: nét đứt mờ
				for k in pts.size() - 1:
					_lines.draw_dashed_line(pts[k], pts[k + 1], Color(0.55, 0.6, 0.7, 0.4), 2.0, 6.0)


func _flow_dots(pts: PackedVector2Array, col: Color) -> void:
	var total := 0.0
	for k in pts.size() - 1:
		total += pts[k].distance_to(pts[k + 1])
	var gap := 22.0
	var d := fmod(_flow * 40.0, gap)
	while d < total:
		var rem := d
		for k in pts.size() - 1:
			var seg := pts[k].distance_to(pts[k + 1])
			if rem <= seg:
				var q := pts[k].lerp(pts[k + 1], rem / maxf(seg, 0.001))
				_lines.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), col)
				break
			rem -= seg
		d += gap


func _process(delta: float) -> void:
	if visible:
		_flow += delta
		_lines.queue_redraw()


# ---------------------------------------------------------------- rê chuột / bấm
func _on_hover(id: String) -> void:
	_hovered = id
	_show_tip(id)
	_lines.queue_redraw()
	# Rolling Pin: nháy các ô cha cần có
	if GameState.WEAPON_TREE.has(id) and GameState.WEAPON_TREE[id].requires.size() > 1:
		for p in _parents(id):
			if _cells.has(p):
				_cells[p].flash()


func _on_unhover(id: String) -> void:
	if _hovered == id:
		_hovered = ""
		_tip.visible = false
		_lines.queue_redraw()


func _on_press(id: String) -> void:
	_selected = id
	if GameState.has_weapon(id) or not GameState.WEAPON_TREE.has(id):
		refresh()
		return
	if GameState.forge(id):
		var c: ForgeCell = _cells[id]
		c.scale = Vector2.ONE * 1.35
		create_tween().tween_property(c, "scale", Vector2.ONE * 1.08, 0.25).set_trans(Tween.TRANS_BACK)
		GameState.say("Forged: %s!" % Player.WEAPON_INFO[id].name, Color(1, 0.85, 0.4))
		forged.emit(id)
		refresh()
	else:
		var c: ForgeCell = _cells[id]
		refresh()
		var x := c.position.x
		var tw := create_tween()
		for d in [6.0, -6.0, 3.0, 0.0]:
			tw.tween_property(c, "position:x", x + d, 0.04)


func _show_tip(id: String) -> void:
	var info: Dictionary = Player.WEAPON_INFO[id]
	var t := "%s [b]%s[/b]" % [Icons.bb(Icons.weapon_cur(id), 28), info.name]
	if GameState.WEAPON_TREE.has(id):
		t += "   [color=#bbaa88]%s branch[/color]" % GameState.WEAPON_TREE[id].branch
	else:
		t += "   [color=#bbaa88]Root tool[/color]"
	var techs := []
	for k in NATIVES.get(id, []):
		techs.append(TECH[k].name)
	var el: Dictionary = Player.ELEMENTS.get(info.get("element", ""), {})
	if not el.is_empty():
		t += "\n[color=#%s]%s[/color]  ·  %s" % [(el.color as Color).to_html(false), el.name, el.text]
	t += "\n" + String(info.get("attack", ""))
	if GameState.WEAPON_TREE.has(id):
		var tr: Dictionary = GameState.WEAPON_TREE[id]
		if GameState.has_weapon(id):
			t += "\n[color=#ffffff]Owned[/color]"
		else:
			var cost := GameState.forge_cost(id)
			t += "\nCost: [color=#ffd24d]%d forge point%s[/color]" % [cost, "" if cost == 1 else "s"]
			if tr.sibling != "" and GameState.has_weapon(tr.sibling):
				t += "  [color=#cc8866](x2: sibling %s already forged)[/color]" % Player.WEAPON_INFO[tr.sibling].name
			if not GameState.forge_requirements_met(id):
				var need := []
				for group in tr.requires:
					need.append(" or ".join((group as Array).map(func(w): return Player.WEAPON_INFO[w].name)))
				t += "\n[color=#ff8866]Needs: %s[/color]" % "  +  ".join(need)
			elif GameState.can_forge(id):
				t += "\n[color=#ffd24d]Click to forge[/color]"
			else:
				t += "\n[color=#ff8866]Not enough forge points — upgrade the Forge[/color]"
	var sty := GameState.active_style(id)
	if not sty.is_empty():
		t += "
Style: [color=#%s]%s[/color]" % [DishDB.FLAVORS[sty.flavor].color.to_html(false), sty.name]
	elif GameState.has_weapon(id):
		t += "
[color=#bbaa88]Click to pick a style[/color]"
	_place_tip(t, _cells[id])


func _place_tip(t: String, c: Control) -> void:
	_tip_text.text = t
	_tip.visible = true
	# đặt bảng cạnh ô
	_tip.reset_size()
	var p := c.global_position + Vector2(c.size.x + 14, -6)
	var vp := get_viewport_rect().size
	if p.x + _tip.size.x > vp.x - 8:
		p.x = c.global_position.x - _tip.size.x - 14
	p.y = clampf(p.y, 8, vp.y - _tip.size.y - 8)
	_tip.global_position = p
