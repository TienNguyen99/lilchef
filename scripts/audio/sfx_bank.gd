@tool
class_name SfxBank
extends Resource
## Bảng âm thanh của game. Mở assets/audio/sfx/sfx_bank.tres trong Inspector để chọn tiếng cho từng hiệu ứng.

@export var entries: Array[SfxEntry] = []
