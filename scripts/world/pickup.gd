extends Area3D
## Nguyên liệu rơi ra — lơ lửng phát sáng, tự hút về phía người chơi khi lại gần.

@export var ingredient_id: StringName = &"blast_cherry"
@export var magnet_range := 2.8

@onready var sprite: Sprite3D = $Sprite3D
@onready var light: OmniLight3D = $OmniLight3D

var _t := 0.0
var _picked := false
var _ready_time := 0.4  # chờ một chút trước khi cho nhặt (để thấy nó bật ra)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var data: IngredientData = GameState.ingredients.get(ingredient_id)
	if data:
		var mat: ShaderMaterial = sprite.material_override.duplicate()
		mat.set_shader_parameter("sprite_texture", data.icon)
		mat.set_shader_parameter("glow_color", data.color)
		sprite.material_override = mat
		light.light_color = data.color
	# bật lên khỏi xác quái
	sprite.position.y = 0.2
	var tw := create_tween()
	tw.tween_property(sprite, "position:y", 1.2, 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:y", 0.5, 0.25).set_ease(Tween.EASE_IN)


func _physics_process(delta: float) -> void:
	_t += delta
	_ready_time -= delta
	if _ready_time > 0.0 or _picked:
		return
	sprite.position.y = 0.5 + sin(_t * 3.0) * 0.08
	var p: Node3D = get_tree().get_first_node_in_group(&"player")
	if p and global_position.distance_to(p.global_position) < magnet_range:
		global_position = global_position.move_toward(p.global_position, delta * 7.0)
		if global_position.distance_to(p.global_position) < 0.4:
			_collect()


func _on_body_entered(body: Node) -> void:
	if body is Player and _ready_time <= 0.0:
		_collect()


func _collect() -> void:
	if _picked:
		return
	_picked = true
	GameState.add_item(ingredient_id)
	var data: IngredientData = GameState.ingredients.get(ingredient_id)
	if data:
		GameState.say("+1 %s" % data.display_name, data.color.lightened(0.3))
	FX.sparks(get_parent(), global_position + Vector3.UP * 0.5, Color(1, 1, 0.8), 12, 3.0, 0.35)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sprite, "scale", Vector3.ONE * 1.6, 0.15)
	tw.tween_property(light, "light_energy", 0.0, 0.15)
	tw.chain().tween_callback(queue_free)
