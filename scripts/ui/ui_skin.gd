class_name UISkin
extends RefCounted
## Khung HUD pixel art (sinh bởi tools/gen_ui.py, phóng x3). Dùng thay StyleBoxFlat.
## slot / tip / fill vẽ bằng màu xám: truyền `tint` để viền ăn màu (phẩm chất, nhóm kỹ thuật...).

const PX := 3
const _DIR := "res://assets/ui/px/"


static func box(name: String, margin: int, tint := Color.WHITE, pad := -1) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(_DIR + name + ".png")
	sb.set_texture_margin_all(margin * PX)
	sb.set_content_margin_all(float(margin * PX if pad < 0 else pad))
	sb.modulate_color = tint
	return sb


## Khung HUD vẽ SVG (tools/gen_hud_svg.py): gỗ óc chó tối, viền đồng đôi, chỉ khâu khăn bếp,
## góc có cành lá thơm + hạt tiêu + móc đồng. `margin` = lề 9-slice (đủ ôm hoa văn góc).
static func frame(name: String, margin := 46, pad := -1) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/svg/" + name + ".svg")
	sb.set_texture_margin_all(margin)
	if pad >= 0:
		sb.set_content_margin_all(float(pad))
	return sb


## Bảng lớn của HUD (góc dưới phải...)
static func panel(pad := 14) -> StyleBoxTexture:
	return frame("hud_panel", 46, maxi(pad, 20))


## Bảng lớn có hoa văn: góc bọc vàng + hồng ngọc, viền chấm vàng, nền lưới thoi (cạnh và nền lát lặp)
static func ornate(pad := 22) -> StyleBoxTexture:
	var sb := box("panel_ornate", 12, Color.WHITE, pad)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.set_content_margin_all(float(12 * PX + 6 if pad < 0 else pad + 18))
	return sb


## Tiêu đề trên dải lụa đỏ viền vàng, hai đầu đuôi én
static func title(text: String, size := 20) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = load(_DIR + "title_plaque.png")
	sb.texture_margin_left = 10 * PX
	sb.texture_margin_right = 10 * PX
	sb.texture_margin_top = 5 * PX
	sb.texture_margin_bottom = 5 * PX
	sb.content_margin_left = 12 * PX
	sb.content_margin_right = 12 * PX
	sb.content_margin_top = 3 * PX
	sb.content_margin_bottom = 4 * PX
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", fs(size))
	l.add_theme_color_override(&"font_color", Color(1.0, 0.9, 0.6))
	l.add_theme_color_override(&"font_outline_color", Color(0.18, 0.04, 0.08))
	l.add_theme_constant_override(&"outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


## Ô vuông (dụng cụ, bước chuỗi, món)
static func slot(tint := Color(0.75, 0.7, 0.65), pad := 6) -> StyleBoxTexture:
	var sb := frame("hud_slot", 10, pad)
	sb.modulate_color = tint.lerp(Color.WHITE, 0.25)
	return sb


static func tip(tint := Color.WHITE) -> StyleBoxTexture:
	return box("tip", 5, tint, 14)


static func bar_bg() -> StyleBoxTexture:
	return box("bar_bg", 3, Color.WHITE, 0)


static func bar_fill(tint: Color) -> StyleBoxTexture:
	return box("bar_fill", 3, tint, 0)


# ---------------------------------------------------------------- HUD v3 (docs/ui_mockup)
## Ít khung: nền tối trong, vàng ấm, kem. Motif chung = chỉ vàng mảnh + hạt tiêu vàng ở đầu/góc.
const GOLD := Color(0.996, 0.682, 0.204)      # #feae34
const CREAM := Color(0.918, 0.831, 0.667)     # #ead4aa
const MIST := Color(0.753, 0.796, 0.863)      # #c0cbdc: chữ phụ sáng hơn cho dễ đọc
const INK := Color(0.094, 0.078, 0.145)       # #181425
const FILL := Color(0.094, 0.078, 0.145, 0.78)
const V3 := "res://assets/ui/svg/v3/"


static func serif() -> Font:
	return load("res://assets/fonts/LilchefSerif.ttf")


static func v3_tex(name: String) -> Texture2D:
	return load(V3 + name + ".svg")


## Vẽ chỉ vàng ngang (viền mực dưới) + hạt ở hai đầu (ends: 0 không, 1 trái, 2 phải, 3 cả hai)
static func draw_rule(ci: CanvasItem, a: Vector2, w: float, ends := 3, thick := 2.0) -> void:
	ci.draw_rect(Rect2(a.x, a.y + thick, w, 2), INK)
	ci.draw_rect(Rect2(a.x, a.y, w, thick), GOLD)
	if ends & 1:
		draw_bead(ci, a + Vector2(0, thick * 0.5))
	if ends & 2:
		draw_bead(ci, a + Vector2(w, thick * 0.5))


## Hạt tiêu vàng (10px) đặt tâm tại `c`; off = hạt tối (đã dùng / chưa có)
static func draw_bead(ci: CanvasItem, c: Vector2, off := false) -> void:
	var g := Color(0.3, 0.29, 0.36) if off else GOLD
	ci.draw_circle(c, 6.5, INK)
	ci.draw_circle(c, 4.8, g)
	if not off:
		ci.draw_circle(c - Vector2(1.6, 1.6), 1.6, Color(0.996, 0.906, 0.38))


## Nền dải mờ dần không viền (nhiệm vụ, dải phím). to_right = đậm bên phải.
static func fade(to_right := true, alpha := 0.72) -> StyleBoxTexture:
	var g := Gradient.new()
	var c := Color(INK, alpha)
	g.set_color(0, Color(INK, 0.0) if to_right else c)
	g.set_color(1, c if to_right else Color(INK, 0.0))
	g.add_point(0.45, c)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 4
	var sb := StyleBoxTexture.new()
	sb.texture = gt
	return sb




## Phím nhỏ (keycap): chữ kem trên nền mực, viền thép 1px
static func keycap(text: String) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = INK
	sb.border_color = Color(0.353, 0.412, 0.533)
	sb.set_border_width_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 0
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 20)
	l.add_theme_color_override(&"font_color", CREAM)
	pc.add_child(l)
	return pc


## Ô kim cương (svg): "xl" 80px vũ khí đang cầm, "big" 64px, "small" 30px
static func diamond(kind: String, icon: Texture2D = null, icon_px := 32) -> Control:
	var tr := TextureRect.new()
	tr.texture = v3_tex("diamond_" + kind)
	tr.mouse_filter = Control.MOUSE_FILTER_PASS
	if icon:
		var ic := TextureRect.new()
		ic.texture = icon
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size = Vector2(icon_px, icon_px)
		ic.position = (tr.texture.get_size() - ic.size) * 0.5
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.name = &"Icon"
		tr.add_child(ic)
	return tr


## Cỡ chữ cho font pixel LilchefChunky (1 pixel font = cỡ/10): làm tròn về 1x / 1.5x / 2x / 3x để chữ nét
static func fs(size: int) -> int:
	if size < 13:
		return 10
	if size < 18:
		return 15
	if size < 25:
		return 20
	return 30


static var _svg_cache := {}


## Icon svg trắng đặc (assets/ui/svg/clock) thành TextureRect cỡ px, căn giữa dọc trong hàng
static func svg_icon(name: String, px := 22) -> TextureRect:
	if not _svg_cache.has(name):
		var t: Texture2D = load("res://assets/ui/svg/clock/" + name + ".svg")
		_svg_cache[name] = ImageTexture.create_from_image(t.get_image())
	var tr := TextureRect.new()
	tr.texture = _svg_cache[name]
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
