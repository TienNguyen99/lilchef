class_name SeasonFX
extends Node3D
## Hiệu ứng theo mùa: mỗi node con có metadata "seasons" (vd "autumn" / "spring,summer");
## "day_only" = chỉ hiện ban ngày (bướm, bụi nắng). Âm thanh gió: assets/audio/sfx/wind_<mùa>.* hoặc wind.*


var _day_only: Array[Node] = []


func _ready() -> void:
	var gs := get_node_or_null(^"/root/GameState")
	var season: String = gs.season() if gs else "summer"
	for c in get_children():
		if c.has_meta(&"seasons"):
			var on := season in str(c.get_meta(&"seasons")).split(",")
			c.visible = on
			if c is GPUParticles3D:
				c.emitting = on
			if not on:
				c.process_mode = Node.PROCESS_MODE_DISABLED
			elif c.get_meta(&"day_only", false):
				_day_only.append(c)
	for p in ["res://assets/audio/sfx/wind_%s." % season, "res://assets/audio/sfx/wind."]:
		for ext in ["ogg", "mp3", "wav"]:
			if ResourceLoader.exists(p + ext):
				var st: AudioStream = load(p + ext)
				if "loop" in st:
					st.set(&"loop", true)
				$Wind.stream = st
				$Wind.play()
				return


func _process(_dt: float) -> void:
	var day := DayNight.current_night < 0.5
	for c in _day_only:
		c.visible = day
