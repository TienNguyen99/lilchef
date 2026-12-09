@tool
class_name Icons
extends RefCounted
## Bộ icon SVG của game, nằm trong assets/icons/<nhóm>/<mã>.svg
## (weapons: dụng cụ · buildings: nhà trong làng · rooms: loại khu).
## Sửa icon: mở file .svg bằng Inkscape / Figma / trình soạn thảo, lưu lại là game tự nhận.
## Thêm icon mới: đặt file đúng thư mục, tên file = mã (vd. weapons/rolling_pin.svg).

const ROOT := "res://assets/icons/%s/%s.svg"


## Vũ khí: ưu tiên bản pixel art 32x32 (tools/gen_weapons.py), không có thì dùng SVG cũ
static func weapon(id: String) -> Texture2D:
	# vũ khí thật (đao, katana, đại kiếm...): bóng trắng đặc SVG, đồng bộ HUD
	var real := "res://assets/ui/svg/weapons/%s.svg" % id
	if ResourceLoader.exists(real):
		if not _real.has(id):
			var t: Texture2D = load(real)
			_real[id] = ImageTexture.create_from_image(t.get_image())
		return _real[id]
	var px := _px("weapon_" + id)
	return px if px else _load("weapons", id)


static var _real := {}


## Vũ khí cầm trên tay chef (cùng mật độ pixel): món dựng đứng (hũ, đèn khò, cối tiêu) có bản 16px
static func weapon_held(id: String) -> Texture2D:
	var px := _px("weapon_" + id + "_held")
	return px if px else weapon(id)


## Đồ rèn theo trường phái (assets/icons/px/gear_<tên>.png, vẽ bằng PixelLab kiểu item chéo)
static func gear(name: String) -> Texture2D:
	return _px("gear_" + gear_slug(name))


static func gear_slug(name: String) -> String:
	var s := name.to_lower().replace("û", "u").replace("é", "e").replace("è", "e")
	var out := ""
	for ch in s:
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	return out


## Dụng cụ theo trường phái đang chọn: T2 = gear, đã tinh thông = gear3; chưa chọn thì icon gốc
static func weapon_cur(id: String) -> Texture2D:
	return weapon(id)   # HUD: luôn là bóng vũ khí thật (SVG); đồ rèn chỉ đổi tên


## Bản cầm tay 16px (cùng mật độ pixel với chef): đồ rèn có gear_<tên>_held, không có thì dùng icon
static func weapon_cur_held(id: String) -> Texture2D:
	if not Engine.is_editor_hint():
		var s: Dictionary = GameState.active_style(id)
		if not s.is_empty():
			var slug := gear_slug(String(s.gear3 if s.get("mastered", false) else s.gear))
			var h := _px("gear_" + slug + "_held")
			if h:
				return h
	var t := _cur_gear(id)
	return t if t else weapon_held(id)


static func _cur_gear(id: String) -> Texture2D:
	if Engine.is_editor_hint():
		return null
	var s: Dictionary = GameState.active_style(id)
	if s.is_empty():
		return null
	return gear(String(s.gear3 if s.get("mastered", false) else s.gear))


static func building(id: String) -> Texture2D:
	return _load("buildings", id)


static func room(type: String) -> Texture2D:
	return _load("rooms", type)


static func _load(group: String, id: String) -> Texture2D:
	var p := ROOT % [group, id]
	return load(p) if ResourceLoader.exists(p) else null


## Icon pixel art 16x16 (tools/gen_icons.py): vị, kỹ thuật Chuỗi Nấu, món ăn, UI
static func flavor(id: String) -> Texture2D:
	return _px("flavor_" + id)


static func tech(id: String) -> Texture2D:
	return _px("tech_" + id)


static func dish(id: String) -> Texture2D:
	return _px("dish_" + id)


static func ui(id: String) -> Texture2D:
	return _px("ui_" + id)


static func _px(n: String) -> Texture2D:
	var p := "res://assets/icons/px/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else null


## TextureRect hiển thị icon pixel (lọc Nearest để giữ nét)
static func rect(tex: Texture2D, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Đổi emoji vị / kỹ thuật / fusion trong chữ BBCode thành icon pixel
static func swap_emoji(text: String, size := 18) -> String:
	for id in DishDB.FLAVORS:
		text = text.replace(DishDB.FLAVORS[id].icon, bb(flavor(id), size))
	for f in DishDB.FUSIONS:
		if f.get("icon", "") == "":
			continue
		text = text.replace(f.icon, bb(flavor(f.a), size - 4) + bb(flavor(f.b), size - 4))
	for id in ChainCook.TECH:
		text = text.replace(ChainCook.TECH[id].icon, bb(tech(id), size))
	text = text.replace("👑", bb(ui("crown"), size))
	for d in DishDB.DISHES:
		# món mới có thể chưa có emoji (icon pixel vẽ riêng) -> bỏ qua, tránh lỗi khi rê chuột xem tooltip
		var ic: String = d.get("icon", "")
		if ic != "":
			text = text.replace(ic, bb(dish(d.id), size))
	return strip(text)


static var _emoji_re: RegEx
## Bỏ mọi emoji còn sót (font pixel không có emoji). Giữ ★ ✦ → · ● ○ vì font LilchefChunky có vẽ.
static func strip(text: String) -> String:
	if _emoji_re == null:
		_emoji_re = RegEx.create_from_string("[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{2604}\\x{2606}-\\x{2725}\\x{2727}-\\x{27BF}\\x{2B00}-\\x{2BFF}\\x{FE0F}\\x{200D}\\x{2300}-\\x{23FF}] ?")
	return _emoji_re.sub(text, "", true)


## Chèn icon vào chữ của RichTextLabel (cần bật bbcode): "[img=24x24]res://...svg[/img]"
static func bb(tex: Texture2D, size := 24) -> String:
	if tex == null:
		return ""
	return "[img=%dx%d]%s[/img]" % [size, size, tex.resource_path]
