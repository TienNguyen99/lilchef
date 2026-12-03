class_name Pond
extends Node3D
## Hồ: cá, ếch, chuồn chuồn, vịt... (node trong pond.tscn, chạy bằng AnimationPlayer).
## Mùa đông: hồ đóng băng (tuyết phủ), sự sống ẩn, đi lên mặt băng được.
## Đêm: chuồn chuồn, vịt về tổ. Âm thanh: thả file assets/sfx/pond_ambience.(ogg|mp3|wav) là có.


func _ready() -> void:
	var gs := get_node_or_null(^"/root/GameState")
	var season: String = gs.season() if gs else "summer"
	if season == "winter":
		$Life.visible = false
		$Life.process_mode = Node.PROCESS_MODE_DISABLED
		$Collider/Shape.disabled = true
		# mặt băng nằm trên lớp tuyết (SnowField y 0.07)
		$Water.position.y = 0.09
		($Water.material_override as ShaderMaterial).set_shader_parameter(&"frozen", 1.0)
		return
	for ext in ["ogg", "mp3", "wav"]:
		var p: String = "res://assets/sfx/pond_ambience." + ext
		if ResourceLoader.exists(p):
			var st: AudioStream = load(p)
			if "loop" in st:
				st.set(&"loop", true)
			$Ambience.stream = st
			$Ambience.play()
			break


func _process(_dt: float) -> void:
	# đêm: chuồn chuồn + vịt ẩn
	var night: float = DayNight.current_night
	var day := night < 0.5
	for n in [$Life/Dragonfly0, $Life/Dragonfly1, $Life/Ducks]:
		n.visible = day
