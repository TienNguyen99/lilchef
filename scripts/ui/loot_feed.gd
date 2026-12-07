## Dòng thông báo nhận đồ (bên trái, trên túi): "Got 2 Blast Cherry", icon + tên theo màu vị.
## Dải nền mờ dần sang phải (không khung chữ nhật), dòng mới trượt vào từ trái, vạch vàng dưới dòng mới nhất.
## Cùng món trong 2.5 s -> gộp số, nháy sáng. Sống 3.5 s rồi mờ; tối đa 5 dòng.
## Gọi qua GameState.loot(icon, tên, số, màu).
class_name LootFeed
extends CanvasLayer

const MAX_ROWS := 5
const ROW_H := 40
const LIFE := 3.5
const MERGE := 2.5
const W := 420

var _box: Control
var _rows: Array = []   # {node, key, n, t, label, flash}


func _ready() -> void:
	layer = 8
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	GameState.loot_got.connect(add)
	if "--loot-test" in OS.get_cmdline_user_args():   # thử: vài dòng mẫu
		var t := 0.5
		for it in [["blast_cherry", 1], ["dragon_chili", 1], ["blast_cherry", 2], ["acid_lime", 1], ["hail_candy", 3]]:
			get_tree().create_timer(t).timeout.connect(func():
				GameState.loot(LarderData.icon(it[0]), LarderData.ing_name(it[0]), it[1],
						DishDB.FLAVORS[LarderData.flavor(it[0])].color))
			t += 0.6


func add(icon: Texture2D, name: String, n: int, col: Color) -> void:
	for r in _rows:
		if r.key == name and r.t < MERGE:
			r.n += n
			r.t = 0.0
			r.flash = 1.0
			_set_text(r, name, col)
			return
	var row := Control.new()
	row.custom_minimum_size = Vector2(W, ROW_H)
	row.size = Vector2(W, ROW_H)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# dải nền: tím than đậm bên trái, tan hết trước mép phải
	var strip := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.094, 0.078, 0.145, 0.82))
	g.set_color(1, Color(0.094, 0.078, 0.145, 0.0))
	g.add_point(0.55, Color(0.094, 0.078, 0.145, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 1
	strip.texture = gt
	strip.stretch_mode = TextureRect.STRETCH_SCALE
	strip.position = Vector2(0, 3)
	strip.size = Vector2(W, ROW_H - 6)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(strip)
	# vạch vàng dưới dòng mới nhất (cũng mờ dần sang phải)
	var line := TextureRect.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
	g2.set_color(1, Color(1.0, 0.85, 0.4, 0.0))
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g2
	gt2.width = 64
	gt2.height = 1
	line.texture = gt2
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.position = Vector2(0, ROW_H - 4)
	line.size = Vector2(W * 0.8, 2)
	line.name = "Line"
	row.add_child(line)
	var ic := TextureRect.new()
	ic.texture = icon
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var s := 32.0
	if icon:
		var iw := float(icon.get_width())
		s = iw * maxf(1.0, floorf(32.0 / iw)) if iw <= 32.0 else 32.0   # phóng nguyên lần
	ic.size = Vector2(s, s)
	ic.position = Vector2(10 + (32 - s) * 0.5, (ROW_H - s) * 0.5)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var lb := RichTextLabel.new()
	lb.bbcode_enabled = true
	lb.fit_content = true
	lb.scroll_active = false
	lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	lb.position = Vector2(50, 7)
	lb.size = Vector2(W - 50, ROW_H - 8)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.add_theme_font_size_override(&"normal_font_size", 20)
	lb.add_theme_color_override(&"font_outline_color", Color(0.094, 0.078, 0.145))
	lb.add_theme_constant_override(&"outline_size", 4)
	row.add_child(lb)
	_box.add_child(row)
	var r := {"node": row, "key": name, "n": n, "t": 0.0, "label": lb, "flash": 0.6, "slide": 0.0}
	_set_text(r, name, col)
	_rows.append(r)
	while _rows.size() > MAX_ROWS:
		(_rows.pop_front().node as Node).queue_free()


func _set_text(r: Dictionary, name: String, col: Color) -> void:
	var c := col.lightened(0.25).to_html(false)
	(r.label as RichTextLabel).text = "[color=#c0cbdc]Got[/color] [color=#%s]%d %s[/color]" % [c, r.n, name]


func _process(delta: float) -> void:
	if _rows.is_empty():
		return
	var vs := get_viewport().get_visible_rect().size
	var base := Vector2(14, vs.y - 150)   # trên hàng túi đồ góc trái
	var i := _rows.size() - 1
	var k := 0
	while i >= 0:
		var r: Dictionary = _rows[i]
		r.t += delta
		r.slide = minf(1.0, r.slide + delta * 7.0)
		r.flash = maxf(0.0, r.flash - delta * 2.5)
		var row: Control = r.node
		var a := clampf((LIFE - r.t) / 0.5, 0.0, 1.0)
		if a <= 0.0:
			row.queue_free()
			_rows.remove_at(i)
			i -= 1
			continue
		var ease := 1.0 - pow(1.0 - r.slide, 3.0)
		var target := base + Vector2(-40.0 * (1.0 - ease), -float(k + 1) * ROW_H)
		row.position = row.position.lerp(target, minf(1.0, delta * 14.0)) if r.slide >= 1.0 else target
		row.modulate = Color(1.0 + r.flash, 1.0 + r.flash, 1.0 + r.flash, a * ease)
		(row.get_node("Line") as CanvasItem).visible = k == 0
		k += 1
		i -= 1
