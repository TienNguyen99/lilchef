class_name LobbedBomb
extends Node3D
## Quả anh đào bom boss ném ra: bay vòng cung từ tay boss tới đúng chỗ vòng cảnh báo,
## xoay lộn trong lúc bay, ngòi xì tia lửa, rơi chạm đất đúng lúc vòng đỏ tô đầy.
## Hình chỉnh trong lobbed_bomb.tscn (Body = hình quả bom, Fuse = tia lửa ngòi, Glow = đèn).
## FloorRun gọi launch(); vụ nổ do FloorRun tạo khi bom chạm đất.

## Độ cao đỉnh vòng cung (mét); bay xa thì cao thêm
@export var arc_height := 3.0
## Tốc độ xoay lộn khi bay (vòng / giây)
@export var spin := 1.5

@onready var _body: Node3D = $Body


func launch(from: Vector3, to: Vector3, time: float) -> void:
	var h := arc_height + from.distance_to(to) * 0.18
	global_position = from
	var start := from + Vector3.UP * 1.6   # ném ra từ trên đầu boss
	var tw := create_tween()
	tw.tween_method(func(t: float):
		global_position = start.lerp(to, t) + Vector3.UP * (sin(t * PI) * h + (1.0 - t) * 0.0)
		_body.rotation.z = t * time * spin * TAU, 0.0, 1.0, maxf(time, 0.05))
	tw.tween_callback(queue_free)
