extends CharacterBody2D
## Nhân vật isometric: WASD / mũi tên, 8 hướng. chef_iso.png: 8 hàng (Đ, ĐN, N, TN, T, TB, B, ĐB), cột 0 đứng, 1-8 đi.

@export var speed := 60.0
@onready var spr: Sprite2D = $Sprite
var _row := 2
var _t := 0.0


func _physics_process(delta: float) -> void:
	var v := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if "--demo-walk" in OS.get_cmdline_user_args():
		v = Vector2(cos(Time.get_ticks_msec() * 0.0008), sin(Time.get_ticks_msec() * 0.0008))
	velocity = v.normalized() * speed * Vector2(1.0, 0.5 * 1.4)   # đi dọc màn hình chậm hơn cho hợp mặt phẳng iso
	move_and_slide()
	_t += delta
	if v.length() > 0.1:
		_row = posmod(roundi(v.angle() / (PI / 4.0)), 8)
		spr.frame = _row * 9 + 1 + int(_t * 10.0) % 8
	else:
		spr.frame = _row * 9
