class_name IsoRoom
extends RefCounted
## Phòng thử isometric (cờ --iso): camera xoay 45° nhìn chéo 30° (iso 2:1), sàn bùn rêu Grim,
## ánh sáng tối trầm + đèn xanh ngọc + ánh ấm, tối dần ra rìa. Người chơi đi theo hướng màn hình.

const YAW := deg_to_rad(45.0)
const PITCH := deg_to_rad(30.0)
const CAM_DIST := 30.0
## Hướng nhập liệu xoay theo camera (Player đọc).
static var active := false
## Khu đang dựng (-- --glade=bia_rung); rỗng = phòng thử 4 lối
static var glade := ""
## Chặn vô hình ở khe ra phía bắc (khu mở khe khi dọn xong)
static var exit_blocker: Node3D
static var exit_lights: Array[OmniLight3D] = []
## Ba khúc gỗ đổ của Bìa Rừng (docs/region1_plan.png), toạ độ sân x / z (m): [x0, z0, x1, z1]
const BIA_RUNG_LOGS := [[-12.0, -4.0, -4.0, -3.0], [4.0, -4.0, 12.0, -3.0], [-5.0, 4.0, 5.0, 5.0]]


## Góc nhìn isometric cho cả game (làng + chuyến đi). -- --topdown để quay về góc nhìn cũ.
static func enabled() -> bool:
	return not "--topdown" in OS.get_cmdline_user_args()


## Chỉ đổi camera sang isometric (xoay 45 độ, nghiêng 30 độ), giữ nguyên cảnh và giới hạn camera của cảnh.
static func apply_camera(root: Node3D) -> void:
	active = true
	var rig := root.get_node_or_null(^"CameraRig")
	if rig == null:
		return
	rig.rotation.y = YAW
	var cam: Camera3D = rig.get_node(^"Camera3D")
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -PITCH), Vector3(0, sin(PITCH), cos(PITCH)) * CAM_DIST)
	rig.set(&"_base_cam_pos", cam.position)


static func apply(root: Node3D) -> void:
	active = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--glade="):
			glade = a.trim_prefix("--glade=")
	var rig := root.get_node_or_null(^"CameraRig")
	if rig:
		rig.rotation.y = YAW
		var cam: Camera3D = rig.get_node(^"Camera3D")
		cam.transform = Transform3D(Basis(Vector3.RIGHT, -PITCH), Vector3(0, sin(PITCH), cos(PITCH)) * CAM_DIST)
		cam.size = 13.0
		rig.set(&"_base_cam_pos", cam.position)
		rig.set(&"bounds", Rect2(-(HALF.x - 6.0), -(HALF.y - 4.0), (HALF.x - 6.0) * 2.0, (HALF.y - 4.0) * 2.0))
	var floor_mi := root.get_node_or_null(^"Floor") as MeshInstance3D
	if floor_mi:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/grim_floor.gdshader")
		m.set_shader_parameter(&"zones", true)
		m.set_shader_parameter(&"room_half", HALF)
		m.set_shader_parameter(&"plaza_r", 4.5)
		for ga in OS.get_cmdline_user_args():
			if ga == "--glade=bia_rung":   # chỉ có lối nam - bắc; sân giữa vừa lọt giữa các khúc gỗ
				m.set_shader_parameter(&"cross_ew", false)
				m.set_shader_parameter(&"plaza_r", 2.6)
		floor_mi.material_override = m
		var pm := PlaneMesh.new()
		pm.size = HALF * 2.0 + Vector2(16, 16)
		floor_mi.mesh = pm
	for old in [^"Walls", ^"Rubble"]:   # vòng tảng đá + đá vụn rải sẵn của sân cũ: bỏ, bố cục mới tự đặt
		var n := root.get_node_or_null(old)
		if n:
			n.free()
	var hm := root.get_node_or_null(^"Horde")
	if hm and hm.has_method(&"set_arena_half"):
		hm.call(&"set_arena_half", HALF - Vector2(0.4, 0.4))
	if glade == "bia_rung":
		_build_bia_rung(root)
		var g: Node = load("res://scripts/horde/glade.gd").new()
		g.name = "Glade"
		root.add_child(g)
	else:
		_build_layout(root)
	# quái nhận cùng ánh sáng với cảnh (mặc định vẽ phẳng, phát sáng -> lệch tông với sàn tối)
	var horde := root.get_node_or_null(^"Horde")
	if horde:
		for mmi in horde.find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
			if mm and mm.mesh and mm.mesh.surface_get_material(0) is ShaderMaterial:
				(mm.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"lit_amount", LIT)
	var dn := root.get_node_or_null(^"DayNight")
	if dn:
		dn.process_mode = Node.PROCESS_MODE_DISABLED
	var sun := root.get_node_or_null(^"MoonLight") as DirectionalLight3D
	if sun:
		sun.light_color = Color(0.62, 0.72, 1.0)   # trăng lạnh, tương phản với đuốc ấm
		sun.light_energy = 0.7
	var we := root.get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		var e := we.environment.duplicate() as Environment
		e.background_color = Color(0.03, 0.035, 0.04)
		e.ambient_light_color = Color(0.62, 0.66, 0.7)
		e.ambient_light_energy = 0.6
		e.glow_enabled = true
		e.glow_intensity = 0.6
		e.glow_hdr_threshold = 0.95
		we.environment = e
	# tối dần ra rìa màn hình theo bậc
	var cl := CanvasLayer.new()
	cl.layer = 1
	root.add_child(cl)
	var vg := ColorRect.new()
	vg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shaders/demo/vignette.gdshader")
	vm.set_shader_parameter(&"strength", 0.55)
	vg.material = vm
	cl.add_child(vg)


# ------------------------------------------------------------------ bố cục (docs/iso_room_plan.png)
## Nửa kích thước lòng phòng (m). Cửa rộng 4 m giữa mỗi tường.
const HALF := Vector2(16.0, 11.0)   # 32 x 22 m: đủ chỗ chạy vờn cả bầy
const DOOR_HALF := 2.0
const T := 0.8                  # độ dày tường
## Tường xa camera (Bắc -z, Tây -x) cao; tường gần camera (Nam +z, Đông +x) thấp để không che vùng đánh.
const TALL := 1.3
const LOW := 0.35
const PX := 0.036
## Phần ánh sáng cảnh quái nhận (0 = phẳng, 1 = như sàn)
const LIT := 0.8
const BANK_SHADER := preload("res://shaders/grim_bank.gdshader")


static func _build_layout(root: Node3D) -> void:
	# Bãi trống giữa rừng (ngoài trời, thời bộ lạc): bờ đất bao quanh, 4 lối mòn ra rừng ở giữa mỗi cạnh.
	var lay := Node3D.new()
	lay.name = "IsoLayout"
	root.add_child(lay)
	var bm := ShaderMaterial.new()
	bm.shader = BANK_SHADER
	var hx := HALF.x + T * 0.5
	var hz := HALF.y + T * 0.5
	var lx := HALF.x + T
	# bờ đất: phía xa camera (Bắc, Tây) cao; phía gần (Nam, Đông) thấp + hàng bụi
	for side in [-1, 1]:
		var h := TALL if side < 0 else LOW
		for s2 in [-1, 1]:
			var len := lx - DOOR_HALF
			_box(lay, bm, Vector3(s2 * (DOOR_HALF + len * 0.5), h * 0.5, side * hz), Vector3(len, h, T))
			_box(lay, bm, Vector3(side * hx, h * 0.5, s2 * (DOOR_HALF + (HALF.y - DOOR_HALF) * 0.5)), Vector3(T, h, HALF.y - DOOR_HALF))
		_box(lay, null, Vector3(0, 0.5, side * (hz + 0.2)), Vector3(DOOR_HALF * 2.0, 1.0, T))   # lối ra: chặn vô hình (bãi thử chưa có khu kế)
		_box(lay, null, Vector3(side * (hx + 0.2), 0.5, 0), Vector3(T, 1.0, DOOR_HALF * 2.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# hàng bụi trên bờ thấp (Nam, Đông): cách đều, lệch nhẹ cho tự nhiên
	var hedge := ["res://assets/demo_iso/styles/grim/bush.png", "res://assets/iso_room/fern.png", "res://assets/demo_iso/styles/grim/bush.png"]
	var x := -HALF.x
	while x < HALF.x:
		if absf(x) > DOOR_HALF + 0.3:
			_sprite(lay, hedge[rng.randi() % hedge.size()], Vector2(x, hz + rng.randf_range(-0.15, 0.15)), rng.randf() < 0.5)
		x += rng.randf_range(0.8, 1.1)
	var z := -HALF.y
	while z < HALF.y:
		if absf(z) > DOOR_HALF + 0.3:
			_sprite(lay, hedge[rng.randi() % hedge.size()], Vector2(hx + rng.randf_range(-0.15, 0.15), z), rng.randf() < 0.5)
		z += rng.randf_range(0.8, 1.1)
	# 4 góc: bụi rậm, không đi vào được (người và quái không kẹt góc)
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			_box(lay, null, Vector3(cx * (HALF.x - 1.0), 0.5, cz * (HALF.y - 1.0)), Vector3(2.0, 1.0, 2.0))
			for k in 4:
				var o := Vector2(cx * (HALF.x - 0.5 - (k % 2) * 1.0), cz * (HALF.y - 0.5 - (k / 2) * 1.0))
				_sprite(lay, "res://assets/demo_iso/styles/grim/bush_berry.png" if k == 3 else "res://assets/demo_iso/styles/grim/bush.png", o, k % 2 == 1)
	# 4 cây cổ thụ ở 4 góc phần tư, ngoài lối mòn: che chắn, chia bầy, vòng chạy (trùng cột va chạm của bầy quái)
	var horde := root.get_node_or_null(^"Horde")
	var pils: Array = horde.get(&"pillars") if horde else []
	if pils.is_empty():
		pils = [Vector3(-8.0, 0.6, -5.0), Vector3(8.0, 0.6, -5.0), Vector3(-8.0, 0.6, 5.0), Vector3(8.0, 0.6, 5.0)]
	for pv in pils:
		var p := Vector2(pv.x, pv.z)
		_sprite(lay, "res://assets/demo_iso/styles/grim/oak.png", p)
		_cyl(lay, p, pv.y if pv.y > 0.0 else 0.6)
	# đuốc bộ lạc hai bên mỗi lối mòn: dẫn mắt tới lối ra
	var torches: Array[Vector2] = []
	for sx in [-1, 1]:
		torches.append(Vector2(sx * (DOOR_HALF + 0.6), -HALF.y + 0.4))
		torches.append(Vector2(sx * (DOOR_HALF + 0.6), HALF.y - 0.4))
		torches.append(Vector2(-HALF.x + 0.4, sx * (DOOR_HALF + 0.6)))
		torches.append(Vector2(HALF.x - 0.4, sx * (DOOR_HALF + 0.6)))
	for p in torches:
		_sprite(lay, "res://assets/demo_iso/styles/grim/torch.png", p)
		_light(lay, Vector3(p.x, 1.3, p.y), Color(1.0, 0.62, 0.3), 1.5, 4.2)
	# khúc gỗ, gốc cây cạnh lối mòn như người đốn để lại
	for p in [Vector2(-4.0, -HALF.y + 0.8), Vector2(6.8, -HALF.y + 0.9), Vector2(-HALF.x + 0.8, 4.4), Vector2(8.6, HALF.y - 0.9)]:
		_sprite(lay, "res://assets/demo_iso/styles/grim/log.png", p, rng.randf() < 0.5)
	# rừng dày ngoài bờ, chừa trống trước lối mòn
	var trees := ["res://assets/demo_iso/styles/grim/pine.png", "res://assets/demo_iso/styles/grim/pine.png",
		"res://assets/demo_iso/styles/grim/oak.png", "res://assets/iso_room/dead_tree.png", "res://assets/iso_room/fern.png"]
	for i in 220:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a))
		var k := minf((HALF.x + 1.4) / maxf(absf(p.x), 0.001), (HALF.y + 1.4) / maxf(absf(p.y), 0.001))
		p = p * k + p.normalized() * rng.randf_range(0.0, 3.5)
		if absf(p.x) < DOOR_HALF + 0.6 or absf(p.y) < DOOR_HALF + 0.6:
			continue
		_sprite(lay, trees[rng.randi() % trees.size()], p, rng.randf() < 0.5)


# ------------------------------------------------------------------ Khu 1 Bìa Rừng (docs/region1_plan.png)
## Bãi rừng thưa có 3 khúc gỗ đổ chặn húc. Chỉ 1 lối vào (nam) và 1 khe ra (bắc, mở khi dọn xong khu).
## Hai cạnh đông / tây là bờ đất liền, không có lối: người chơi đọc ngay đường đi là nam -> bắc.
static func _build_bia_rung(root: Node3D) -> void:
	var lay := Node3D.new()
	lay.name = "IsoLayout"
	root.add_child(lay)
	var bm := ShaderMaterial.new()
	bm.shader = BANK_SHADER
	var hx := HALF.x + T * 0.5
	var hz := HALF.y + T * 0.5
	var lx := HALF.x + T
	for side in [-1, 1]:
		var h := TALL if side < 0 else LOW
		for s2 in [-1, 1]:   # bắc / nam: bờ đất chừa khe 4 m ở giữa
			var len := lx - DOOR_HALF
			_box(lay, bm, Vector3(s2 * (DOOR_HALF + len * 0.5), h * 0.5, side * hz), Vector3(len, h, T))
		_box(lay, bm, Vector3(side * hx, h * 0.5, 0), Vector3(T, h, HALF.y * 2.0))   # tây / đông: liền
	_box(lay, null, Vector3(0, 0.5, hz + 0.2), Vector3(DOOR_HALF * 2.0, 1.0, T))   # lối vào: đã đi qua, không quay lại
	exit_blocker = _box(lay, null, Vector3(0, 0.5, -(hz + 0.2)), Vector3(DOOR_HALF * 2.0, 1.0, T))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# hàng bụi trên bờ thấp (nam, đông)
	var hedge := ["res://assets/demo_iso/styles/grim/bush.png", "res://assets/iso_room/fern.png", "res://assets/demo_iso/styles/grim/bush.png"]
	var x := -HALF.x
	while x < HALF.x:
		if absf(x) > DOOR_HALF + 0.3:
			_sprite(lay, hedge[rng.randi() % hedge.size()], Vector2(x, hz + rng.randf_range(-0.15, 0.15)), rng.randf() < 0.5)
		x += rng.randf_range(0.8, 1.1)
	var z := -HALF.y
	while z < HALF.y:
		_sprite(lay, hedge[rng.randi() % hedge.size()], Vector2(hx + rng.randf_range(-0.15, 0.15), z), rng.randf() < 0.5)
		z += rng.randf_range(0.8, 1.1)
	# 4 góc: bụi rậm
	for cx in [-1, 1]:
		for cz in [-1, 1]:
			_box(lay, null, Vector3(cx * (HALF.x - 1.0), 0.5, cz * (HALF.y - 1.0)), Vector3(2.0, 1.0, 2.0))
			for k in 4:
				var o := Vector2(cx * (HALF.x - 0.5 - (k % 2) * 1.0), cz * (HALF.y - 0.5 - (k / 2) * 1.0))
				_sprite(lay, "res://assets/demo_iso/styles/grim/bush_berry.png" if k == 3 else "res://assets/demo_iso/styles/grim/bush.png", o, k % 2 == 1)
	# 3 khúc gỗ đổ: va chạm cho người chơi + vật cản chữ nhật cho bầy quái (húc vào thì choáng)
	var horde := root.get_node_or_null(^"Horde")
	var rects: Array[Rect2] = []
	for lg in BIA_RUNG_LOGS:
		var rc := Rect2(lg[0], lg[1], lg[2] - lg[0], lg[3] - lg[1])
		rects.append(rc)
		var c := rc.get_center()
		_box(lay, null, Vector3(c.x, 0.5, c.y), Vector3(rc.size.x, 1.0, rc.size.y))
		var lx2: float = rc.position.x + 0.45
		while lx2 < rc.end.x - 0.3:   # hàng khúc gỗ chồng mí, lệch nhẹ: một thân cây đổ dài
			_sprite(lay, "res://assets/demo_iso/styles/grim/log.png", Vector2(lx2, c.y + rng.randf_range(-0.08, 0.08)), rng.randf() < 0.5)
			lx2 += 0.75
	if horde:
		horde.set(&"pillars", [] as Array[Vector3])
		horde.set(&"rects", rects)
	# đuốc hai bên lối vào và khe ra; đuốc khe ra mờ, sáng bừng khi khe mở
	exit_lights.clear()
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var p := Vector2(sx * (DOOR_HALF + 0.6), sz * (HALF.y - 0.4))
			_sprite(lay, "res://assets/demo_iso/styles/grim/torch.png", p)
			var l := _light(lay, Vector3(p.x, 1.3, p.y), Color(1.0, 0.62, 0.3), 1.5 if sz > 0 else 0.4, 4.2)
			if sz < 0:
				exit_lights.append(l)
	# biển báo điểm kế cạnh khe ra (cọc gỗ)
	_sprite(lay, "res://assets/demo_iso/styles/grim/log.png", Vector2(DOOR_HALF + 1.5, -HALF.y + 0.9))
	# rừng dày ngoài bờ, chỉ chừa trống trước lối vào và khe ra
	var trees := ["res://assets/demo_iso/styles/grim/pine.png", "res://assets/demo_iso/styles/grim/pine.png",
		"res://assets/demo_iso/styles/grim/oak.png", "res://assets/iso_room/dead_tree.png", "res://assets/iso_room/fern.png"]
	for i in 240:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a))
		var k := minf((HALF.x + 1.4) / maxf(absf(p.x), 0.001), (HALF.y + 1.4) / maxf(absf(p.y), 0.001))
		p = p * k + p.normalized() * rng.randf_range(0.0, 3.5)
		if absf(p.x) < DOOR_HALF + 0.6 and absf(p.y) > HALF.y:
			continue
		_sprite(lay, trees[rng.randi() % trees.size()], p, rng.randf() < 0.5)


## Mở khe ra phía bắc: bỏ chặn vô hình, đuốc sáng bừng.
static func open_exit() -> void:
	if is_instance_valid(exit_blocker):
		exit_blocker.queue_free()
	for l in exit_lights:
		if is_instance_valid(l):
			l.light_energy = 2.4
			l.omni_range = 5.5


static func _box(parent: Node3D, mat: Material, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	if mat:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()   # cạnh 1, phóng theo size (shader bờ đất đọc chiều cao từ scale)
		mi.scale = size
		mi.material_override = mat
		body.add_child(mi)
	return body


static func _cyl(parent: Node3D, p: Vector2, r: float) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = Vector3(p.x, 1.0, p.y)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 2.0
	cs.shape = sh
	body.add_child(cs)


static func _sprite(parent: Node3D, path: String, p: Vector2, flip := false) -> void:
	var tex: Texture2D = load(path)
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = PX
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.flip_h = flip
	s.offset = Vector2(0, tex.get_height() * 0.5 - 3)   # chân hình chạm đất
	parent.add_child(s)
	s.position = Vector3(snappedf(p.x, PX), 0.0, snappedf(p.y, PX))


static func _light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	parent.add_child(l)
	l.position = pos
	return l


## Hướng nhập liệu (màn hình) -> hướng thế giới.
static func input_to_world(dir: Vector3) -> Vector3:
	return dir.rotated(Vector3.UP, YAW) if active else dir
