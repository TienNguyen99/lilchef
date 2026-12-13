extends Node3D
## Scene thử LayerFillIso: camera ortho iso (yaw 45°, như hướng nắng nướng sẵn của VoxelStack), nắng có bóng.
## "-- --shot=<png>" chụp rồi thoát; "--stroke" tự tô một nét nước; "--mid" chụp lúc chưa thả chuột.

@onready var fill: LayerFillIso = $LayerFillIso


func _ready() -> void:
	var center := Vector3(fill.map_size.x, 0, fill.map_size.y) * LayerFillIso.TEXEL * 0.5
	var cam: Camera3D = $Camera3D
	var b := Basis.from_euler(Vector3(deg_to_rad(-35.0), deg_to_rad(45.0), 0.0))
	cam.transform = Transform3D(b, center + b * Vector3(0, 0, 30))
	var sun: DirectionalLight3D = $Sun
	sun.transform = Transform3D.IDENTITY.looking_at(Vector3(0.55, -1.1, -0.85), Vector3.UP)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shot="):
			await _shot(a.trim_prefix("--shot="), args)


func _shot(path: String, args: PackedStringArray) -> void:
	for i in 12:
		await get_tree().process_frame
	if "--stroke" in args:
		var m := fill.mask()
		m.brush = FillMask.Brush.WATER
		m.brush_radius = 10
		var pts: Array[Vector2] = []
		for i in 40:
			pts.append(Vector2(260 + i * 3.0, 60 + sin(i * 0.25) * 15.0))
		m.begin_stroke(pts[0], false)
		for p in pts:
			m.continue_stroke(p)
			await get_tree().process_frame
		fill.set_cursor(pts[-1], true)
		if "--mid" not in args:
			m.end_stroke()
			for i in 8:
				await get_tree().process_frame
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
