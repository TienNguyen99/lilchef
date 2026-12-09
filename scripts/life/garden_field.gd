class_name GardenField
extends Node3D
## Ruộng ngoài làng, chơi ngay trên ruộng (không mở bảng):
## - đứng gần một ô: ô được viền sáng, [E] = gieo hạt đang chọn / thu hoạch khi chín.
## - đứng trong ruộng: hiện thanh hạt giống dưới màn hình; kéo hạt thả thẳng xuống ô đất, bấm hạt = chọn.
## Ô trống = đất; mới gieo = mầm; lớn = cây non; chín = cây theo vị (crop_<vị>.png, Shock = cụm bắp).
## Cây lớn sau mỗi chuyến thám hiểm, 2 nấc là chín. Animation ở scenes/life/garden_plot.tscn.

const PLOT_SCENE := preload("res://scenes/life/garden_plot.tscn")
const REACH := 1.3

@export var spacing := Vector2(1.6, 1.1)
## Chín vị Shock = cụm bắp cao: các ô cạnh nhau ghép thành ruộng bắp.
@export var corn_tex: Texture2D = preload("res://assets/world/regions/sprites/thunder_corn.png")

var _plots: Array[Sprite3D] = []
var _player: Node3D
var _focus := -1          # ô đang nhắm (gần người chơi, hoặc dưới chuột khi kéo hạt)
var _drag_focus := -1
var _sel := ""            # hạt đang chọn
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _bar: CanvasLayer
var _seed_row: HBoxContainer
var _catch: Control
var _tip: Label


func _ready() -> void:
	var rows := GameState.GARDEN_PLOTS / GameState.GARDEN_COLS
	var z := InteractZone.new()
	var sh := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(spacing.x * GameState.GARDEN_COLS + 1.6, 2, spacing.y * rows + 1.6)
	sh.shape = box
	z.add_child(sh)
	add_child(z)
	z.player_entered.connect(func(_t): _player = get_tree().get_first_node_in_group(&"player") as Node3D; _show_bar(true))
	z.player_exited.connect(func(_t): _player = null; _show_bar(false))
	var soil := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(spacing.x * GameState.GARDEN_COLS + 0.4, spacing.y * rows + 0.6)
	soil.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/garden_furrow.gdshader")
	soil.material_override = sm
	soil.position.y = 0.02
	add_child(soil)
	# viền ô đang nhắm
	_mark = MeshInstance3D.new()
	var mp := PlaneMesh.new()
	mp.size = spacing * Vector2(0.92, 0.9)
	_mark.mesh = mp
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.albedo_color = Color(1, 1, 1, 0.22)
	_mark.material_override = _mark_mat
	_mark.position.y = 0.04
	_mark.visible = false
	add_child(_mark)
	for i in GameState.GARDEN_PLOTS:
		var s: Sprite3D = PLOT_SCENE.instantiate()
		s.set_meta(&"sway", 0.4)
		s.position = _plot_pos(i)
		add_child(s)
		_plots.append(s)
	if "--corn" in OS.get_cmdline_user_args():   # thử: cả vườn bắp chín
		var g: Array = []
		for i in GameState.GARDEN_PLOTS:
			g.append({"f": "shock", "g": GameState.RIPE, "h": "", "q": 0} if i < 10 else {})
		GameState.meta.garden = g
		GameState.meta.seeds = {"boom": 3, "spicy": 2, "shock@1": 1}
	if "--garden-demo" in OS.get_cmdline_user_args():   # thử animation: gieo 1 ô, thu 1 ô
		get_tree().create_timer(2.9, true, false, true).timeout.connect(func(): plant_at(11, "boom"); harvest_at(7))
	_build_bar()
	GameState.garden_changed.connect(_refresh)
	_refresh()


func _plot_pos(i: int) -> Vector3:
	var rows := GameState.GARDEN_PLOTS / GameState.GARDEN_COLS
	var c := i % GameState.GARDEN_COLS
	var r := i / GameState.GARDEN_COLS
	return Vector3((c - (GameState.GARDEN_COLS - 1) / 2.0) * spacing.x, 0, (r - (rows - 1) / 2.0) * spacing.y)


func _plot(i: int) -> Dictionary:
	var g: Array = GameState.meta.get("garden", [])
	return g[i] if i >= 0 and i < g.size() else {}


func _tex_for(p: Dictionary) -> Texture2D:
	if p.is_empty():
		return null
	if int(p.g) >= GameState.RIPE and str(p.f) == "shock" and corn_tex:
		return corn_tex
	var name := "crop_seedling"
	if int(p.g) >= GameState.RIPE:
		name = "crop_" + str(p.f)
	elif int(p.g) >= 1:
		name = "crop_young"
	var path := "res://assets/world/life/%s.png" % name
	return load(path) if ResourceLoader.exists(path) else load("res://assets/world/life/crop_young.png")


func _refresh() -> void:
	for i in _plots.size():
		var p := _plot(i)
		var tex := _tex_for(p)
		var s := _plots[i]
		s.visible = tex != null
		if tex:
			GroundSprite.apply(s, tex)
		var an: AnimationPlayer = s.get_node(^"Anim")
		var ripe := not p.is_empty() and int(p.g) >= GameState.RIPE
		if ripe and an.current_animation != &"ripe" and not an.is_playing():
			an.play(&"ripe")
		elif not ripe and an.current_animation == &"ripe":
			an.play(&"RESET")
	_fill_bar()


# =================================================================== NHẮM Ô
func _process(_d: float) -> void:
	var f := _drag_focus
	if f < 0 and _player:
		f = _nearest(Vector2(_player.global_position.x, _player.global_position.z), REACH)
	if f != _focus:
		_focus = f
		_mark.visible = f >= 0
		if f >= 0:
			_mark.position = Vector3(_plot_pos(f).x, 0.04, _plot_pos(f).z)
	if _focus >= 0:
		var p := _plot(_focus)
		var ok := (p.is_empty() and _seed_to_plant() != "") or (not p.is_empty() and int(p.g) >= GameState.RIPE)
		_mark_mat.albedo_color = Color(0.7, 1, 0.5, 0.3) if ok else Color(1, 1, 1, 0.14)


## Ô gần điểm (toạ độ thế giới xz) nhất trong bán kính r, -1 nếu không có
func _nearest(wp: Vector2, r: float) -> int:
	var best := -1
	var bd := r
	for i in _plots.size():
		var q := to_global(_plot_pos(i))
		var d := Vector2(q.x, q.z).distance_to(wp)
		if d < bd:
			bd = d
			best = i
	return best


## Ô dưới con trỏ chuột (chiếu tia xuống mặt đất y = 0)
func _plot_under_mouse() -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return -1
	var m := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(m)
	var n := cam.project_ray_normal(m)
	if absf(n.y) < 0.001:
		return -1
	var t := (global_position.y - o.y) / n.y
	var hit := o + n * t
	return _nearest(Vector2(hit.x, hit.z), maxf(spacing.x, spacing.y) * 0.6)


# =================================================================== GIEO / THU
func _seed_to_plant() -> String:
	var s: Dictionary = GameState.meta.get("seeds", {})
	if _sel != "" and int(s.get(_sel, 0)) > 0:
		return _sel
	var best := ""
	for k in s:
		if best == "" or int(s[k]) > int(s[best]):
			best = k
	return best


func _seed_name(k: String) -> String:
	var f := GameState.seed_flavor(k)
	return (DishDB.FLAVORS[f].name if DishDB.FLAVORS.has(f) else f) + " Seed"


func plant_at(i: int, k: String) -> bool:
	if i < 0 or k == "" or not GameState.plant(i, k):
		return false
	_sel = k
	var an: AnimationPlayer = _plots[i].get_node(^"Anim")
	an.stop()
	an.play(&"pop")
	FX.play(self, "dust_land", to_global(_plot_pos(i)))
	return true


func harvest_at(i: int) -> void:
	var p := _plot(i)
	if p.is_empty() or int(p.g) < GameState.RIPE:
		return
	# cây bóng: bật lên, loé trắng rồi tan; cây thật đổi về đất ngay
	var ghost: Sprite3D = PLOT_SCENE.instantiate()
	add_child(ghost)
	ghost.position = _plot_pos(i)
	GroundSprite.apply(ghost, _tex_for(p))
	var an: AnimationPlayer = ghost.get_node(^"Anim")
	an.animation_finished.connect(func(_n): ghost.queue_free())
	an.play(&"harvest")
	var f := str(p.f)
	var col: Color = DishDB.FLAVORS[f].color if DishDB.FLAVORS.has(f) else Color.WHITE
	var at := to_global(_plot_pos(i))
	if ResourceLoader.exists("res://scenes/fx/flavor_%s.tscn" % f):
		FX.play(self, "flavor_" + f, at + Vector3(0, 0.4, 0))
	FX.play(self, "dust_land", at, Vector3.ZERO, col)
	var got := GameState.harvest(i)
	for k in got:
		var tex: Texture2D = Icons.ui("star") if k == "star" else Icons.flavor(k)
		var nm: String = "Star" if k == "star" else (DishDB.FLAVORS[k].name if DishDB.FLAVORS.has(k) else k)
		GameState.loot(tex, nm, int(got[k]), col)


func prompt() -> String:
	if _focus < 0:
		return "Walk onto a plot" if GameState.meta.get("seeds", {}).size() > 0 else "Seeds drop in runs"
	var p := _plot(_focus)
	if p.is_empty():
		var k := _seed_to_plant()
		return "[E] Plant %s" % _seed_name(k) if k != "" else "No seeds  ·  they drop in runs"
	if int(p.g) >= GameState.RIPE:
		return "[E] Harvest"
	var why := GameState.grow_block(str(p.f))
	if why != "":
		return "Paused  ·  %s" % why   # sai mùa / giờ / khí hậu
	return "Growing  %d/%d runs" % [int(p.g), GameState.RIPE]


func interact(_player_node: Node3D) -> void:
	if _focus < 0:
		return
	var p := _plot(_focus)
	if p.is_empty():
		plant_at(_focus, _seed_to_plant())
	elif int(p.g) >= GameState.RIPE:
		harvest_at(_focus)


# =================================================================== THANH HẠT GIỐNG
func _build_bar() -> void:
	_bar = CanvasLayer.new()
	_bar.layer = 6
	_bar.visible = false
	add_child(_bar)
	# lớp hứng thả: chỉ chặn chuột khi đang kéo hạt
	_catch = _DropCatch.new()
	_catch.field = self
	_catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	_catch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_catch)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -178
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override(&"separation", 6)
	_bar.add_child(box)
	_tip = Label.new()
	_tip.text = "Drag a seed onto the soil"
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.add_theme_font_size_override(&"font_size", UISkin.fs(14))
	_tip.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.06))
	_tip.add_theme_constant_override(&"outline_size", 4)
	box.add_child(_tip)
	_seed_row = HBoxContainer.new()
	_seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_seed_row.add_theme_constant_override(&"separation", 8)
	box.add_child(_seed_row)


func _show_bar(on: bool) -> void:
	if _bar:
		_bar.visible = on
		_fill_bar()


func _fill_bar() -> void:
	if _seed_row == null:
		return
	for c in _seed_row.get_children():
		c.queue_free()
	var s: Dictionary = GameState.meta.get("seeds", {})
	_tip.text = "Drag a seed onto the soil" if not s.is_empty() else "No seeds yet  ·  beasts drop them in runs"
	var cur := _seed_to_plant()
	for k in s:
		var f := GameState.seed_flavor(k)
		var slot: IconSlot = preload("res://scenes/ui/icon_slot.tscn").instantiate()
		slot.slot_size = 64
		slot.tex = Icons.flavor(f)
		slot.tint = (Color(1, 0.9, 0.4) if k == cur else (DishDB.FLAVORS[f].color if DishDB.FLAVORS.has(f) else Color.WHITE))
		slot.badge = "x%d" % int(s[k]) + ("★".repeat(GameState.seed_q(k)))
		slot.drag_payload = {"seed": k}
		var key: String = k
		slot.pressed.connect(func(): _sel = key; _fill_bar())
		RichTip.attach(slot, func(): return {"title": _seed_name(key), "body": "Drag onto an empty plot. Ripe after 2 runs."})
		_seed_row.add_child(slot)


class _DropCatch extends Control:
	var field: GardenField

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_BEGIN:
			var d: Variant = get_viewport().gui_get_drag_data()
			if d is Dictionary and d.has("seed"):
				mouse_filter = Control.MOUSE_FILTER_STOP
		elif what == NOTIFICATION_DRAG_END:
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			field._drag_focus = -1

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		if not (data is Dictionary and data.has("seed")):
			return false
		var i := field._plot_under_mouse()
		field._drag_focus = i
		return i >= 0 and field._plot(i).is_empty()

	func _drop_data(_at: Vector2, data: Variant) -> void:
		field.plant_at(field._drag_focus, String(data.seed))
		field._drag_focus = -1
