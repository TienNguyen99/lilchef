class_name IsoRoom
extends RefCounted
## Phòng thử isometric (cờ --iso): camera xoay 45° nhìn chéo 30° (iso 2:1), sàn bùn rêu Grim,
## ánh sáng tối trầm + đèn xanh ngọc + ánh ấm, tối dần ra rìa. Người chơi đi theo hướng màn hình.

const YAW := deg_to_rad(45.0)
const PITCH := deg_to_rad(30.0)
const CAM_DIST := 30.0
## Hướng nhập liệu xoay theo camera (Player đọc).
static var active := false


static func apply(root: Node3D) -> void:
	active = true
	var rig := root.get_node_or_null(^"CameraRig")
	if rig:
		rig.rotation.y = YAW
		var cam: Camera3D = rig.get_node(^"Camera3D")
		cam.transform = Transform3D(Basis(Vector3.RIGHT, -PITCH), Vector3(0, sin(PITCH), cos(PITCH)) * CAM_DIST)
		cam.size = 13.0
		rig.set(&"_base_cam_pos", cam.position)
		rig.set(&"bounds", Rect2(-7.5, -5.0, 15.0, 10.0))
	var floor_mi := root.get_node_or_null(^"Floor") as MeshInstance3D
	if floor_mi:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/grim_floor.gdshader")
		floor_mi.material_override = m
	var dn := root.get_node_or_null(^"DayNight")
	if dn:
		dn.process_mode = Node.PROCESS_MODE_DISABLED
	var sun := root.get_node_or_null(^"MoonLight") as DirectionalLight3D
	if sun:
		sun.light_color = Color(1.0, 0.86, 0.66)
		sun.light_energy = 0.55
	var we := root.get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		var e := we.environment.duplicate() as Environment
		e.background_color = Color(0.03, 0.035, 0.04)
		e.ambient_light_color = Color(0.7, 0.72, 0.68)
		e.ambient_light_energy = 0.55
		e.glow_enabled = true
		e.glow_intensity = 0.6
		e.glow_hdr_threshold = 0.95
		we.environment = e
	# đèn xanh ngọc ở hai góc + một quầng ấm giữa phòng
	for p in [Vector3(-6.5, 1.6, -3.5), Vector3(6.0, 1.6, 3.8)]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.95, 0.9)
		l.light_energy = 2.2
		l.omni_range = 5.5
		l.omni_attenuation = 1.6
		root.add_child(l)
		l.position = p
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.7, 0.4)
	warm.light_energy = 0.8
	warm.omni_range = 7.0
	root.add_child(warm)
	warm.position = Vector3(0.5, 2.5, 0.0)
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


## Hướng nhập liệu (màn hình) -> hướng thế giới.
static func input_to_world(dir: Vector3) -> Vector3:
	return dir.rotated(Vector3.UP, YAW) if active else dir
