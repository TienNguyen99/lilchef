@tool
class_name SfxEntry
extends Resource
## Một hiệu ứng âm thanh trong assets/audio/sfx/sfx_bank.tres.
## Kéo file mp3/ogg/wav vào "sounds" (nhiều file = chọn ngẫu nhiên). Bấm "Nghe thử" để nghe.

## Tên game gọi (Sfx.play("tên")) — đừng đổi
@export var id: StringName
## Dùng ở đâu
@export_multiline var note := ""
@export var sounds: Array[AudioStream] = []
@export_range(-30.0, 12.0, 0.5, "suffix:dB") var volume_db := 0.0
## Phát tối đa bao lâu rồi tắt dần (0 = hết file)
@export_range(0.0, 10.0, 0.1, "suffix:s") var max_len := 1.6
## Hai lần phát cách nhau ít nhất
@export_range(0, 1000, 10, "suffix:ms") var gap_ms := 60
## Số tiếng này kêu cùng lúc tối đa
@export_range(1, 8) var voices := 3

@export_tool_button("▶ Nghe thử", "Play") var _preview_btn := preview


func preview() -> void:
	if sounds.is_empty() or not Engine.is_editor_hint():
		return
	var base: Node = Engine.get_main_loop().root
	var p := AudioStreamPlayer.new()
	base.add_child(p)
	p.stream = sounds.pick_random()
	p.volume_db = volume_db
	p.play()
	var t := max_len if max_len > 0.0 else p.stream.get_length()
	var tw := p.create_tween()
	tw.tween_interval(t)
	tw.tween_property(p, "volume_db", -40.0, 0.25)
	tw.tween_callback(p.queue_free)
