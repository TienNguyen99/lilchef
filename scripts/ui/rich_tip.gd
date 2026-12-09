class_name RichTip
extends CanvasLayer
## Tooltip dùng chung (một bản duy nhất): khung tối, viền + tên theo màu phẩm chất, nội dung BBCode,
## bám theo chuột và không tràn khỏi màn hình.
## Dùng: RichTip.attach(control, func(): return Tips.weapon_tip(...))

static var _inst: RichTip

var _panel: PanelContainer
var _style: StyleBoxTexture
var _icon: TextureRect
var _title: RichTextLabel
var _body: RichTextLabel
var _owner: Control
## kiểm thử ảnh chụp: ghim tooltip tại điểm này thay vì theo chuột
var pin := Vector2.ZERO


static func get_inst() -> RichTip:
	if _inst == null or not is_instance_valid(_inst):
		_inst = RichTip.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_inst)
	return _inst


## Gắn tooltip cho một Control: rê chuột vào thì gọi make() lấy {title, rarity, body, icon?}
static func attach(c: Control, make: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_entered.connect(func(): get_inst().show_tip(c, make.call()))
	c.mouse_exited.connect(func(): get_inst().hide_tip(c))
	c.tree_exiting.connect(func(): if _inst and is_instance_valid(_inst): _inst.hide_tip(c))


func _ready() -> void:
	layer = 60
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	_style = UISkin.tip()
	_panel.add_theme_stylebox_override(&"panel", _style)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override(&"separation", 6)
	_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 8)
	v.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(28, 28)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(_icon)
	_title = RichTextLabel.new()
	_title.bbcode_enabled = true
	_title.fit_content = true
	_title.scroll_active = false
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override(&"normal_font_size", UISkin.fs(16))
	_title.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.03))
	_title.add_theme_constant_override(&"outline_size", 6)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(280, 0)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_font_size_override(&"normal_font_size", UISkin.fs(13))
	_body.add_theme_font_size_override(&"bold_font_size", UISkin.fs(13))
	_body.add_theme_font_size_override(&"italics_font_size", UISkin.fs(12))
	v.add_child(_body)


func show_tip(owner: Control, d: Dictionary) -> void:
	_owner = owner
	var col := Tips.rarity_color(int(d.get("rarity", 0)))
	_style.modulate_color = Color.WHITE   # thẻ HUD chung, không tô màu theo phẩm chất
	_title.text = "[color=#feae34]%s[/color]" % Icons.swap_emoji(d.get("title", ""), 18)
	var tex: Texture2D = d.get("icon", null)
	_icon.texture = tex
	_icon.visible = tex != null
	_data = d
	_alt = Input.is_key_pressed(KEY_ALT)
	_render()
	_panel.visible = true
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.08)
	_follow()


func hide_tip(owner: Control) -> void:
	if owner == _owner:
		_panel.visible = false
		_owner = null


func _process(_d: float) -> void:
	if _panel.visible:
		if _owner == null or not is_instance_valid(_owner) or not _owner.is_visible_in_tree():
			_panel.visible = false
			return
		var alt := Input.is_key_pressed(KEY_ALT)
		if alt != _alt:   # giữ / thả Alt: mở / gập phần chi tiết
			_alt = alt
			_render()
		_follow()


func _follow() -> void:
	var vp := _panel.get_viewport_rect().size
	var m := pin if pin != Vector2.ZERO else _panel.get_viewport().get_mouse_position()
	var p := m + Vector2(18, 18)
	var sz := _panel.get_combined_minimum_size()
	if p.x + sz.x > vp.x - 8:
		p.x = m.x - sz.x - 18
	if p.y + sz.y > vp.y - 8:
		p.y = m.y - sz.y - 18
	_panel.position = p.max(Vector2(8, 8))



static var _col_re: RegEx
static var _bold_re: RegEx


## Tooltip 2 tầng: phần trên dòng "---" luôn hiện, phần dưới chỉ hiện khi giữ Alt (có gợi ý [Alt] details).
## Không có "---" mà dài hơn 6 dòng thì 6 dòng đầu là phần trên.
## Màu: chữ thường bạc, chữ đã đánh dấu trắng giữ nguyên, số liệu ([b]) vàng kim đậm; đỏ giữ cho nguy hiểm.
static func _split(body: String) -> Array:
	var lines := body.split(char(10))
	var cut := lines.find("---")
	if cut < 0:
		cut = mini(lines.size(), 6)
	var top := lines.slice(0, cut)
	var rest := lines.slice(cut + 1 if cut < lines.size() and lines[cut] == "---" else cut)
	return [char(10).join(top), char(10).join(rest).strip_edges()]


static func _hud_colors(t: String) -> String:
	if _col_re == null:
		_col_re = RegEx.create_from_string("[[]color=#?([0-9a-fA-F]{6,8})[]]")
		_bold_re = RegEx.create_from_string("[[]b[]](.*?)[[]/b[]]")
	var out := t
	for m in _col_re.search_all(t):
		var c := Color.html(m.get_string(1))
		var to := "c0cbdc"
		if c.s > 0.6 and (c.h < 0.03 or c.h > 0.95):
			to = "e43b44"
		elif c.v > 0.95 and c.s < 0.1:
			to = "ffffff"
		out = out.replace(m.get_string(), "[color=#%s]" % to)
	out = _bold_re.sub(out, "[b][color=#feae34]$1[/color][/b]", true)
	return "[color=#c0cbdc]" + out + "[/color]"


var _data: Dictionary = {}
var _alt := false


func _render() -> void:
	var parts := _split(String(_data.get("body", "")))
	var txt: String = parts[0]
	if parts[1] != "":
		if _alt or "--tip-alt" in OS.get_cmdline_user_args():
			txt += char(10) + "[color=#5a6988]────────────[/color]" + char(10) + parts[1]
		else:
			txt += char(10) + "[font_size=11][color=#5a6988][Alt] details[/color][/font_size]"
	_body.text = _hud_colors(Icons.swap_emoji(txt, 16))
	_panel.size = Vector2.ZERO


