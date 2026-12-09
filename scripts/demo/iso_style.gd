@tool
extends Node
## Style mẫu của map iso: đổi bảng màu asset (assets/demo_iso/styles/<id>, tạo bằng tools/style_demo_iso.py)
## + ánh sáng (trời, ánh môi trường, đuốc, mặt nước, glow). Trong game: phím 1-5. Thử: -- --look=N

const STYLES := [
	{"id": "moon", "name": "Đêm trăng", "sky": Color("#070b14"), "ambient": Color(0.55, 0.62, 0.85),
		"torch": Color(1.0, 0.6, 0.28), "energy": 2.2, "water": Color("#16304a"), "glint": Color("#8d9cb8"), "glow": 0.9,
		"key": Color(0.55, 0.7, 1.0), "key_e": 0.5, "key_off": Vector2(-260, -160)},
	{"id": "dusk", "name": "Hoàng hôn", "sky": Color("#140c1e"), "ambient": Color(0.9, 0.7, 0.8),
		"torch": Color(1.0, 0.55, 0.35), "energy": 1.6, "water": Color("#352650"), "glint": Color("#f2d6c0"), "glow": 0.7,
		"key": Color(1.0, 0.55, 0.35), "key_e": 0.6, "key_off": Vector2(300, -60)},
	{"id": "moss", "name": "Sương rêu", "sky": Color("#121816"), "ambient": Color(0.78, 0.84, 0.8),
		"torch": Color(1.0, 0.85, 0.5), "energy": 1.3, "water": Color("#2e4446"), "glint": Color("#cfd2c4"), "glow": 0.5,
		"key": Color(0.85, 0.95, 0.85), "key_e": 0.25, "key_off": Vector2(0, -200)},
	{"id": "dawn", "name": "Nắng sớm", "sky": Color("#2a6a86"), "ambient": Color(1.0, 0.97, 0.9),
		"torch": Color(1.0, 0.75, 0.45), "energy": 0.35, "water": Color("#3e9ab0"), "glint": Color("#fff6e4"), "glow": 0.3,
		"key": Color(1.0, 0.9, 0.6), "key_e": 0.45, "key_off": Vector2(-200, -220)},
	{"id": "grim", "name": "Grim", "sky": Color("#0c0e0f"), "ambient": Color(1.0, 0.9, 0.8),
		"torch": Color(0.55, 0.95, 0.92), "energy": 0.85, "water": Color("#1c262b"), "glint": Color("#8dcac7"), "glow": 0.8,
		"key": Color(1.0, 0.85, 0.6), "key_e": 0.25, "key_off": Vector2(-120, -140), "ground": true, "vignette": 0.6},
]
const GROUND_SHADER := preload("res://shaders/demo/iso_ground.gdshader")

@export_range(0, 4) var style := 4:
	set(v):
		style = v
		if is_inside_tree(): apply.call_deferred()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="): style = int(a.get_slice("=", 1))
	apply.call_deferred()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.pressed and not k.echo and k.keycode >= KEY_1 and k.keycode <= KEY_5:
		style = k.keycode - KEY_1


func _tex(file: String) -> Texture2D:
	var p := "res://assets/demo_iso/styles/%s/%s" % [STYLES[style].id, file]
	return load(p) if ResourceLoader.exists(p) else null


func apply() -> void:
	var root := get_parent()
	var s: Dictionary = STYLES[style]
	var ground := root.get_node_or_null(^"Ground") as TileMapLayer
	if ground:
		if s.get("ground", false):
			var gm := ShaderMaterial.new(); gm.shader = GROUND_SHADER; ground.material = gm
		else:
			ground.material = null
		var ts := ground.tile_set
		for i in ts.get_source_count():
			var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
			if src and src.texture:
				var t := _tex(src.texture.resource_path.get_file())
				if t: src.texture = t
	for n in root.find_children("*", "Sprite2D", true, false):
		var sp := n as Sprite2D
		if sp.texture and sp.texture.resource_path.contains("demo_iso"):
			var t := _tex(sp.texture.resource_path.get_file())
			if t: sp.texture = t
		var l := sp.get_node_or_null(^"Light") as PointLight2D
		if l:
			l.color = s.torch
			l.energy = s.energy
	var sky := root.get_node_or_null(^"Sky/ColorRect") as ColorRect
	if sky == null:
		for c in root.get_node(^"Sky").get_children(): sky = c as ColorRect
	if sky: sky.color = s.sky
	var dusk := root.get_node_or_null(^"Dusk") as CanvasModulate
	if dusk: dusk.color = s.ambient
	var water := root.get_node_or_null(^"Water") as TileMapLayer
	if water and water.material:
		water.material.set_shader_parameter(&"flat_col", s.water)
		water.material.set_shader_parameter(&"glint", s.glint)
	var key := root.get_node_or_null(^"Key") as PointLight2D
	if key:
		if not key.has_meta(&"home"): key.set_meta(&"home", key.position)
		key.position = key.get_meta(&"home") + s.key_off
		key.color = s.key
		key.energy = s.key_e
	var vg := root.get_node_or_null(^"Vignette/Shade") as ColorRect
	if vg and vg.material: vg.material.set_shader_parameter(&"strength", s.get("vignette", 0.3))
	var env := root.get_node_or_null(^"Env") as WorldEnvironment
	if env: env.environment.glow_intensity = s.glow
	if not Engine.is_editor_hint():
		print("style ", style, " ", s.name)
