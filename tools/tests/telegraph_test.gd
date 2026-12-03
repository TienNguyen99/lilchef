extends Node3D
## Cảnh thử cảnh báo (telegraph): 4 hình lặp lại liên tục, chụp 2 ảnh (giữa chừng + sắp nổ) rồi thoát.
##   godot --path . tools/tests/telegraph_test.tscn -- --capture=<thư mục>
## Không có --capture thì chạy mãi để xem bằng mắt.

var _out := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			_out = a.substr(10)
	_spawn()
	if _out != "":
		await get_tree().create_timer(1.0).timeout
		_shot("tele_mid.png")
		await get_tree().create_timer(0.85).timeout
		_shot("tele_near.png")
		get_tree().quit()


func _spawn() -> void:
	FX.telegraph(self, FX.Tele.CIRCLE, Vector3(-4, 0, -1), Vector2(4, 4), Vector2.RIGHT, 2.0)
	FX.telegraph(self, FX.Tele.DONUT, Vector3(1.5, 0, -1), Vector2(5, 5), Vector2.RIGHT, 2.0, 0.4)
	FX.telegraph(self, FX.Tele.LINE, Vector3(-6, 0, 3), Vector2(6, 1.2), Vector2.RIGHT, 2.0)
	FX.telegraph(self, FX.Tele.CONE, Vector3(3, 0, 4), Vector2(6, 6), Vector2(0.3, -1), 2.0, 0.0, 0.6)
	if _out == "":
		get_tree().create_timer(2.6).timeout.connect(_spawn)


func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(_out.path_join(n))
