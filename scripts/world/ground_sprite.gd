class_name GroundSprite
extends RefCounted
## Một luật cho mọi vật đứng trên đất (nhà, cây, bụi, giếng, đèn...): giống chef.
## - Mật độ 0.036 m/px, không bao giờ phóng to (art vẽ đúng cỡ bằng PixelLab).
## - Billboard quay về camera nhưng xoay quanh CHÂN: pixel thật dưới cùng của ảnh nằm đúng gốc node
##   (y = 0), nên không còn lơ lửng. Bóng nắng do SpriteShadows gắn.

const PX := 0.036

static var _pad_cache := {}


## Số hàng trong suốt ở đáy ảnh (để chân pixel thật chạm đất)
static func bottom_pad(tex: Texture2D) -> int:
	if tex == null:
		return 0
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _pad_cache.has(key):
		return _pad_cache[key]
	var img := tex.get_image()
	var pad := 0
	if img:
		var r := img.get_used_rect()
		pad = img.get_height() - r.end.y
	_pad_cache[key] = pad
	return pad


## Đặt (hoặc đổi) ảnh cho một Sprite3D theo luật trên. Sprite nằm ở gốc node cha, y = 0.
static func apply(s: Sprite3D, tex: Texture2D, flip := false) -> void:
	s.texture = tex
	s.pixel_size = PX
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.centered = true
	s.flip_h = flip
	var h := tex.get_height() if tex else 0
	s.offset = Vector2(0, h / 2.0 - bottom_pad(tex))


static func make(tex: Texture2D, flip := false) -> Sprite3D:
	var s := Sprite3D.new()
	apply(s, tex, flip)
	return s
