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


## Cỡ chữ cho font pixel LilchefChunky (1 pixel font = cỡ/10): làm tròn về 1x / 1.5x / 2x / 3x để chữ nét
static func fs(size: int) -> int:
	if size < 13:
		return 10
	if size < 18:
		return 15
	if size < 25:
		return 20
	return 30
