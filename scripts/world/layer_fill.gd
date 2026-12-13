@tool
class_name LayerFill
extends Node2D
## Fill theo lớp (bản thử). Chỉ tô vùng: đường đất / nước / đá lát (mask RGB), cỏ là nền.
## Shader layer_fill dựng mép, bờ, bọt, bóng, cầu; script rải cây / bụi / hoa / đá theo luật (Poisson-disk).
## Trong editor: chọn node, kéo chuột trái trên viewport 2D để tô bằng brush đang chọn trong Inspector,
## chuột phải = xoá về cỏ. Ctrl+Z hoàn tác. Thả chuột thì lưu mask + rải lại.
## Khi chạy (runtime_paint): 1 cỏ  2 đường  3 nước  4 đá, lăn chuột đổi cỡ brush.

enum Brush { GRASS, PATH, WATER, STONE }

@export_file("*.png") var mask_path := "res://assets/world/maps/layer_fill_pilot_mask.png"
@export var map_size := Vector2i(480, 270)
## Mỗi texel bản đồ chia sub x sub ô mask (8 = 64 ô): mép vùng tô mịn, không bậc thang.
@export_range(1, 8) var sub := 8
@export var brush: Brush = Brush.PATH
@export_range(2, 40) var brush_radius := 8
@export var scatter_seed := 7:
	set(v):
		scatter_seed = v
		if is_inside_tree():
			rescatter()
@export var runtime_paint := true

const SHADER := preload("res://shaders/layer_fill.gdshader")
const BLOB := preload("res://shaders/layer_fill_blob.gdshader")

## Luật rải, theo thứ tự ưu tiên. Mọi món vẽ bằng shader layer_fill_blob (không sprite).
## size: [bán kính nhỏ nhất, lớn nhất] (texel); clear: tán được trùm quá vùng cấm bao nhiêu
## (âm = được chìa ra mép đường/nước như cây thật); gap: hệ số chồng tán (< 1 = mọc thành cụm);
## near: [kênh, xa nhất] = chỉ mọc gần kênh đó; chance: tỉ lệ giữ lại để còn khoảng trống.
var rules := [
	{ "kind": "tree", "size": [24, 38], "clear": -0.35, "gap": 0.72, "chance": 0.5, "per": 2600 },
	{ "kind": "bush", "size": [7, 11], "clear": -0.2, "gap": 1.4, "chance": 0.25, "per": 1400 },
	{ "kind": "rock", "size": [3, 5], "clear": 0.0, "gap": 1.5, "near": [1, 7], "chance": 0.9, "per": 120 },
	{ "kind": "rock", "size": [2, 4], "clear": 0.0, "gap": 1.5, "near": [0, 5], "chance": 0.5, "per": 200 },
]
const LOOK := {
	"tree": { "rings": 2, "bumps": 13.0, "amp": 0.07, "dark": Color(0.16, 0.36, 0.19),
		"mid": Color(0.27, 0.52, 0.25), "light": Color(0.42, 0.68, 0.32), "alt": Color(0.13, 0.40, 0.33) },
	"bush": { "rings": 1, "bumps": 9.0, "amp": 0.09, "dark": Color(0.20, 0.44, 0.20),
		"mid": Color(0.33, 0.60, 0.27), "light": Color(0.50, 0.75, 0.35), "alt": Color(0.20, 0.44, 0.20) },
	"rock": { "rings": 0, "bumps": 5.0, "amp": 0.05, "dark": Color(0.62, 0.55, 0.40),
		"mid": Color(0.78, 0.71, 0.55), "light": Color(0.86, 0.80, 0.64), "alt": Color(0.62, 0.55, 0.40) },
}

signal stroke_done(before: Image, after: Image)

var _img: Image          # bản sao CPU của mask (đọc lại sau mỗi nét) để rải đồ + undo + lưu
var _vp: SubViewport     # mask thật nằm trên GPU
var _svp: SubViewport    # nét đang tô (trắng), hiện thành preview xanh nhạt tới khi thả chuột
var _stroke: Painter
var _add: Painter        # nét tô: cộng kênh
var _mix: Painter        # nét xoá + nạp ảnh
var _ground: Sprite2D
var _shadows: Node2D
var _props: Node2D
var _cursor: Node2D
var _base_tex: ImageTexture
var _stroke_before: Image
var _painting := 0   # 0 không, 1 tô, -1 xoá
var _last := Vector2.ZERO


## Lớp vẽ trong SubViewport: base = ảnh mask đã chốt; dabs = các chấm của nét đang tô.
## Viewport vẽ lại mỗi khung (không dựa vào "không xoá" của GPU); thả chuột thì gộp nét vào base.
class Painter extends Node2D:
	var base: Texture2D
	var dabs: Array = []
	func _draw() -> void:
		if base:
			draw_texture_rect(base, Rect2(Vector2.ZERO, get_viewport().size), false)
		for d in dabs:
			draw_circle(d[0], d[1], d[2], true, -1.0, true)


func _ready() -> void:
	var msize := map_size * sub
	_vp = SubViewport.new()
	_vp.size = msize
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_mix = Painter.new()
	_vp.add_child(_mix)
	_add = Painter.new()
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = am
	_vp.add_child(_add)
	_load_mask()

	_svp = SubViewport.new()
	_svp.size = msize
	_svp.disable_3d = true
	_svp.transparent_bg = false
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_svp)
	_stroke = Painter.new()
	_svp.add_child(_stroke)

	_ground = Sprite2D.new()
	_ground.centered = false
	_ground.texture = _vp.get_texture()
	_ground.scale = Vector2.ONE / float(sub)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask_tex", _vp.get_texture())
	mat.set_shader_parameter("stroke_tex", _svp.get_texture())
	mat.set_shader_parameter("map_px", Vector2(map_size))
	_ground.material = mat
	add_child(_ground)
	_shadows = Node2D.new()
	add_child(_shadows)
	_props = Node2D.new()
	_props.y_sort_enabled = true
	add_child(_props)
	_cursor = Node2D.new()
	_cursor.draw.connect(_draw_cursor)
	add_child(_cursor)
	rescatter()


func _load_mask() -> void:
	var msize := map_size * sub
	_img = null
	if FileAccess.file_exists(mask_path):
		_img = Image.load_from_file(ProjectSettings.globalize_path(mask_path))
	if _img == null:
		_img = Image.create(msize.x, msize.y, false, Image.FORMAT_RGBA8)
		_img.fill(Color(0, 0, 0, 1))
	_img.convert(Image.FORMAT_RGBA8)
	if _img.get_size() != msize:   # mask cũ thô hơn: phóng mịn rồi làm nét lại ở 0.5
		_img.resize(msize.x, msize.y, Image.INTERPOLATE_BILINEAR)
	set_mask_image(_img, false)


func save_mask() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(mask_path.get_base_dir()))
	_img.save_png(ProjectSettings.globalize_path(mask_path))


## Nạp cả mask (undo / mở scene).
func set_mask_image(img: Image, persist := true) -> void:
	_img = img.duplicate() as Image
	if _base_tex and _base_tex.get_size() == Vector2(_img.get_size()):
		_base_tex.update(_img)
	else:
		_base_tex = ImageTexture.create_from_image(_img)
	_mix.base = _base_tex
	_mix.dabs.clear()
	_add.dabs.clear()
	_mix.queue_redraw()
	_add.queue_redraw()
	if persist:
		save_mask()
		rescatter()


func _brush_color(erase: bool) -> Color:
	if erase or brush == Brush.GRASS:
		return Color(0, 0, 0, 1)
	match brush:
		Brush.PATH: return Color(1, 0, 0, 1)
		Brush.WATER: return Color(0, 1, 0, 1)   # giữ kênh đường: đường cắt nước = cầu
		_: return Color(0, 0, 1, 1)


## Tô dọc đoạn from -> to (toạ độ local, texel bản đồ), chấm dày để nét liền.
func paint_segment(from: Vector2, to: Vector2, erase: bool) -> void:
	var col := _brush_color(erase)
	var erase_all := col == Color(0, 0, 0, 1)
	var r := float(brush_radius) * sub
	var n := maxi(1, int(from.distance_to(to) / (brush_radius * 0.3)))
	for i in n + 1:
		var at := from.lerp(to, float(i) / n) * sub
		if erase_all:   # xoá áp thẳng vào mask
			_mix.dabs.append([at, r, col])
		else:           # tô: chỉ hiện preview, thả chuột mới áp
			_stroke.dabs.append([at, r, Color.WHITE])
			_add.dabs.append([at, r, col])
	if erase_all:
		_mix.queue_redraw()
	else:
		_stroke.queue_redraw()


func begin_stroke(local: Vector2, erase: bool) -> void:
	_stroke_before = _img.duplicate() as Image
	_painting = -1 if erase else 1
	_last = local
	paint_segment(local, local, erase)


func continue_stroke(local: Vector2) -> void:
	_last_mouse = local
	_cursor.queue_redraw()
	if _painting != 0:
		paint_segment(_last, local, _painting < 0)
		_last = local


## Đọc mask từ GPU, lưu, rải lại; phát stroke_done(trước, sau) cho undo của editor.
func end_stroke() -> void:
	if _painting == 0:
		return
	_painting = 0
	_add.queue_redraw()        # áp nét đã chờ vào mask
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	set_mask_image(img, false)   # gộp nét vào base, xoá danh sách chấm
	_stroke.dabs.clear()
	_stroke.queue_redraw()
	if Engine.is_editor_hint():
		save_mask()
	rescatter()
	stroke_done.emit(_stroke_before, _img.duplicate())


# ---------- vòng brush ----------

var _last_mouse := Vector2(-999, -999)
var show_cursor := false


func _draw_cursor() -> void:
	if not show_cursor:
		return
	var col := Color(0.95, 0.45, 0.4, 0.9) if brush != Brush.GRASS else Color(1, 1, 1, 0.8)
	_cursor.draw_arc(_last_mouse, brush_radius, 0, TAU, 48, col, 0.35, true)


func set_cursor(local: Vector2, visible_now: bool) -> void:
	_last_mouse = local
	show_cursor = visible_now
	_cursor.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if Engine.is_editor_hint() or not runtime_paint:
		return
	var local := to_local(get_global_mouse_position())
	set_cursor(local, true)
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			brush_radius = mini(brush_radius + 1, 40)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			brush_radius = maxi(brush_radius - 1, 2)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if mb.pressed:
				begin_stroke(local, mb.button_index == MOUSE_BUTTON_RIGHT)
			elif _painting != 0:
				end_stroke()
	elif e is InputEventMouseMotion:
		continue_stroke(local)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := (e as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_4:
			brush = (k - KEY_1) as Brush


# ---------- rải đồ theo luật ----------

func _ch(x: float, y: float, ch: int) -> bool:
	if x < 0 or y < 0 or x >= map_size.x or y >= map_size.y:
		return false
	return _img.get_pixel(int(x * sub), int(y * sub))[ch] > 0.5


## Trong bán kính r quanh p có texel nào thuộc kênh ch (hoặc bất kỳ kênh nếu ch = -1)?
func _hit(p: Vector2, r: float, ch: int) -> bool:
	var steps := [0.0, r * 0.5, r]
	for s in steps:
		var n: int = 1 if s == 0.0 else 12
		for i in n:
			var q: Vector2 = p + Vector2.from_angle(TAU * i / n) * float(s)
			var x := q.x
			var y := q.y
			if ch >= 0:
				if _ch(x, y, ch):
					return true
			elif _ch(x, y, 0) or _ch(x, y, 1) or _ch(x, y, 2):
				return true
	return false


func rescatter() -> void:
	if _props == null:
		return
	for n in _props.get_children() + _shadows.get_children():
		n.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed
	var placed: Array = []   # [tâm, bán kính]
	for rule: Dictionary in rules:
		var tries := int(map_size.x * map_size.y / float(rule.per) * 3.0)
		for t in tries:
			var c := Vector2(rng.randf_range(0, map_size.x), rng.randf_range(0, map_size.y))
			var rad := rng.randf_range(rule.size[0], rule.size[1])
			var seed_v := rng.randf() * 100.0
			if rng.randf() > float(rule.chance):
				continue
			if _hit(c, maxf(rad * (1.0 + float(rule.clear)), 1.0), -1):
				continue
			if rule.has("near") and not _hit(c, rad + rule.near[1], rule.near[0]):
				continue
			var ok := true
			for q in placed:
				if c.distance_to(q[0]) < (rad + q[1]) * float(rule.gap):
					ok = false
					break
			if not ok:
				continue
			placed.append([c, rad])
			_spawn(rule.kind, c, rad, seed_v, rng.randf() < 0.3)


func _blob_mat(kind: String, seed_v: float, shadow: bool, alt: bool, rad: float) -> ShaderMaterial:
	var lk: Dictionary = LOOK[kind]
	var m := ShaderMaterial.new()
	m.shader = BLOB
	m.set_shader_parameter("seed", seed_v)
	m.set_shader_parameter("rings", lk.rings)
	m.set_shader_parameter("bumps", lk.bumps)
	m.set_shader_parameter("bump_amp", lk.amp)
	m.set_shader_parameter("col_dark", lk.alt if alt else lk.dark)
	m.set_shader_parameter("col_mid", (lk.mid as Color).lerp(lk.alt, 0.5) if alt else lk.mid)
	m.set_shader_parameter("col_light", lk.light)
	m.set_shader_parameter("col_ink", Color(0.07, 0.15, 0.08) if kind != "rock" else Color(0.25, 0.20, 0.12))
	m.set_shader_parameter("shadow", shadow)
	m.set_shader_parameter("shadow_alpha", 0.45 if kind == "tree" else 0.35)
	m.set_shader_parameter("curl_scale", clampf(rad * 0.28, 3.0, 9.0))
	return m


func _spawn(kind: String, at: Vector2, rad: float, seed_v: float, alt: bool) -> void:
	var body := ColorRect.new()
	body.size = Vector2.ONE * rad * 2.0
	body.position = at - body.size * 0.5
	body.material = _blob_mat(kind, seed_v, false, alt, rad)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Node2D.new()   # y-sort theo tâm
	holder.position = Vector2(0, at.y)
	body.position.y -= at.y
	holder.add_child(body)
	_props.add_child(holder)
	var sh := ColorRect.new()    # bóng: cùng hình, to hơn chút, đổ xuống-phải
	sh.size = body.size * 1.15
	sh.position = at - sh.size * 0.5 + Vector2(rad * 0.6, rad * 0.5)
	sh.material = _blob_mat(kind, seed_v, true, alt, rad)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadows.add_child(sh)
