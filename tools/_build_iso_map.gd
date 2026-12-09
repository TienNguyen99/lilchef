extends SceneTree
## Dựng scenes/demo/iso_water_map.tscn một lần (đảo isometric + hồ giữa đảo + phản chiếu). Sau đó chỉnh tay trong editor.
const D := "res://assets/demo_iso/"
const N := 34

func own(n: Node, root: Node) -> void:
	n.owner = root
	for c in n.get_children(): own(c, root)

func lake_r(a: float) -> float:
	return 4.6 + 0.8 * sin(2.0 * a + 2.2) + 0.4 * sin(3.0 * a)

func _init() -> void:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = Vector2i(32, 16)
	ts.add_physics_layer()
	var ids := {}
	for n in ["grass", "sand", "water", "grass_flowers", "grass_short", "sand_low"]:
		var s := TileSetAtlasSource.new()
		s.texture = load(D + n + ".png")
		s.texture_region_size = Vector2i(32, 32)
		s.create_tile(Vector2i.ZERO)
		ids[n] = ts.add_source(s)
		if n == "sand_low":   # cát ướt: dùng lại tile cát, hạ thấp 4 px và tối đi
			s.texture = load(D + "sand.png")
			var tl := s.get_tile_data(Vector2i.ZERO, 0)
			tl.texture_origin = Vector2i(0, -4)
			tl.modulate = Color(0.86, 0.8, 0.78)
		if n == "water":
			var td := s.get_tile_data(Vector2i.ZERO, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(0, -8), Vector2(16, 0), Vector2(0, 8), Vector2(-16, 0)]))
	ResourceSaver.save(ts, "res://assets/demo_iso/iso_tiles.tres")
	ts = load("res://assets/demo_iso/iso_tiles.tres")

	var root := Node2D.new(); root.name = "IsoWaterMap"; root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bg := CanvasLayer.new(); bg.layer = -10; bg.name = "Sky"; root.add_child(bg)
	var sky := ColorRect.new(); sky.color = Color(0.04, 0.045, 0.06); sky.set_anchors_preset(Control.PRESET_FULL_RECT); bg.add_child(sky)
	var water := TileMapLayer.new(); water.name = "Water"; water.tile_set = ts
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/demo/iso_water.gdshader"); water.material = wm
	water.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	root.add_child(water)
	var ground := TileMapLayer.new(); ground.name = "Ground"; ground.tile_set = ts; root.add_child(ground)
	var c := Vector2(N / 2.0, N / 2.0)
	var noise := FastNoiseLite.new(); noise.seed = 4; noise.frequency = 0.12
	var lake := {}
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5, y + 0.5) - c
			var a := d.angle()
			var isle := 14.0 + 1.2 * sin(3.0 * a + 1.0) + 0.7 * sin(5.0 * a) + noise.get_noise_2d(x * 3, y * 3) * 1.2
			var lk := lake_r(a) + noise.get_noise_2d(x * 5 + 50, y * 5) * 0.8
			var r := d.length()
			var cell := Vector2i(x, y)
			if r > isle or r < lk:
				water.set_cell(cell, ids["water"], Vector2i.ZERO)
				if r < lk: lake[cell] = true
			elif r < lk + 1.0 or r > isle - 0.8:
				ground.set_cell(cell, ids["sand_low"], Vector2i.ZERO)      # bãi cát ướt thấp sát nước
			elif r < lk + 2.0 or r > isle - 1.8:
				ground.set_cell(cell, ids["sand"], Vector2i.ZERO)
			else:
				var n := noise.get_noise_2d(x * 7 + 99, y * 7)
				var g := "grass_flowers" if n > 0.35 else ("grass_short" if n < -0.15 else "grass")
				ground.set_cell(cell, ids[g], Vector2i.ZERO)
	water.add_to_group(&"reflection_clip", true)

	var floating := Node2D.new(); floating.name = "Floating"; root.add_child(floating)
	var lrng := RandomNumberGenerator.new(); lrng.seed = 3
	var lk_cells := lake.keys()
	for i in 30:
		var lc: Vector2i = lk_cells[lrng.randi() % lk_cells.size()]
		var inner := true
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
			if not lake.has(lc + o): inner = false
		if not inner or floating.get_child_count() >= 6: continue
		var lp := Sprite2D.new(); lp.name = "Lily%d" % i; lp.texture = load(D + "lily.png")
		lp.position = water.map_to_local(lc) + Vector2(lrng.randi_range(-6, 6), 4 + lrng.randi_range(-2, 2)); lp.flip_h = lrng.randf() < 0.5
		floating.add_child(lp)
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
	var shore := [["oak", -2.9], ["torch", -2.36], ["pine", -1.9], ["rock", -1.5], ["oak", -1.0], ["pine", -0.4], ["torch", 0.5], ["oak", 1.2], ["pine", 2.0], ["oak", 2.6], ["torch", -3.0]]
	var k := 0
	var torches := []
	for it in shore:
		var a: float = it[1]
		var s: Sprite2D = place.call(it[0], c + Vector2(cos(a), sin(a)) * (lake_r(a) + 2.4), "%s%d" % [it[0].capitalize(), k])
		k += 1
		if it[0] == "torch": torches.append(s)
	var edge := []
	for lc in lake.keys():
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if ground.get_cell_source_id(lc + o) != -1:
				edge.append(lc); break
	edge.sort_custom(func(p, q): return (Vector2(p) - c).angle() < (Vector2(q) - c).angle())
	for i in range(0, edge.size(), maxi(1, edge.size() / 6)):
		var rs: Sprite2D = place.call("reeds", Vector2(edge[i]) + Vector2(0.5, 0.5), "Reeds%d" % i)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for i in 26:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(8.5, 11.5)
		place.call(["oak", "pine", "pine", "rock"][i % 4], c + Vector2(cos(a), sin(a)) * rr, "Tree%d" % i)
	# lớp rác nền: bụi, sỏi, hoa dại, khúc gỗ rải dày trên đất liền (không đè lên nước)
	var crng := RandomNumberGenerator.new(); crng.seed = 21
	var clutter := ["bush", "bush", "bush_berry", "pebble", "flowers", "flowers", "log"]
	var placed := 0
	for i in 600:
		if placed >= 90: break
		var cc := Vector2i(crng.randi_range(0, N - 1), crng.randi_range(0, N - 1))
		var gid := ground.get_cell_source_id(cc)
		if gid == -1 or gid == ids["sand_low"]: continue
		var nm: String = clutter[crng.randi() % clutter.size()]
		var cs2: Sprite2D = place.call(nm, Vector2(cc) + Vector2(crng.randf(), crng.randf()), "Clutter%d" % placed)
		cs2.flip_h = crng.randf() < 0.5
		if Vector2(cc).distance_to(c) > lake_r(0.0) + 3.5: cs2.get_node("Reflect").free()
		placed += 1
	var lt := GradientTexture2D.new(); var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.55, 0.8]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT   # quầng sáng thành 3 vành rõ, hợp pixel
	lt.gradient = g
	lt.width = 160; lt.height = 160; lt.fill = GradientTexture2D.FILL_RADIAL; lt.fill_from = Vector2(0.5, 0.5); lt.fill_to = Vector2(0.5, 0.0)
	var glow_tex := PlaceholderTexture2D.new(); glow_tex.size = Vector2(12, 56)
	var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/demo/lamp_glow.gdshader")
	for t in torches:
		var l := PointLight2D.new(); l.name = "Light"; l.position = Vector2(0, -30); l.color = Color(1, 0.62, 0.3); l.energy = 1.4; l.texture_scale = 1.6; l.texture = lt; t.add_child(l)
		var gl := Sprite2D.new(); gl.name = "Glow" + t.name; gl.texture = glow_tex; gl.material = gm; gl.centered = false
		gl.position = t.position + Vector2(-6, 10); water.add_child(gl)
	var pl := CharacterBody2D.new(); pl.name = "Player"; pl.set_script(load("res://scripts/demo/iso_player.gd"))
	pl.position = ground.map_to_local(Vector2i(c + Vector2(0, -8)))
	world.add_child(pl)
	var sp := Sprite2D.new(); sp.name = "Sprite"; sp.texture = load(D + "chef_iso.png"); sp.hframes = 9; sp.vframes = 8; sp.frame = 18; sp.offset = Vector2(0, -19); pl.add_child(sp)
	var r2 := Node2D.new(); r2.name = "Reflect"; r2.set_script(refl); sp.add_child(r2)
	var cs := CollisionShape2D.new(); cs.name = "Feet"; var circ := CircleShape2D.new(); circ.radius = 4.0; cs.shape = circ; pl.add_child(cs)
	var cam := Camera2D.new(); cam.name = "Camera"; cam.zoom = Vector2(3, 3); cam.position_smoothing_enabled = true; pl.add_child(cam)
	var dusk := CanvasModulate.new(); dusk.name = "Dusk"; dusk.color = Color(0.62, 0.64, 0.74); root.add_child(dusk)
	var env := WorldEnvironment.new(); env.name = "Env"
	var e := Environment.new(); e.background_mode = Environment.BG_CANVAS
	e.glow_enabled = true; e.glow_intensity = 0.8; e.glow_bloom = 0.0; e.glow_hdr_threshold = 0.9; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.environment = e; root.add_child(env)
	var key := PointLight2D.new(); key.name = "Key"; key.texture = lt; key.texture_scale = 9.0; key.energy = 0.0
	key.position = ground.map_to_local(Vector2i(c)); root.add_child(key)
	var vg_layer := CanvasLayer.new(); vg_layer.name = "Vignette"; vg_layer.layer = 50; root.add_child(vg_layer)
	var vg := ColorRect.new(); vg.name = "Shade"; vg.set_anchors_preset(Control.PRESET_FULL_RECT); vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/demo/vignette.gdshader"); vg.material = vm; vg_layer.add_child(vg)
	var stl := Node.new(); stl.name = "Style"; stl.set_script(load("res://scripts/demo/iso_style.gd")); root.add_child(stl)
	own(root, root)
	var ps := PackedScene.new(); ps.pack(root)
	print(ResourceSaver.save(ps, "res://scenes/demo/iso_water_map.tscn"))
	quit()
