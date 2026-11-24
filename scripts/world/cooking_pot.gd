extends StaticBody3D
## Nồi nấu ngoài trời. Đứng gần và bấm E để mở bếp.

@onready var prompt: Label3D = $Prompt
@onready var area: Area3D = $InteractArea
@onready var fire_light: OmniLight3D = $FireLight

var _player_near := false
var _t := 0.0


func _ready() -> void:
	area.body_entered.connect(func(b): if b is Player: _set_near(true))
	area.body_exited.connect(func(b): if b is Player: _set_near(false))
	prompt.visible = false


func _set_near(v: bool) -> void:
	_player_near = v
	prompt.visible = v


func _process(delta: float) -> void:
	_t += delta
	fire_light.light_energy = 2.2 + sin(_t * 13.0) * 0.25 + sin(_t * 7.3) * 0.2
	if _player_near and Input.is_action_just_pressed(&"interact"):
		get_tree().call_group(&"cooking_ui", &"open", true)
