class_name SpriteShadows
extends Node
## Bóng đổ đúng cho sprite billboard (kiểu HD-2D).
## Sprite billboard tự quay mặt về phía đèn trong lượt vẽ bóng, nên bóng thành một mảng tròn tối, không theo
## hướng nắng. Node này tắt bóng của sprite gốc và gắn một "tấm bóng": bản sao đứng thẳng, không billboard, chỉ
## vẽ vào bản đồ bóng (SHADOWS_ONLY). Nắng xiên tới đâu, bóng dáng người / cây / cột đèn kéo dài theo hướng đó.
## Sprite có hoạt ảnh (chef...) được đồng bộ khung hình mỗi frame.
## Bỏ qua sprite nằm phẳng (không billboard), sprite đã tắt bóng, và node trong nhóm "no_sprite_shadow".

## Bỏ qua sprite có đường dẫn khớp mẫu (String.match): lều vẽ nhìn từ trên xuống, icon nổi...
@export var skip: Array[String] = ["*Icon", "*WeaponIcon"]

const WORLD_SPRITE := preload("res://shaders/world_sprite.gdshader")

var _pairs: Array = []   # [gốc, tấm bóng]
var _sun: DirectionalLight3D


func _ready() -> void:
	if "--no-sprite-shadows" in OS.get_cmdline_user_args():
		return
	get_tree().node_added.connect(_on_added)
	_scan.call_deferred(get_tree().current_scene if get_tree().current_scene else get_parent())


func _scan(root: Node) -> void:
	if root == null:
		return
	if root is Sprite3D:
		_attach(root)
	for c in root.get_children():
		_scan(c)


func _on_added(n: Node) -> void:
	if n is Sprite3D:
		_attach.call_deferred(n)


func _attach(s: Sprite3D) -> void:
	if not is_instance_valid(s) or s.has_meta(&"shadow_card") or s.get_meta(&"is_shadow_card", false):
		return
	# nhân vật (chef) tự billboard trong shader riêng: vẫn cần tấm bóng
	var shader_bb := s.material_override is ShaderMaterial and s.get_parent() is CharacterBody3D
	if (s.billboard == BaseMaterial3D.BILLBOARD_DISABLED and not shader_bb) or s.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return
	if s.is_in_group(&"no_sprite_shadow"):
		return
	var path := str(s.get_path())
	for m in skip:
		if path.match(m):
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return
	# vật billboard thường (không shader riêng) -> nhận bóng thật qua world_sprite
	if s.material_override == null:
		var m := ShaderMaterial.new()
		m.shader = WORLD_SPRITE
		m.set_shader_parameter(&"sprite_texture", s.texture)
		m.set_shader_parameter(&"sway", float(s.get_meta(&"sway", 0.0)))
		s.material_override = m
		s.set_meta(&"world_sprite", true)
	var c := Sprite3D.new()
	c.set_meta(&"is_shadow_card", true)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	c.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	c.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	c.shaded = true
	c.texture_filter = s.texture_filter
	_copy(s, c)
	s.set_meta(&"shadow_card", c)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(c)
	_pairs.append([s, c])
	if "--shadow-log" in OS.get_cmdline_user_args():
		print("SHADOWCARD ", s.get_path())


func _copy(s: Sprite3D, c: Sprite3D) -> void:
	c.texture = s.texture
	c.pixel_size = s.pixel_size
	c.centered = s.centered
	c.offset = s.offset
	c.flip_h = s.flip_h
	c.flip_v = s.flip_v
	c.hframes = s.hframes
	c.vframes = s.vframes
	c.frame = s.frame
	c.region_enabled = s.region_enabled
	c.region_rect = s.region_rect
	c.visible = true


func _sun_dir() -> Vector3:
	if not is_instance_valid(_sun) and Engine.get_process_frames() % 30 == 0:
		_sun = null
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			if l.visible and l.shadow_enabled:
				_sun = l
				break
	if not is_instance_valid(_sun):
		return Vector3(0, 0, 1)
	var d := -_sun.global_basis.z
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3(0, 0, 1)


## Ngọn lửa gần nhất (OmniLight3D trong nhóm "shadow_light", đang sáng) mà sprite nằm trong 75% tầm sáng
func _near_light(p: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for l in get_tree().get_nodes_in_group(&"shadow_light"):
		var o := l as OmniLight3D
		if o == null or not o.is_visible_in_tree() or o.light_energy < 0.2:
			continue
		var lp := o.global_position
		var dd := Vector2(p.x - lp.x, p.z - lp.z).length()
		if dd < o.omni_range * 0.75 and dd < bd:
			bd = dd
			best = lp
	return best


func _process(_d: float) -> void:
	# hướng nắng nằm ngang: shader (world_sprite, sprite_fx) và tấm bóng dùng chung một mặt phẳng
	var d := _sun_dir()
	RenderingServer.global_shader_parameter_set(&"sun_dir_h", d)
	var card_basis := Basis(Vector3(-d.z, 0, d.x), Vector3.UP, -d)
	var i := _pairs.size() - 1
	while i >= 0:
		var so = _pairs[i][0]
		var co = _pairs[i][1]
		if not is_instance_valid(so) or not is_instance_valid(co):
			_pairs.remove_at(i)
		else:
			var s: Sprite3D = so
			var c: Sprite3D = co
			if c.texture != s.texture or c.frame != s.frame or c.flip_h != s.flip_h or c.region_rect != s.region_rect:
				_copy(s, c)
				if s.get_meta(&"world_sprite", false):
					(s.material_override as ShaderMaterial).set_shader_parameter(&"sprite_texture", s.texture)
			# tấm bóng đứng thẳng, quay mặt về phía mặt trời -> bóng đủ bề ngang ở mọi giờ;
			# đứng gần lửa trại / đuốc (nhóm "shadow_light") thì quay về phía ngọn lửa -> bóng toả ra từ lửa
			var sc := s.global_basis.get_scale()
			var cb := card_basis
			var lp := _near_light(s.global_position)
			if lp != Vector3.INF:
				var ld := s.global_position - lp
				ld.y = 0.0
				if ld.length() > 0.05:
					ld = ld.normalized()
					cb = Basis(Vector3(-ld.z, 0, ld.x), Vector3.UP, -ld)
			c.global_basis = Basis(cb.x * sc.x, cb.y * sc.y, cb.z * sc.z)
		i -= 1
