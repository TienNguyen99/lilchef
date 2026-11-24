@tool
class_name Icons
extends RefCounted
## Bộ icon SVG của game, nằm trong assets/icons/<nhóm>/<mã>.svg
## (weapons: dụng cụ · buildings: nhà trong làng · rooms: loại khu).
## Sửa icon: mở file .svg bằng Inkscape / Figma / trình soạn thảo, lưu lại là game tự nhận.
## Thêm icon mới: đặt file đúng thư mục, tên file = mã (vd. weapons/rolling_pin.svg).

const ROOT := "res://assets/icons/%s/%s.svg"


static func weapon(id: String) -> Texture2D:
	return _load("weapons", id)


static func building(id: String) -> Texture2D:
	return _load("buildings", id)


static func room(type: String) -> Texture2D:
	return _load("rooms", type)


static func _load(group: String, id: String) -> Texture2D:
	var p := ROOT % [group, id]
	return load(p) if ResourceLoader.exists(p) else null


## Chèn icon vào chữ của RichTextLabel (cần bật bbcode): "[img=24x24]res://...svg[/img]"
static func bb(tex: Texture2D, size := 24) -> String:
	if tex == null:
		return ""
	return "[img=%dx%d]%s[/img]" % [size, size, tex.resource_path]
