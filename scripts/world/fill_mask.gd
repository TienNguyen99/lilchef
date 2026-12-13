@tool
class_name FillMask
extends Node
## Mask tô vùng cho layer fill (bản iso): RGB = đường / nước / đá, mỗi texel bản đồ chia sub x sub ô.
## Vẽ trên GPU: viewport mask (base + nét đã thả) và viewport nét đang tô (preview).
## Thả chuột: nét được áp vào mask, đọc lại về CPU (image), phát changed + stroke_done.

signal changed
signal stroke_done(before: Image, after: Image)

enum Brush { GRASS, PATH, WATER, STONE }

var map_size := Vector2i(480, 270)
var sub := 8
var mask_path := ""
var brush: Brush = Brush.WATER
var brush_radius := 10
var image: Image          # bản CPU, đọc sau mỗi nét

var _vp: SubViewport
var _svp: SubViewport
var _mix: _Painter
var _add: _Painter
var _stroke: _Painter
var _base: ImageTexture
var _before: Image
var _painting := 0
var _last := Vector2.ZERO


class _Painter extends Node2D:
	var base: Texture2D
	var dabs: Array = []
	func _draw() -> void:
		if base:
			draw_texture_rect(base, Rect2(Vector2.ZERO, get_viewport().size), false)
		for d in dabs:
			draw_circle(d[0], d[1], d[2], true, -1.0, true)


func setup(size: Vector2i, sub_cells: int, path: String) -> void:
	map_size = size
	sub = sub_cells
	mask_path = path
	_vp = _make_vp()
	_mix = _Painter.new()
	_vp.add_child(_mix)
	_add = _Painter.new()
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = am
	_vp.add_child(_add)
	_svp = _make_vp()
	_stroke = _Painter.new()
	_svp.add_child(_stroke)
	var img: Image = null
	if FileAccess.file_exists(mask_path):
		img = Image.load_from_file(ProjectSettings.globalize_path(mask_path))
	var ms := map_size * sub
	if img == null:
		img = Image.create(ms.x, ms.y, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 1))
	img.convert(Image.FORMAT_RGBA8)
	if img.get_size() != ms:
		img.resize(ms.x, ms.y, Image.INTERPOLATE_BILINEAR)
	set_image(img, false)


func _make_vp() -> SubViewport:
	var v := SubViewport.new()
	v.size = map_size * sub
	v.disable_3d = true
	v.transparent_bg = false
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v


func mask_texture() -> Texture2D:
	return _vp.get_texture()


func stroke_texture() -> Texture2D:
	return _svp.get_texture()


## Kênh ch (0 đường, 1 nước, 2 đá) tại toạ độ bản đồ (texel, có thể lẻ).
func at(x: float, y: float, ch: int) -> bool:
	if x < 0 or y < 0 or x >= map_size.x or y >= map_size.y:
		return false
	return image.get_pixel(int(x * sub), int(y * sub))[ch] > 0.5


func set_image(img: Image, persist := true) -> void:
	image = img.duplicate() as Image
	if _base and _base.get_size() == Vector2(image.get_size()):
		_base.update(image)
	else:
		_base = ImageTexture.create_from_image(image)
	_mix.base = _base
	_mix.dabs.clear()
	_add.dabs.clear()
	_stroke.dabs.clear()
	for p in [_mix, _add, _stroke]:
		p.queue_redraw()
	if persist:
		save()
	changed.emit()


func save() -> void:
	if mask_path == "":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(mask_path.get_base_dir()))
	image.save_png(ProjectSettings.globalize_path(mask_path))


func _color(erase: bool) -> Color:
	if erase or brush == Brush.GRASS:
		return Color(0, 0, 0, 1)
	match brush:
		Brush.PATH: return Color(1, 0, 0, 1)
		Brush.WATER: return Color(0, 1, 0, 1)
		_: return Color(0, 0, 1, 1)


func _segment(from: Vector2, to: Vector2, erase: bool) -> void:
	var col := _color(erase)
	var erase_all := col == Color(0, 0, 0, 1)
	var r := float(brush_radius) * sub
	var n := maxi(1, int(from.distance_to(to) / (brush_radius * 0.3)))
	for i in n + 1:
		var p := from.lerp(to, float(i) / n) * sub
		if erase_all:
			_mix.dabs.append([p, r, col])
		else:
			_stroke.dabs.append([p, r, Color.WHITE])
			_add.dabs.append([p, r, col])
	if erase_all:
		_mix.queue_redraw()
	else:
		_stroke.queue_redraw()


func begin_stroke(p: Vector2, erase: bool) -> void:
	_before = image.duplicate() as Image
	_painting = -1 if erase else 1
	_last = p
	_segment(p, p, erase)


func continue_stroke(p: Vector2) -> void:
	if _painting != 0:
		_segment(_last, p, _painting < 0)
		_last = p


func is_painting() -> bool:
	return _painting != 0


func end_stroke() -> void:
	if _painting == 0:
		return
	_painting = 0
	_add.queue_redraw()
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	set_image(img, Engine.is_editor_hint())
	stroke_done.emit(_before, image.duplicate())
