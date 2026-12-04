extends Sprite3D
## Mắt chef vẽ bằng code trên khoảng mặt đen (sprite không có mắt).
## Mỗi ô của sheet: tìm vùng đen lớn nhất phần trên (mặt trong mũ trùm) -> toạ độ mắt; quay lưng thì ẩn.
## Biểu cảm đổi ngẫu nhiên vài giây một lần, chớp mắt xen kẽ.

const EYE_COL := Color("fee761")
const CELL := 48
## mỗi biểu cảm: các pixel (x,y) của MỘT mắt trong ô 3x3, mắt phải đối xứng
const FACES := {
	"sleepy": [Vector2i(0, 1), Vector2i(1, 1)],
	"happy": [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 1)],
	"round": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	"dot": [Vector2i(1, 1)],
	"closed": [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
}
const RANDOM_FACES := ["sleepy", "sleepy", "sleepy", "happy", "round", "dot"]

var _body: Sprite3D
var _tex_cache := {}       # texture -> Array[Vector3i] (x, y, size) mỗi frame
var _face_tex := {}
var _face := "sleepy"
var _t := 0.0
var _blink := 0.0


func _ready() -> void:
	_body = get_parent() as Sprite3D
	pixel_size = _body.pixel_size
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	render_priority = 4
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	centered = true
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for k in FACES:
		_face_tex[k] = _make_face(FACES[k])
	_pick()


func _make_face(px: Array) -> ImageTexture:
	# 2 mắt cách nhau 3px: [mắt trái 3x3][khe 1][mắt phải 3x3] = 7x3
	var img := Image.create(7, 3, false, Image.FORMAT_RGBA8)
	for p: Vector2i in px:
		img.set_pixelv(p, EYE_COL)
		img.set_pixel(6 - p.x, p.y, EYE_COL)
	return ImageTexture.create_from_image(img)


func _pick() -> void:
	_face = RANDOM_FACES.pick_random()
	_t = randf_range(2.5, 6.0)


func set_face(f: String, hold := 1.2) -> void:
	if FACES.has(f):
		_face = f
		_t = hold


func _anchors(tex: Texture2D) -> Array:
	if _tex_cache.has(tex):
		return _tex_cache[tex]
	var img := tex.get_image()
	if img.is_compressed():
		img = img.duplicate()
		img.decompress()
	var out := []
	for fy in img.get_height() / CELL:
		for fx in img.get_width() / CELL:
			out.append(_find_face(img, fx * CELL, fy * CELL))
	_tex_cache[tex] = out
	return out


## Khoảng mặt = vùng đen liền lớn nhất phần trên ô, chỉ tính pixel đen không sát nền trong suốt
## (bỏ viền ngoài). Trả (cx, cy, số pixel): nhìn thẳng ~130, nghiêng ~35, quay lưng < 10.
func _find_face(img: Image, ox: int, oy: int) -> Vector3i:
	var seen := {}
	var best := Vector3i(0, 0, 0)
	for y in range(6, 32):
		for x in range(6, 42):
			var p := Vector2i(x, y)
			if seen.has(p) or not _face_px(img, ox, oy, p):
				continue
			var stack := [p]
			seen[p] = true
			var n := 0
			var sx := 0
			var sy := 0
			while not stack.is_empty():
				var q: Vector2i = stack.pop_back()
				n += 1
				sx += q.x
				sy += q.y
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var r: Vector2i = q + d
					if r.x >= 6 and r.x < 42 and r.y >= 6 and r.y < 32 and not seen.has(r) and _face_px(img, ox, oy, r):
						seen[r] = true
						stack.append(r)
			if n > best.z:
				best = Vector3i(sx / n, sy / n, n)
	return best


func _face_px(img: Image, ox: int, oy: int, p: Vector2i) -> bool:
	if not _dark(img, ox + p.x, oy + p.y):
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := p.x + dx
			var y := p.y + dy
			if x < 0 or y < 0 or x >= CELL or y >= CELL or img.get_pixel(ox + x, oy + y).a < 0.5:
				return false
	return true


func _dark(img: Image, x: int, y: int) -> bool:
	var c := img.get_pixel(x, y)
	return c.a > 0.5 and c.r + c.g + c.b < 0.42


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_pick()
	_blink -= delta
	if _blink <= -randf_range(2.0, 4.0):
		_blink = 0.12
	var tex := _body.texture
	if tex == null:
		visible = false
		return
	var a: Array = _anchors(tex)
	var f := _body.frame
	if f >= a.size():
		visible = false
		return
	var fa: Vector3i = a[f]
	visible = _body.visible and fa.z >= 10
	if not visible:
		return
	texture = _face_tex["closed" if _blink > 0.0 else _face]
	region_enabled = fa.z < 70        # nghiêng: chỉ thấy 1 mắt
	region_rect = Rect2(0, 0, 3, 3)
	flip_h = _body.flip_h
	var ps := _body.pixel_size
	var off := _body.offset
	# toạ độ pixel trong ô -> toạ độ cục bộ của Sprite3D (centered, offset tính bằng pixel)
	# thân dùng shader billboard đầy đủ -> đặt mắt theo trục camera, không theo trục cục bộ
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var sc := _body.global_transform.basis.get_scale()
	var b := cam.global_transform.basis
	global_position = _body.global_position 		+ b.x * (fa.x + 0.5 - CELL / 2.0 + off.x) * ps * sc.x 		+ b.y * (CELL / 2.0 - fa.y - 0.5 + off.y) * ps * sc.y + b.z * 0.02
