class_name QuestToast
extends CanvasLayer
## Thẻ thưởng khi hoàn thành nhiệm vụ (mỗi nhiệm vụ một lần) + Sổ nhiệm vụ (phím J).
## Animation: tia sáng xoay sau lưng, rương nảy lên rồi bật nắp, thẻ trượt xuống có nảy,
## số xu đếm dần, xu văng ra rồi bay về góc trên trái (ô xu). Nhiều nhiệm vụ cùng lúc thì xếp hàng.

const COLORS := {"story": Color(1.0, 0.82, 0.4), "side": Color(0.7, 0.9, 1.0), "secret": Color(0.95, 0.6, 1.0)}
const KIND_NAME := {"story": "STORY", "side": "QUEST", "secret": "SECRET FOUND"}

var _queue: Array[Dictionary] = []
var _busy := false
var _log: PanelContainer


func _ready() -> void:
	layer = 20
	GameState.quest_done.connect(func(q: Dictionary):
		_queue.append(q)
		if not _busy:
			_next())
	# thử: --quest-test bắn thẻ của nhiệm vụ đầu tiên
	if "--quest-test" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.5).timeout.connect(func():
			_queue.append(QuestData.QUESTS[0])
			_queue.append(QuestData.QUESTS[8])
			_next())
	if "--quest-log" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.0).timeout.connect(_toggle_log)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_J:
		_toggle_log()
		get_viewport().set_input_as_handled()


# ============================================================ THẺ THƯỞNG
func _next() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	_show(_queue.pop_front())


func _label(text: String, size: int, col: Color, wrap_w := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", UISkin.fs(size))
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.08, 0.05, 0.04))
	l.add_theme_constant_override(&"outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap_w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap_w, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _icon(tex: Texture2D, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size = Vector2(px, px)
	t.pivot_offset = Vector2(px, px) * 0.5
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _show(q: Dictionary) -> void:
	var col: Color = COLORS.get(q.kind, Color.WHITE)
	var vp := get_viewport().get_visible_rect().size
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# tia sáng xoay phía sau rương
	var rays := _icon(load("res://assets/fx/particles/orb_star.png"), 260)
	rays.modulate = Color(col.r, col.g, col.b, 0.0)
	rays.position = Vector2(vp.x * 0.5 - 130, 70)
	root.add_child(rays)

	# rương nhảy lên
	var chest := _icon(Icons.ui("chest"), 96)
	chest.position = Vector2(vp.x * 0.5 - 48, 152)
	chest.scale = Vector2.ZERO
	root.add_child(chest)

	# thẻ: khung SVG, tên loại + tên nhiệm vụ + lời kể + phần thưởng
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", UISkin.frame("hud_panel", 46, 30))
	card.custom_minimum_size = Vector2(520, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	card.add_child(v)
	v.add_child(_label(KIND_NAME.get(q.kind, "QUEST") + "  COMPLETE", 15, col))
	v.add_child(_label(q.title, 25, Color(1, 0.96, 0.88)))
	var line: String = q.get("story", q.desc)
	v.add_child(_label(line, 15, Color(0.9, 0.86, 0.78), 460))
	var reward := HBoxContainer.new()
	reward.alignment = BoxContainer.ALIGNMENT_CENTER
	reward.add_theme_constant_override(&"separation", 8)
	var coin_ic := _icon(Icons.ui("coin"), 30)
	var coin_l := _label("+0", 20, Color(1, 0.85, 0.35))
	if int(q.coins) > 0:
		reward.add_child(coin_ic)
		reward.add_child(coin_l)
	if q.has("bonus"):
		reward.add_child(_label(q.bonus, 15, Color(1, 0.85, 0.35)))
	v.add_child(reward)
	root.add_child(card)
	card.reset_size()
	var cw := card.size.x
	var target_y := 250.0
	card.position = Vector2((vp.x - cw) * 0.5, -card.size.y - 20)

	Sfx.play(&"chain_done", -2.0, 1.15, 0.0, 1.5)
	var tw := create_tween()
	# rương nảy ra + tia sáng hiện
	tw.tween_property(chest, "scale", Vector2(1.25, 1.25), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(rays, "modulate:a", 0.75, 0.4)
	tw.tween_property(chest, "scale", Vector2(1, 1), 0.15)
	# rương lắc lắc rồi "bật": nhún dẹt lại rồi nảy
	for a in [0.18, -0.18, 0.12, 0.0]:
		tw.tween_property(chest, "rotation", a, 0.07)
	tw.tween_property(chest, "scale", Vector2(1.3, 0.75), 0.08)
	tw.tween_property(chest, "scale", Vector2(1, 1), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_burst_coins(root, chest.position + Vector2(48, 30), clampi(int(q.coins) / 6, 6, 24))
		GameState.shake(0.15))
	# thẻ trượt xuống có nảy
	tw.tween_property(card, "position:y", target_y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# đếm xu
	if int(q.coins) > 0:
		tw.tween_method(func(x: float): coin_l.text = "+%d" % int(x), 0.0, float(q.coins), 0.7)
		tw.parallel().tween_property(coin_ic, "scale", Vector2(1.3, 1.3), 0.12).set_delay(0.6)
		tw.tween_property(coin_ic, "scale", Vector2.ONE, 0.15)
	tw.tween_interval(2.6)
	# rút lên
	tw.tween_property(card, "position:y", -card.size.y - 40, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(chest, "scale", Vector2.ZERO, 0.25)
	tw.parallel().tween_property(rays, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func():
		root.queue_free()
		_next())
	# tia sáng xoay liên tục
	var spin := create_tween().set_loops(int(6.0 / 1.5))
	spin.tween_property(rays, "rotation", TAU, 1.5).from(0.0)


## Xu văng ra quanh rương rồi bay về góc trên trái (ô xu trên HUD)
func _burst_coins(root: Control, from: Vector2, n: int) -> void:
	var target := Vector2(70, 60)
	for i in n:
		var c := _icon(Icons.ui("coin"), 26)
		c.position = from - Vector2(13, 13)
		root.add_child(c)
		var ang := TAU * i / n + randf() * 0.4
		var out := from + Vector2(cos(ang), sin(ang) * 0.6) * randf_range(70, 150) - Vector2(13, 13)
		var tw := c.create_tween()
		tw.tween_property(c, "position", out, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.15 + i * 0.03)
		tw.tween_property(c, "position", target, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(c, "scale", Vector2(0.6, 0.6), 0.5)
		tw.tween_callback(func():
			c.queue_free()
			if i % 3 == 0:
				Sfx.play(&"hit", -18.0, 2.2, 0.1, 0.2))


# ============================================================ SỔ NHIỆM VỤ (J)
func _toggle_log() -> void:
	if _log:
		_log.queue_free()
		_log = null
		return
	_log = PanelContainer.new()
	_log.add_theme_stylebox_override(&"panel", UISkin.frame("hud_panel", 46, 34))
	_log.set_anchors_preset(Control.PRESET_CENTER)
	_log.custom_minimum_size = Vector2(640, 0)
	add_child(_log)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 8)
	_log.add_child(v)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(_icon(Icons.ui("scroll"), 32))
	head.add_child(_label("Quest Log  [J]", 25, Color(1, 0.92, 0.75)))
	v.add_child(head)
	# lời kể của nhiệm vụ cốt truyện đang mở
	var cur := GameState.story_current()
	var intro: String = "%s: \"The Grand Menu was torn apart in the Feast Storm. Find its pages.\"" % QuestData.STORY_GIVER
	if cur.is_empty():
		intro = "%s: \"You found every page I know of. The rest of the story is still being written.\"" % QuestData.STORY_GIVER
	v.add_child(_label(intro, 15, Color(0.92, 0.85, 0.7), 580))
	for kind in ["story", "side", "secret"]:
		v.add_child(_label({"story": "The Lost Menu", "side": "Side quests", "secret": "Secrets"}[kind], 20, COLORS[kind]))
		for q in QuestData.QUESTS:
			if q.kind != kind:
				continue
			if kind == "story" and not GameState.quest_is_done(q.id) and q.id != cur.get("id", ""):
				continue   # chương sau chưa mở
			v.add_child(_row(q))
	_log.reset_size()
	_log.position = (get_viewport().get_visible_rect().size - _log.size) * 0.5


func _row(q: Dictionary) -> Control:
	var done := GameState.quest_is_done(q.id)
	var hidden: bool = q.kind == "secret" and not done
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 10)
	h.add_child(_icon(Icons.ui("star") if done else Icons.ui("question" if hidden else "scroll"), 24))
	var t := Label.new()
	var p := GameState.quest_progress(q)
	if hidden:
		t.text = "???  %s" % q.get("hint", "")
	else:
		t.text = "%s  ·  %s" % [q.title, q.desc]
	t.add_theme_font_size_override(&"font_size", UISkin.fs(15))
	t.add_theme_color_override(&"font_color", Color(0.6, 0.6, 0.6) if done else Color(0.95, 0.92, 0.85))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.custom_minimum_size = Vector2(440, 0)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(t)
	var r := Label.new()
	if done:
		r.text = "DONE"
	elif hidden:
		r.text = ""
	else:
		r.text = "%d / %d" % [mini(int(p), int(q.goal)), int(q.goal)]
	r.add_theme_font_size_override(&"font_size", UISkin.fs(15))
	r.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.6) if done else Color(1, 0.85, 0.35))
	h.add_child(r)
	return h
