class_name DashPips
extends Control
## HUD: lượt dash (ô xanh, phần đang hồi đầy dần từ dưới lên) + tấm giáp (ô bạc). Khung pixel UISkin.slot, không emoji.

const PIP := 26.0
const GAP := 5.0
const DASH_COL := Color(0.45, 0.85, 1.0)
const ARMOR_COL := Color(0.8, 0.85, 0.95)
var _dash := 3.0
var _dash_max := 3
var _armor := 0
var _armor_max := 0
var _slot_on: StyleBoxTexture
var _slot_off: StyleBoxTexture
var _slot_armor: StyleBoxTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot_on = UISkin.slot(DASH_COL, 0)
	_slot_off = UISkin.slot(Color(0.35, 0.35, 0.4), 0)
	_slot_armor = UISkin.slot(ARMOR_COL, 0)


func _process(_delta: float) -> void:
	var hg := get_tree().get_first_node_in_group(&"horde_game")
	var lp: Node = hg.call(&"local_player") if hg else null
	if lp == null or lp.get(&"dash_charges") == null:
		return
	var d: float = lp.get(&"dash_charges")
	var dm: int = lp.get(&"dash_max")
	var a: int = lp.get(&"armor")
	var am: int = lp.get(&"armor_max")
	if absf(d - _dash) > 0.01 or dm != _dash_max or a != _armor or am != _armor_max:
		_dash = d
		_dash_max = dm
		_armor = a
		_armor_max = am
		var n := _dash_max + _armor_max
		custom_minimum_size = Vector2(n * (PIP + GAP) + (8.0 if _armor_max > 0 else 0.0), PIP)
		queue_redraw()


func _draw() -> void:
	var x := 0.0
	for i in _armor_max:
		var r := Rect2(x, 0, PIP, PIP)
		draw_style_box(_slot_armor if i < _armor else _slot_off, r)
		if i < _armor:
			# tấm giáp: khiên nhỏ vẽ bằng ô vuông
			draw_rect(Rect2(x + 8, 7, 10, 8), ARMOR_COL)
			draw_rect(Rect2(x + 10, 15, 6, 3), ARMOR_COL)
		x += PIP + GAP
	if _armor_max > 0:
		x += 8.0
	for i in _dash_max:
		var r2 := Rect2(x, 0, PIP, PIP)
		var fill := clampf(_dash - i, 0.0, 1.0)
		draw_style_box(_slot_on if fill >= 1.0 else _slot_off, r2)
		if fill > 0.0:
			var h := (PIP - 12.0) * fill
			var c := DASH_COL if fill >= 1.0 else DASH_COL.darkened(0.45)
			# lượt dash: khối đầy = sẵn sàng, khối tối đang dâng lên = đang hồi
			draw_rect(Rect2(x + 6, PIP - 6 - h, PIP - 12, h), c)
		x += PIP + GAP
