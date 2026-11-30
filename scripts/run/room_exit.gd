class_name RoomExit
extends Node3D
## Lối ra giữa hai khu: một khe hở trong vách đá, đường mòn chạy qua.
## Bị chặn (đang đánh, hoặc lối vừa đi qua) = vài tảng đá trồi lên lấp khe. Mở = đá lún xuống, bụi tung.
## Đặt ở giữa vách (FloorRun xoay để -Z hướng ra ngoài khu). Chỉnh dáng trong room_exit.tscn.

## Đá lấp khe (cùng mật độ pixel với chef)
@export var boulders: Array[Texture2D] = []
## Số tảng đá xếp ngang khe
@export var count := 3
## Khoảng cách giữa các tảng (mét)
@export var spacing := 1.15
@export var pixel_size := 0.045

@onready var _label: Label3D = $Label
@onready var _icon: Sprite3D = $Icon
var _rocks: Array[Sprite3D] = []
var _blocked := true
var _color := Color.WHITE
## false = khu phía sau đã đi qua: không cần nhãn
var show_info := true


func _ready() -> void:
	for i in count:
		var s := Sprite3D.new()
		s.texture = boulders[i % boulders.size()] if not boulders.is_empty() else null
		s.pixel_size = pixel_size
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.shaded = false
		s.flip_h = i % 2 == 1
		s.position.x = (float(i) - (count - 1) * 0.5) * spacing
		add_child(s)
		_rocks.append(s)
	_apply(_blocked, false)


## Ghi icon + tên của khu phía sau.
func setup(icon: Texture2D, room_name: String, color: Color) -> void:
	_icon.texture = icon
	_icon.modulate = color
	_label.text = room_name
	_label.modulate = color
	_color = color


func set_blocked(blocked: bool, animate := false) -> void:
	if not is_node_ready():
		_blocked = blocked
		return
	if blocked == _blocked and animate:
		return
	_blocked = blocked
	_apply(blocked, animate)


func _rock_y(s: Sprite3D, up: bool) -> float:
	var h := (s.texture.get_height() if s.texture else 64) * s.pixel_size
	return h * 0.5 if up else -h * 0.55


func _apply(blocked: bool, animate: bool) -> void:
	_label.visible = not blocked and show_info
	_icon.visible = not blocked and show_info
	for i in _rocks.size():
		var s := _rocks[i]
		var y := _rock_y(s, blocked)
		if animate:
			s.visible = true
			var tw := s.create_tween()
			tw.tween_interval(i * 0.07)
			if blocked:
				tw.tween_property(s, "position:y", y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				tw.tween_property(s, "position:y", y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(s.hide)
		else:
			s.position.y = y
			s.visible = blocked
	if animate:
		var root := get_parent()
		FX.sparks(root, position + Vector3.UP * 0.3, Color(0.55, 0.45, 0.32), 22, 2.6, 0.7, true)
		if not blocked:
			FX.sparks(root, position + Vector3.UP * 1.2, _color, 14, 2.4, 0.6)
