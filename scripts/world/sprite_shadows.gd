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

## Làng 2D: bóng là bản sao sprite nằm phẳng trên đất, một màu, quay + dài theo giờ mặt trời
## (thay bản đồ bóng 3D mờ). Tắt bóng thật của đèn mặt trời.
@export var flat := false

const WORLD_SPRITE := preload("res://shaders/world_sprite.gdshader")
const FLAT_SHADOW := preload("res://shaders/flat_shadow.gdshader")

var _pairs: Array = []   # [gốc, tấm bóng]
var _sun: DirectionalLight3D


func _ready() -> void:
	if "--no-sprite-shadows" in OS.get_cmdline_user_args():
		return
	if flat:
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			l.shadow_enabled = false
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
	if s.material_override == null and not flat:
		var m := ShaderMaterial.new()
		m.shader = WORLD_SPRITE
		m.set_shader_parameter(&"sprite_texture", s.texture)
		m.set_shader_parameter(&"sway", float(s.get_meta(&"sway", 0.0)))
		s.material_override = m
		s.set_meta(&"world_sprite", true)
	var c := Sprite3D.new()
	c.set_meta(&"is_shadow_card", true)
	if flat:
		var fm := ShaderMaterial.new()
		fm.shader = FLAT_SHADOW
		fm.set_shader_parameter(&"tex", s.texture)
		c.material_override = fm
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.sorting_offset = -50.0
	else:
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
			if l.visible and (l.shadow_enabled or flat):
				_sun = l
				break
	if not is_instance_valid(_sun):
		return Vector3(0, 0, 1)
	var d := -_sun.global_basis.z
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3(0, 0, 1)


func _process(_d: float) -> void:
	# hướng nắng nằm ngang: shader (world_sprite, sprite_fx) và tấm bóng dùng chung một mặt phẳng
	var d := _sun_dir()
	RenderingServer.global_shader_parameter_set(&"sun_dir_h", d)
	# tấm bóng đứng thẳng, cùng hướng ngang với camera CHÍNH (như sprite người chơi nhìn thấy):
	# hàng pixel đáy của tấm bóng trùng đúng đáy sprite -> bóng bắt đầu ngay dưới chân.
	# (trước: tấm quay về phía mặt trời -> đáy tấm xoay lệch khỏi đáy sprite, cây/ghế dài bóng lệch hẳn ra)
	var card_basis := Basis.IDENTITY
	var cam := get_viewport().get_camera_3d()
	if cam:
		var r := cam.global_basis.x
		r.y = 0.0
		if r.length() > 0.01:
			r = r.normalized()
			card_basis = Basis(r, Vector3.UP, r.cross(Vector3.UP))
	var flat_alpha := 0.0
	if flat:
		# bóng nằm đất: trục Y của tấm = hướng bóng (ngược mặt trời), Z = lên trời; nắng thấp -> bóng dài
		var len_k := 0.8
		if is_instance_valid(_sun):
			var f := -_sun.global_basis.z
			var elev := asin(clampf(-f.y, 0.05, 1.0))
			len_k = clampf(0.55 / tan(elev), 0.35, 1.6)
			flat_alpha = 0.32 * clampf(_sun.light_energy / 1.0, 0.0, 1.0)
		card_basis = Basis(d.cross(Vector3.UP), d * len_k, Vector3.UP)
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
				if flat:
					(c.material_override as ShaderMaterial).set_shader_parameter(&"tex", s.texture)
				if s.get_meta(&"world_sprite", false):
					(s.material_override as ShaderMaterial).set_shader_parameter(&"sprite_texture", s.texture)
			var sc := s.global_basis.get_scale()
			var cb := card_basis
			c.global_basis = Basis(cb.x * sc.x, cb.y * sc.y, cb.z * sc.z)
			if flat:
				c.global_position.y = 0.015
				c.visible = flat_alpha > 0.02 and s.is_visible_in_tree()
				(c.material_override as ShaderMaterial).set_shader_parameter(&"opacity", flat_alpha)
		i -= 1
