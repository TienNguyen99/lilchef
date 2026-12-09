extends CharacterBody2D
## Nhân vật map demo: WASD / phím mũi tên, 4 hướng, hàng 0 đứng (4 khung), hàng 1 đi (8 khung).

@export var speed := 70.0
@onready var spr: Sprite2D = $Sprite
var _dir := "south"
var _t := 0.0
const TEX := {
	"south": preload("res://assets/characters/chef/chef_south.png"),
	"north": preload("res://assets/characters/chef/chef_north.png"),
	"east": preload("res://assets/characters/chef/chef_east.png"),
}


func _physics_process(delta: float) -> void:
	var v := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if "--demo-walk" in OS.get_cmdline_user_args():   # thử: tự đi vòng
		v = Vector2(cos(Time.get_ticks_msec() * 0.0008), sin(Time.get_ticks_msec() * 0.0008))
	velocity = v.normalized() * speed
	move_and_slide()
	_t += delta
	if v.length() > 0.1:
		if absf(v.x) > absf(v.y):
			_dir = "east"
			spr.flip_h = v.x < 0.0
		else:
			_dir = "south" if v.y > 0.0 else "north"
			spr.flip_h = false
		spr.texture = TEX[_dir]
		spr.frame = 8 + int(_t * 10.0) % 8
	else:
		spr.frame = int(_t * 5.0) % 4
