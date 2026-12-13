extends Node2D
## Scene thử LayerFill. Chạy với "-- --shot=<đường dẫn png>" để chụp một khung rồi thoát.


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			for i in 20:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--shot="))
			get_tree().quit()
