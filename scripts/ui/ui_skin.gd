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


## Bảng gỗ lớn (HUD góc, bảng sửa chuỗi, Settings)
static func panel(pad := 14) -> StyleBoxTexture:
	return box("panel", 5, Color.WHITE, pad)


## Ô vuông (dụng cụ, bước chuỗi, món)
static func slot(tint := Color(0.75, 0.7, 0.65), pad := 6) -> StyleBoxTexture:
	return box("slot", 4, tint, pad)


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
