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
const V := "res://assets/world/village/sprites/"
const SHADOW := Color(0.098, 0.235, 0.243, 1.0)   # G_DEEP, đặc: giữ đúng palette

## Luật rải, theo thứ tự ưu tiên (cây trước, cỏ lặt vặt sau). Mọi phép đo tính theo tán của hình
## (tâm hình, bán kính ~ nửa cạnh), không theo chân, để tán cây không trùm lên đường hay nước.
## r: khoảng cách Poisson giữa hai món cùng loại; clear: khoảng trống từ mép tán tới đường/nước/đá;
## near: [kênh, xa nhất] = chỉ mọc gần kênh đó; chance: tỉ lệ giữ lại để có khoảng trống.
var rules := [
	{ "tex": [V + "oak_a.png", V + "oak_b.png"], "r": 72, "clear": 2, "chance": 0.7, "shadow": true },
	{ "tex": [V + "deco/mossy_rock.png", "res://assets/world/props/pebble.png"], "r": 40, "clear": 1,
		"near": [1, 8], "chance": 0.9, "shadow": true },
	{ "tex": [V + "bush.png", V + "bush_berry.png"], "r": 44, "clear": 2, "chance": 0.6, "shadow": true },
	{ "tex": [V + "flowers.png", V + "deco/yellow_flowers.png"], "r": 26, "clear": 1,
		"near": [0, 12], "chance": 0.8 },
	{ "tex": [V + "deco/grass_tuft.png"], "r": 40, "clear": 1, "chance": 0.4 },
]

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
	var placed: Array = []   # [tâm tán, bán kính tán, luật]
	for ri in rules.size():
		var rule: Dictionary = rules[ri]
		var r: float = rule.r
		var tries := int(map_size.x * map_size.y / (r * r) * 4.0)
		for t in tries:
			var p := Vector2(rng.randf_range(4, map_size.x - 4), rng.randf_range(8, map_size.y - 2)).floor()
			var tex: Texture2D = load(rule.tex[rng.randi() % rule.tex.size()])
			if rng.randf() > float(rule.get("chance", 1.0)):
				continue
			var fr := minf(tex.get_width(), tex.get_height()) * 0.42
			var c := p - Vector2(0, tex.get_height() * 0.5)
			if _hit(c, fr + rule.clear, -1):
				continue
			if rule.has("near") and not _hit(c, fr + rule.near[1], rule.near[0]):
				continue
			var ok := true
			for q in placed:
				var dmin: float = (fr + q[1]) * 0.8
				if q[2] == ri:
					dmin = maxf(dmin, r)
				if c.distance_to(q[0]) < dmin:
					ok = false
					break
			if not ok:
				continue
			placed.append([c, fr, ri])
			_spawn(tex, p, rng.randf() < 0.5, rule.get("shadow", false))


var _sil: ShaderMaterial


## Bóng phẳng một màu (palette), không pha trộn màu sprite.
func _silhouette() -> ShaderMaterial:
	if _sil == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item; uniform vec4 tint : source_color;" \
			+ "void fragment() { COLOR = vec4(tint.rgb, step(0.5, texture(TEXTURE, UV).a) * tint.a); }"
		_sil = ShaderMaterial.new()
		_sil.shader = sh
		_sil.set_shader_parameter("tint", SHADOW)
	return _sil


func _spawn(tex: Texture2D, at: Vector2, flip: bool, shadow: bool) -> void:
	var off := Vector2(-floorf(tex.get_width() / 2.0), -tex.get_height())
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = off
	s.flip_h = flip
	s.position = at
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_props.add_child(s)
	if shadow:   # bóng = chính hình đó, dịch xuống-phải, cùng một màu tối
		var sh := s.duplicate() as Sprite2D
		sh.position = at + Vector2(8, 3)
		sh.material = _silhouette()
		_shadows.add_child(sh)
