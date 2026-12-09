extends SceneTree
## Dựng scenes/demo/iso_water_map.tscn một lần (đảo isometric + hồ giữa đảo + phản chiếu). Sau đó chỉnh tay trong editor.
const D := "res://assets/demo_iso/"
const N := 34

func own(n: Node, root: Node) -> void:
	n.owner = root
	for c in n.get_children(): own(c, root)

func _init() -> void:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = Vector2i(32, 16)
	ts.add_physics_layer()
	var ids := {}
	for n in ["grass", "sand", "water"]:
		var s := TileSetAtlasSource.new()
		s.texture = load(D + n + ".png")
		s.texture_region_size = Vector2i(32, 32)
		s.create_tile(Vector2i.ZERO)
		ids[n] = ts.add_source(s)
		if n == "water":
			var td := s.get_tile_data(Vector2i.ZERO, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(0, -8), Vector2(16, 0), Vector2(0, 8), Vector2(-16, 0)]))
	ResourceSaver.save(ts, "res://assets/demo_iso/iso_tiles.tres")
	ts = load("res://assets/demo_iso/iso_tiles.tres")

	var root := Node2D.new(); root.name = "IsoWaterMap"; root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bg := CanvasLayer.new(); bg.layer = -10; bg.name = "Sky"; root.add_child(bg)
	var sky := ColorRect.new(); sky.color = Color(0.06, 0.12, 0.22); sky.set_anchors_preset(Control.PRESET_FULL_RECT); bg.add_child(sky)
	var water := TileMapLayer.new(); water.name = "Water"; water.tile_set = ts
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/demo/iso_water.gdshader"); water.material = wm
	water.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	root.add_child(water)
	var ground := TileMapLayer.new(); ground.name = "Ground"; ground.tile_set = ts; root.add_child(ground)
	var c := Vector2(N / 2.0, N / 2.0)
	var lake := {}
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5, y + 0.5) - c
			var a := d.angle()
			var isle := 14.0 + 1.2 * sin(3.0 * a + 1.0) + 0.7 * sin(5.0 * a)
			var lk := 4.6 + 0.8 * sin(2.0 * a + 2.2) + 0.4 * sin(3.0 * a)
			var r := d.length()
			var cell := Vector2i(x, y)
			if r > isle or r < lk:
				water.set_cell(cell, ids["water"], Vector2i.ZERO)
				if r < lk: lake[cell] = true
			elif r < lk + 1.6 or r > isle - 1.3:
				ground.set_cell(cell, ids["sand"], Vector2i.ZERO)
			else:
				ground.set_cell(cell, ids["grass"], Vector2i.ZERO)
	water.add_to_group(&"reflection_clip", true)

	var world := Node2D.new(); world.name = "World"; world.y_sort_enabled = true; root.add_child(world)
	var refl: Script = load("res://scripts/demo/reflect.gd")
	var place := func(tex: String, cell: Vector2, nm: String) -> Sprite2D:
		var s := Sprite2D.new(); s.name = nm
		s.texture = load(D + tex + ".png")
		var bb: Rect2i = s.texture.get_image().get_used_rect()
		s.offset = Vector2(0, -(bb.position.y + bb.size.y) + s.texture.get_height() / 2.0)
		s.position = ground.map_to_local(Vector2i(cell))
		world.add_child(s)
		var r := Node2D.new(); r.name = "Reflect"; r.set_script(refl); s.add_child(r)
		return s
	# bờ hồ: vòng cây + đá + đuốc; rải thêm cây trên đảo
	var shore := [["oak", -2.0], ["pine", -1.4], ["rock", -1.0], ["oak", -0.6], ["torch", -0.25], ["pine", 0.2], ["rock", 0.6], ["oak", 1.0], ["torch", 1.5], ["pine", 2.0], ["oak", 2.5], ["torch", 3.0]]
	var k := 0
	var torches := []
	for it in shore:
		var a: float = it[1]
		var rr := 4.6 + 0.8 * sin(2.0 * a + 2.2) + 0.4 * sin(3.0 * a) + 1.4
		var s: Sprite2D = place.call(it[0], c + Vector2(cos(a), sin(a)) * rr, "%s%d" % [it[0].capitalize(), k])
		k += 1
		if it[0] == "torch": torches.append(s)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 26:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(8.0, 12.0)
		place.call(["oak", "pine", "pine", "rock"][i % 4], c + Vector2(cos(a), sin(a)) * rr, "Tree%d" % i)
	var lt := GradientTexture2D.new(); var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); lt.gradient = g
	lt.width = 160; lt.height = 160; lt.fill = GradientTexture2D.FILL_RADIAL; lt.fill_from = Vector2(0.5, 0.5); lt.fill_to = Vector2(0.5, 0.0)
	var glow_tex := PlaceholderTexture2D.new(); glow_tex.size = Vector2(12, 56)
	var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/demo/lamp_glow.gdshader")
	for t in torches:
		var l := PointLight2D.new(); l.name = "Light"; l.position = Vector2(0, -30); l.color = Color(1, 0.72, 0.4); l.energy = 1.3; l.texture = lt; t.add_child(l)
		var gl := Sprite2D.new(); gl.name = "Glow" + t.name; gl.texture = glow_tex; gl.material = gm; gl.centered = false
		gl.position = t.position + Vector2(-6, 14); water.add_child(gl)
	var pl := CharacterBody2D.new(); pl.name = "Player"; pl.set_script(load("res://scripts/demo/top_player.gd"))
	pl.position = ground.map_to_local(Vector2i(c + Vector2(0, -8)))
	world.add_child(pl)
	var sp := Sprite2D.new(); sp.name = "Sprite"; sp.texture = load("res://assets/characters/chef/chef_south.png"); sp.hframes = 8; sp.vframes = 7; sp.offset = Vector2(0, -20); pl.add_child(sp)
	var r2 := Node2D.new(); r2.name = "Reflect"; r2.set_script(refl); sp.add_child(r2)
	var cs := CollisionShape2D.new(); cs.name = "Feet"; var circ := CircleShape2D.new(); circ.radius = 4.0; cs.shape = circ; pl.add_child(cs)
	var cam := Camera2D.new(); cam.name = "Camera"; cam.zoom = Vector2(3, 3); cam.position_smoothing_enabled = true; pl.add_child(cam)
	var dusk := CanvasModulate.new(); dusk.name = "Dusk"; dusk.color = Color(0.78, 0.8, 0.95); root.add_child(dusk)
	own(root, root)
	var ps := PackedScene.new(); ps.pack(root)
	print(ResourceSaver.save(ps, "res://scenes/demo/iso_water_map.tscn"))
	quit()
