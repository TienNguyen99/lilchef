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

var _img: Image
var _tex: ImageTexture
var _ground: Sprite2D
var _shadows: Node2D
var _props: Node2D
var _stroke_before := PackedByteArray()
var _painting := 0   # 0 không, 1 tô, -1 xoá
var _runtime_brush_before := 0


func _ready() -> void:
	_load_mask()
	_ground = Sprite2D.new()
	_ground.centered = false
	_ground.texture = _tex
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask_tex", _tex)
	mat.set_shader_parameter("map_px", Vector2(map_size))
	_ground.material = mat
	add_child(_ground)
	_shadows = Node2D.new()
	add_child(_shadows)
	_props = Node2D.new()
	_props.y_sort_enabled = true
	add_child(_props)
	rescatter()


func _load_mask() -> void:
	_img = null
	if FileAccess.file_exists(mask_path):
		_img = Image.load_from_file(ProjectSettings.globalize_path(mask_path))
	if _img == null or _img.get_size() != map_size:
		_img = Image.create(map_size.x, map_size.y, false, Image.FORMAT_RGBA8)
		_img.fill(Color(0, 0, 0, 1))
	_img.convert(Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)


func save_mask() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(mask_path.get_base_dir()))
	_img.save_png(ProjectSettings.globalize_path(mask_path))


func get_mask_bytes() -> PackedByteArray:
	return _img.get_data()


func set_mask_bytes(data: PackedByteArray) -> void:
	_img.set_data(map_size.x, map_size.y, false, Image.FORMAT_RGBA8, data)
	_tex.update(_img)
	save_mask()
	rescatter()


## Tô một vòng tròn tại toạ độ local (texel). erase = về cỏ.
func paint(local: Vector2, erase: bool) -> void:
	var c := Vector2i(local.floor())
	var r := brush_radius
	for y in range(maxi(c.y - r, 0), mini(c.y + r + 1, map_size.y)):
		for x in range(maxi(c.x - r, 0), mini(c.x + r + 1, map_size.x)):
			if Vector2(x - c.x, y - c.y).length() > r + 0.3:
				continue
			var px := _img.get_pixel(x, y)
			if erase or brush == Brush.GRASS:
				px = Color(0, 0, 0, 1)
			elif brush == Brush.PATH:
				px.r = 1.0
			elif brush == Brush.WATER:
				px.g = 1.0   # giữ kênh đường: đường cắt qua nước sẽ thành cầu
			else:
				px.b = 1.0
			_img.set_pixel(x, y, px)
	_tex.update(_img)


func begin_stroke(local: Vector2, erase: bool) -> void:
	_stroke_before = _img.get_data()
	_painting = -1 if erase else 1
	paint(local, erase)


func continue_stroke(local: Vector2) -> void:
	if _painting != 0:
		paint(local, _painting < 0)


## Trả về [trước, sau] để editor ghi undo; runtime bỏ qua.
func end_stroke() -> Array:
	_painting = 0
	if Engine.is_editor_hint():
		save_mask()
	rescatter()
	return [_stroke_before, _img.get_data()]


func _unhandled_input(e: InputEvent) -> void:
	if Engine.is_editor_hint() or not runtime_paint:
		return
	var local := to_local(get_global_mouse_position())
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

func _ch(x: int, y: int, ch: int) -> bool:
	if x < 0 or y < 0 or x >= map_size.x or y >= map_size.y:
		return false
	return _img.get_pixel(x, y)[ch] > 0.5


## Trong bán kính r quanh p có texel nào thuộc kênh ch (hoặc bất kỳ kênh nếu ch = -1)?
func _hit(p: Vector2, r: float, ch: int) -> bool:
	var steps := [0.0, r * 0.5, r]
	for s in steps:
		var n: int = 1 if s == 0.0 else 12
		for i in n:
			var q: Vector2 = p + Vector2.from_angle(TAU * i / n) * float(s)
			var x := int(q.x)
			var y := int(q.y)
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
