class_name CookPot
extends CanvasLayer
## Nồi nguyên liệu: quái rơi nguyên liệu, nhặt vào nồi (tối đa 5 ô). Giữ [F] để nấu khi muốn:
## món ra theo vị trong nồi (vị trội quyết định kiểu món, khớp công thức trong Menu Book = món hiếm).
## Chém thường chỉ là chém; nấu là quyết định của người chơi: nấu sớm ít vị, chờ đầy nồi thì món to.

signal cooked(flavors: Array)

const SIZE := 5
const HOLD := 0.6
const SLOT := 64.0

var items: Array[String] = []
var _hold := 0.0
var _pop: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _t := 0.0
var _canvas: Control
var _sizzle := false


func _ready() -> void:
	layer = 20
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_pot)
	add_child(_canvas)
	if "--pot-fill" in OS.get_cmdline_user_args():
		items.assign(["boom", "boom", "spicy", "sweet", "shock"])


func add(flavor: String) -> bool:
	if items.size() >= SIZE:
		return false
	items.append(flavor)
	_pop[items.size() - 1] = 1.0
	Sfx.play(&"pop", -6.0, 1.2 + items.size() * 0.08)
	return true


func _process(delta: float) -> void:
	_t += delta
	for i in SIZE:
		_pop[i] = maxf(_pop[i] - delta * 3.0, 0.0)
	var held := (Input.is_action_pressed(&"cook") or ("--pot-cook" in OS.get_cmdline_user_args() and _t > 8.0)) and not items.is_empty()
	if held:
		if not _sizzle:
			_sizzle = true
			Sfx.play(&"tech_sizzle", -6.0, 1.0, 0.05, HOLD + 0.2)
		_hold += delta
		if _hold >= HOLD:
			var f := items.duplicate()
			items.clear()
			_hold = 0.0
			cooked.emit(f)
	else:
		_hold = maxf(_hold - delta * 3.0, 0.0)
		_sizzle = false
	_canvas.queue_redraw()


func _draw_pot() -> void:
	var sz := _canvas.size
	var w := SIZE * SLOT + (SIZE - 1) * 8.0
	var x0 := (sz.x - w) * 0.5
	var y0 := sz.y - SLOT - 30.0
	var full := items.size() >= SIZE
	# nền: tấm slate lạnh, viền bạc; đầy nồi thì viền vàng thở
	var bg := Rect2(x0 - 14, y0 - 12, w + 28, SLOT + 24)
	_canvas.draw_rect(bg, Color(0.07, 0.09, 0.13, 0.86))
	var rim := Color(1, 0.82, 0.4, 0.6 + 0.4 * sin(_t * 6.0)) if full else Color(0.62, 0.7, 0.8, 0.8)
	_canvas.draw_rect(bg, rim, false, 2.0)
	for i in SIZE:
		var c := Vector2(x0 + i * (SLOT + 8.0) + SLOT * 0.5, y0 + SLOT * 0.5)
		var s := SLOT * (1.0 + 0.25 * _pop[i])
		var r := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
		_canvas.draw_rect(r, Color(0.13, 0.16, 0.22))
		_canvas.draw_rect(r, Color(0.35, 0.42, 0.52), false, 2.0)
		if i < items.size():
			var col: Color = DishDB.FLAVORS[items[i]].color
			_canvas.draw_rect(r.grow(-3), Color(col, 0.22 + 0.3 * _pop[i]))
			var tex := Icons.flavor(items[i])
			if tex:
				var b := sin(_t * 4.0 + i) * 2.0
				_canvas.draw_texture_rect(tex, Rect2(r.position + Vector2(8, 8 + b), r.size - Vector2(16, 16)), false)
	# thanh giữ nấu chạy dọc dưới đáy
	if _hold > 0.0:
		var k := clampf(_hold / HOLD, 0.0, 1.0)
		_canvas.draw_rect(Rect2(x0, y0 + SLOT + 4, w * k, 5), Color(1, 0.6, 0.25))
	var font := ThemeDB.fallback_font
	var hint := "[F] Cook" if not items.is_empty() else "Pot empty"
	var fs := UISkin.fs(22)
	var tw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_canvas.draw_string_outline(font, Vector2((sz.x - tw) * 0.5, y0 - 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.03, 0.04, 0.07))
	_canvas.draw_string(font, Vector2((sz.x - tw) * 0.5, y0 - 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(1, 0.85, 0.45) if full else Color(0.85, 0.9, 0.97))


## Tên + thông tin món từ các vị trong nồi. Khớp công thức (đúng bộ vị) -> món hiếm.
static func dish_info(flavors: Array) -> Dictionary:
	var f := {}
	for x in flavors:
		f[x] = int(f.get(x, 0)) + 1
	var info := {"complete": true, "flavors": f, "dish": ChainCook._dish_kind(f)}
	var mine := flavors.duplicate()
	mine.sort()
	for r in ChainCook.RECIPES:
		var need: Array = []
		for st in r.steps:
			var fl := String(st).get_slice(":", 1)
			if fl != "":
				need.append(fl)
		need.sort()
		if not need.is_empty() and need == mine:
			info.recipe = r.id
			info.recipe_name = r.name
			info.first_time = not GameState.discovered.has(StringName(r.id))
			GameState.discovered[StringName(r.id)] = true
			break
	return info
