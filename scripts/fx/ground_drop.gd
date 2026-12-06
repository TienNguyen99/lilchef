class_name GroundDrop
extends Node3D
## Đồ rơi dưới đất (nguyên liệu, nguyên liệu quý). Node gốc nằm sát mặt đất, chỉ trượt ngang.
## Độ cao do AnimationPlayer "Anim" trong ground_drop.tscn: drop (nảy 2 lần), toss (văng từ cây),
## idle (nhấp nhô), pull (nhấc lên khi bị hút). Không phóng to: art 16px dùng đúng 0.036.

const PX := 0.036
## Cao tối đa trên thế giới (m); art lớn hơn 16px thì thu nhỏ cho vừa, không bao giờ phóng to
const MAX_SIZE := 0.6

@onready var art: Sprite3D = $Art
@onready var anim: AnimationPlayer = $Anim


func setup(tex: Texture2D, tint := Color.WHITE, tossed := false, outline := Color.WHITE) -> void:
	if not is_node_ready():
		await ready
	art.texture = tex
	var w := tex.get_size().x if tex else 16.0
	art.pixel_size = minf(PX, MAX_SIZE / w)
	var m := (art.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter(&"sprite_texture", tex)
	m.set_shader_parameter(&"tex_size", tex.get_size() if tex else Vector2(16, 16))
	m.set_shader_parameter(&"tint", tint)
	m.set_shader_parameter(&"outline_color", outline)
	art.material_override = m
	anim.play(&"toss" if tossed else &"drop")
	anim.queue(&"idle")


## Bắt đầu bị hút về người chơi
func pull() -> void:
	if anim.current_animation != "pull":
		anim.play(&"pull")
