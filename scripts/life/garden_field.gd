class_name GardenField
extends Node3D
## Ruộng ngoài làng: hiện đúng các ô vườn của GameState (lưới GARDEN_COLS x hàng).
## Ô trống = đất; mới gieo = mầm; lớn = cây non; chín = cây lạ theo vị (crop_<vị>.png).
## Bấm [E] đứng cạnh ruộng = mở bảng Vườn (gieo / thu hoạch).

@export var spacing := Vector2(1.6, 1.1)
## Chín vị Shock = cụm bắp cao: các ô cạnh nhau ghép thành ruộng bắp.
@export var corn_tex: Texture2D = preload("res://assets/sprites/regions/thunder_corn.png")

var _sprites: Array[Sprite3D] = []


func _ready() -> void:
	var z := InteractZone.new()
	var sh := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var rows := GameState.GARDEN_PLOTS / GameState.GARDEN_COLS
	box.size = Vector3(spacing.x * GameState.GARDEN_COLS + 1.6, 2, spacing.y * rows + 1.6)
	sh.shape = box
	z.add_child(sh)
	add_child(z)
	var soil := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(spacing.x * GameState.GARDEN_COLS + 0.4, spacing.y * rows + 0.6)
	soil.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/garden_furrow.gdshader")
	soil.material_override = sm
	soil.position.y = 0.02
	add_child(soil)
	for i in GameState.GARDEN_PLOTS:
		var s := Sprite3D.new()
		s.set_meta(&"sway", 0.4)
		var c := i % GameState.GARDEN_COLS
		var r := i / GameState.GARDEN_COLS
		s.position = Vector3((c - (GameState.GARDEN_COLS - 1) / 2.0) * spacing.x, 0, (r - (rows - 1) / 2.0) * spacing.y)
		add_child(s)
		_sprites.append(s)
	if "--corn" in OS.get_cmdline_user_args():   # thử: cả vườn bắp chín
		var g: Array = []
		for i in GameState.GARDEN_PLOTS:
			g.append({"f": "shock", "g": GameState.RIPE, "h": "", "q": 0})
		GameState.meta.garden = g
	GameState.garden_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var g: Array = GameState.meta.get("garden", [])
	for i in _sprites.size():
		var p: Dictionary = g[i] if i < g.size() else {}
		var tex: Texture2D = null
		if not p.is_empty():
			var name := "crop_seedling"
			if int(p.g) >= GameState.RIPE and str(p.f) == "shock" and corn_tex:
				name = ""
			elif int(p.g) >= GameState.RIPE:
				name = "crop_" + str(p.f)
			elif int(p.g) >= 1:
				name = "crop_young"
			var path := "res://assets/sprites/life/%s.png" % name
			if name == "":
				tex = corn_tex
			else:
				tex = load(path) if ResourceLoader.exists(path) else load("res://assets/sprites/life/crop_young.png")
		_sprites[i].visible = tex != null
		if tex:
			GroundSprite.apply(_sprites[i], tex)


func prompt() -> String:
	return "[E] Garden"


func interact(_player: Node3D) -> void:
	var v := get_tree().current_scene
	var gd: Node = v.get(&"_garden")
	if gd:
		gd.call(&"open")
