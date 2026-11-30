extends CanvasLayer
## Bảng Chỉ Số nhân vật (phím I): mọi chỉ số đang có, chia 3 cột. Chỉ số bằng 0 hiện mờ.
## Trong ván đọc build của người chơi (horde_test.build); ở làng dựng build tạm từ dụng cụ đang cầm.
## Bố cục ở scenes/ui/stats_panel.tscn.

## [khoá, tên, kiểu]  kiểu: pct (+x%), num, cd (mỗi x giây), kills (mỗi x kill), dps (/giây)
const GROUPS := [
	["Chef", [
		["max_hp", "Max hearts bonus", "num"], ["armor", "Armor", "num"], ["speed", "Move speed", "pct"],
		["dash", "Dash", "num"], ["heal_every", "Heal 1 heart", "kills"], ["luck", "Luck", "pct"],
	]],
	["Attack", [
		["power", "Damage", "pct"], ["crit", "Crit chance", "pct"], ["radius", "Attack area", "pct"],
		["burn_dps", "Burn", "dps"], ["slow_on_hit", "Chill on hit", "pct"],
		["shock_chain", "Zap chains", "num"], ["shock_power", "Zap damage", "pct"],
		["boom_chance", "Blast chance", "pct"], ["boom_power", "Blast damage", "pct"],
	]],
	["Timers & risks", [
		["fire_ring_cd", "Fire ring", "cd"], ["storm_cd", "Storm", "cd"], ["sleep_cd", "Lullaby", "cd"],
		["espresso_cd", "Espresso", "cd"], ["self_burn", "Self burn", "cd"], ["dash_slow", "Dash slow", "pct"],
		["gap_pen", "Gap penalty", "pct"], ["noncrit_pen", "Non-crit penalty", "pct"],
	]],
]
const ACC := Color(1, 0.82, 0.4)
const TXT := Color(0.88, 0.92, 0.97)
const DIM := Color(0.45, 0.52, 0.62)
const GOOD := Color(0.55, 0.95, 0.6)
const BAD := Color(1, 0.5, 0.45)
## chỉ số mà giá trị dương là bất lợi
const NEG := ["self_burn", "dash_slow", "gap_pen", "noncrit_pen"]

var _base_crit := 5.0
var _base_speed := 5.2


func _ready() -> void:
	layer = 60
	visible = false
	%Close.pressed.connect(close)
	%Dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close())
	if "--stats" in OS.get_cmdline_user_args():
		get_tree().create_timer(3.0).timeout.connect(open)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"stats"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and e.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_fill()
	visible = true
	var p: Control = %Panel
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2.ONE * 0.92
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.12)


func close() -> void:
	visible = false


func _build() -> RunBuild:
	var sc := get_tree().current_scene
	if sc and sc.get("build") is RunBuild:
		return sc.get("build")
	# ở làng: build trống + hệ và trường phái của dụng cụ đang cầm
	var b := RunBuild.new()
	var lo: Array = GameState.meta.get("loadout", [])
	if lo.size() > 0:
		var w: String = lo[0]
		if Player.WEAPON_INFO.has(w):
			b.element = Player.WEAPON_INFO[w].get("element", "")
		b.style = GameState.active_style(w)
	b.recompute()
	return b


func _fill() -> void:
	var b := _build()
	var cols: Array[VBoxContainer] = [%ColA, %ColB, %ColC]
	for c in cols:
		for ch in c.get_children():
			ch.queue_free()
	# hàng đầu: tim, dụng cụ, hệ, trường phái
	var lo: Array = GameState.meta.get("loadout", [])
	var w: String = lo[0] if lo.size() > 0 else ""
	var head := "%d / %d hearts" % [GameState.hp, GameState.max_hp]
	if w != "" and Player.WEAPON_INFO.has(w):
		var info: Dictionary = Player.WEAPON_INFO[w]
		head += "   ·   %s" % info.name
		var el: String = info.get("element", "")
		if Player.ELEMENTS.has(el):
			head += " (%s: %s)" % [Player.ELEMENTS[el].name, Player.ELEMENTS[el].text]
	if b.style.has("name"):
		head += "   ·   Style: %s" % b.style.name
	%Head.text = head
	for gi in GROUPS.size():
		var col := cols[gi]
		col.add_child(_title(GROUPS[gi][0]))
		for row in GROUPS[gi][1]:
			col.add_child(_row(row[1], _fmt(row[0], row[2], b.stat(row[0])), _tone(row[0], b.stat(row[0]))))
		if gi == 0:
			col.add_child(_row("Move speed (m/s)", "%.1f" % (_base_speed * (1.0 + b.stat("speed") / 100.0)), TXT))
			col.add_child(_row("Total crit", "%d%%" % int(_base_crit + b.stat("crit")), TXT))
	# món đang bật + vị trội
	var col3 := cols[2]
	col3.add_child(_title("Dishes"))
	if b.tray.is_empty():
		col3.add_child(_row("No dishes yet", "", DIM))
	for id in b.order:
		var d := DishDB.get_dish(id)
		if d.is_empty():
			continue
		col3.add_child(_row(String(d.name), "Lv %d" % (int(b.tray[id].level) + 1), TXT))
	var dom := b.dominant()
	if dom != "":
		col3.add_child(_row("Main flavor", String(DishDB.DOMINANT[dom].name), ACC))


func _fmt(key: String, kind: String, v: float) -> String:
	if kind == "cd" or kind == "kills":
		if v <= 0.0 or v >= 999.0:
			return "—"
		return ("every %ds" if kind == "cd" else "every %d kills") % int(v)
	if is_zero_approx(v):
		return "—"
	match kind:
		"pct":
			return "%+d%%" % int(round(v))
		"dps":
			return "%d/s" % int(v)
	return "%+d" % int(v) if v == floorf(v) else "%+.1f" % v


func _tone(key: String, v: float) -> Color:
	if is_zero_approx(v) or v >= 999.0:
		return DIM
	if key.ends_with("_cd") or key == "heal_every":
		return GOOD
	var good := v > 0.0
	if key in NEG:
		good = not good
	return GOOD if good else BAD


func _title(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override(&"font_size", UISkin.fs(26))
	l.add_theme_color_override(&"font_color", ACC)
	return l


func _row(name: String, val: String, col: Color) -> Control:
	var h := HBoxContainer.new()
	var a := Label.new()
	a.text = name
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.add_theme_font_size_override(&"font_size", UISkin.fs(19))
	a.add_theme_color_override(&"font_color", TXT if col != DIM else DIM)
	var b := Label.new()
	b.text = val
	b.add_theme_font_size_override(&"font_size", UISkin.fs(19))
	b.add_theme_color_override(&"font_color", col)
	h.add_child(a)
	h.add_child(b)
	return h
