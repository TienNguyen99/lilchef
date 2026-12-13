extends Node2D
## Scene thử LayerFill. "-- --shot=<png>" chụp một khung rồi thoát;
## thêm "--stroke" để tự tô thử một nét nước uốn lượn trước khi chụp (kiểm tra brush + mask x8).


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shot="):
			for i in 10:
				await get_tree().process_frame
			if "--stroke" in args:
				var lf: LayerFill = $LayerFill
				lf.brush = LayerFill.Brush.WATER
				lf.brush_radius = 9
				var pts: Array[Vector2] = []
				for i in 40:
					pts.append(Vector2(60 + i * 3.0, 40 + sin(i * 0.25) * 14.0))
				lf.begin_stroke(pts[0], false)
				for p in pts:
					lf.continue_stroke(p)
					await get_tree().process_frame
				if "--mid" in args:   # chụp lúc chưa thả chuột: thấy preview
					get_viewport().get_texture().get_image().save_png(a.trim_prefix("--shot="))
					get_tree().quit()
					return
				lf.end_stroke()
				for i in 6:
					await get_tree().process_frame
				lf.set_cursor(pts[-1], true)
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--shot="))
			get_tree().quit()
