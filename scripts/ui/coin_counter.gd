@tool
class_name CoinCounter
extends HBoxContainer
## Đồng vàng lấp lánh (assets/icons/px/coin_shine.png, 12 khung) + số xu đếm nhảy dần.
## Kéo scenes/ui/coin_counter.tscn vào HUD nào cũng được; tự đọc GameState.meta.coins.

const SHEET := preload("res://assets/icons/px/coin_shine.png")
const FRAMES := 12
const FPS := 16.0
## nghỉ giữa hai lần loé sáng (giây)
@export var rest := 2.2
@export var icon_size := 44:
	set(v):
		icon_size = v
		if is_node_ready():
			%Icon.custom_minimum_size = Vector2(v, v)

var _atlas := AtlasTexture.new()
var _t := 0.0
var _shown := -1.0


func _ready() -> void:
	_atlas.atlas = SHEET
	_atlas.region = Rect2(0, 0, 32, 32)
	%Icon.texture = _atlas
	%Icon.custom_minimum_size = Vector2(icon_size, icon_size)
	if Engine.is_editor_hint():
		return
	_shown = float(GameState.meta.coins)
	%Count.text = str(int(_shown))


func _process(delta: float) -> void:
	_t += delta
	var cyc := FRAMES / FPS + rest
	var f := int(fmod(_t, cyc) * FPS)
	_atlas.region = Rect2(32 * (f if f < FRAMES else 0), 0, 32, 32)
	if Engine.is_editor_hint():
		return
	var real := float(GameState.meta.coins)
	if absf(real - _shown) >= 0.5:
		var up := real > _shown
		_shown = move_toward(_shown, real, maxf(absf(real - _shown) * 6.0 * delta, 1.0))
		%Count.text = str(int(round(_shown)))
		if up and _t - _last_pop > 0.12:
			_pop()


var _last_pop := 0.0


func _pop() -> void:
	_last_pop = _t
	%Icon.pivot_offset = %Icon.size * 0.5
	%Icon.scale = Vector2.ONE * 0.8
	create_tween().tween_property(%Icon, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
