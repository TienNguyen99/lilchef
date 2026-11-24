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


func _ready() -> void:
	for c in _tree.find_children("*", "ForgeCell", true, false):
		_cells[c.weapon_id] = c
		c.mouse_entered.connect(_on_hover.bind(c.weapon_id))
		c.focus_entered.connect(_on_hover.bind(c.weapon_id))
		c.mouse_exited.connect(_on_unhover.bind(c.weapon_id))
		c.pressed.connect(_on_press.bind(c.weapon_id))
	_lines.draw.connect(_draw_lines)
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
		_cells[id].state = _state_of(id)
	_points.text = "Forge points: %d   (Forge Lv%d · +1 point per level)" % [
		GameState.forge_points(), GameState.building_level("forge")]
	_lines.queue_redraw()
	if _hovered != "":
		_show_tip(_hovered)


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
			var col := Color(1, 1, 1, 0.75) if owned else Color(0.5, 0.48, 0.55, 0.45)
			var w := 3.0
			if lit.has(id) and lit.has(p):
				col = Color(1, 0.82, 0.3)
				w = 5.0
			# dây gấp khúc vuông góc: xuống - ngang - xuống
			var mid := (a.y + b.y) * 0.5
			var pts := PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b])
			_lines.draw_polyline(pts, col, w, true)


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
	if GameState.has_weapon(id) or not GameState.WEAPON_TREE.has(id):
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
		var x := c.position.x
		var tw := create_tween()
		for d in [6.0, -6.0, 3.0, 0.0]:
			tw.tween_property(c, "position:x", x + d, 0.04)


func _show_tip(id: String) -> void:
	var info: Dictionary = Player.WEAPON_INFO[id]
	var t := "%s [b]%s[/b]" % [Icons.bb(Icons.weapon(id), 28), info.name]
	if GameState.WEAPON_TREE.has(id):
		t += "   [color=#bbaa88]%s branch[/color]" % GameState.WEAPON_TREE[id].branch
	else:
		t += "   [color=#bbaa88]Root tool[/color]"
	var techs := []
	for k in NATIVES.get(id, []):
		techs.append(TECH[k].name)
	t += "\nTechniques: " + "  ·  ".join(techs)
	if ALT.has(id):
		t += "\nAlt skill: " + ALT[id]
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
	_tip_text.text = t
	_tip.visible = true
	# đặt bảng cạnh ô
	var c: ForgeCell = _cells[id]
	_tip.reset_size()
	var p := c.global_position + Vector2(c.size.x + 14, -6)
	var vp := get_viewport_rect().size
	if p.x + _tip.size.x > vp.x - 8:
		p.x = c.global_position.x - _tip.size.x - 14
	p.y = clampf(p.y, 8, vp.y - _tip.size.y - 8)
	_tip.global_position = p
