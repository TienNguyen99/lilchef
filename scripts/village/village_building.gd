@tool
class_name VillageBuilding
extends Node3D
## Một nhà trong làng. Mọi thông số chỉnh trong Inspector; hình dáng chỉnh trong scene building.tscn.
## Cấp 0 = khoảnh đất trống (node Plot), cấp 1+ = ngôi nhà (node House) lớn dần,
## cấp 2 hiện thêm mái hiên + thùng hàng, cấp 3 cắm cờ.
## Kéo "Preview Level" trong Inspector để xem trước từng cấp ngay trong editor.

## Mã nhà, khớp với GameState.meta.buildings (kitchen / forge / pantry / market)
@export var id := "kitchen"
@export var display_name := "Chef's Kitchen"
## Icon nổi trên nhà (để trống = assets/icons/buildings/<id>.svg)
@export var icon: Texture2D
## Hình pixel của nhà (để trống = assets/sprites/village/<id>.png nếu có; không có thì dùng mesh cũ)
@export var art: Texture2D
@export_multiline var desc := ""
## Giá nâng từng cấp (số phần tử = cấp tối đa)
@export var costs: Array[int] = [40, 90, 160]
## Vật liệu mái + cờ (mỗi nhà một màu)
@export var roof_material: Material:
	set(v):
		roof_material = v
		_apply_roof()
## Mỗi cấp nhà to thêm bao nhiêu (3 cấp đầu), sau đó to chậm lại
@export var grow_per_level := 0.13
@export_range(0, 7) var preview_level := 1:
	set(v):
		preview_level = v
		if Engine.is_editor_hint() and is_inside_tree():
			show_level(v)

@onready var _plot: Node3D = $Plot
@onready var _house: Node3D = $House
@onready var _label: Label3D = $Label
@onready var _icon: Sprite3D = $Icon
@onready var _light: OmniLight3D = $Light
@onready var _shape: CollisionShape3D = $House/Collider/Shape


func _ready() -> void:
	_apply_roof()
	show_level(preview_level if Engine.is_editor_hint() else level())


func level() -> int:
	return GameState.building_level(id)


func max_level() -> int:
	return costs.size()


func next_cost() -> int:
	var lv := level()
	return costs[lv] if lv < costs.size() else -1


## Hiện đúng phần hình của một cấp.
func show_level(lv: int) -> void:
	if not is_node_ready():
		return
	_plot.visible = lv == 0
	_house.visible = lv > 0
	_light.visible = lv > 0
	_shape.disabled = lv == 0
	var s := 1.0 + grow_per_level * mini(lv - 1, 2) + 0.04 * maxi(lv - 3, 0)
	_house.scale = Vector3.ONE * maxf(s, 1.0)
	for n in _house.find_children("*", "Node3D", false):
		var need := int(n.get_meta(&"min_level", 1))
		n.visible = lv >= need
	_apply_art()
	_label.text = "%s%s" % [display_name, ("  Lv%d" % lv) if lv > 0 else "\n(empty plot)"]
	_label.modulate = Color(1, 0.92, 0.75) if lv > 0 else Color(0.85, 0.85, 0.85)
	_label.position.y = 4.6 if lv > 0 else 2.2
	_icon.texture = icon if icon else Icons.building(id)
	_icon.modulate = _label.modulate
	_icon.position.y = _label.position.y + (0.75 if lv > 0 else 0.95)


## Hiệu ứng vừa xây / nâng cấp: nảy lên + bụi.
func play_build_fx() -> void:
	show_level(level())
	scale = Vector3(0.6, 0.2, 0.6)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 1.08, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_property(self, "scale", Vector3.ONE, 0.15)
	var root := get_tree().current_scene
	FX.sparks(root, global_position + Vector3.UP * 1.5, Color(1, 0.85, 0.5), 40, 5.0, 0.6)
	FX.sparks(root, global_position + Vector3.UP * 0.3, Color(0.7, 0.6, 0.5), 30, 3.0, 0.8, true)
	GameState.shake(0.35)


func _apply_roof() -> void:
	if not is_inside_tree() or roof_material == null:
		return
	for path in ["House/Roof", "House/Awning", "House/Flag/Cloth"]:
		var mi := get_node_or_null(path) as MeshInstance3D
		if mi:
			mi.material_override = roof_material


## Có hình pixel thì ẩn mesh nhà, hiện một Sprite3D đứng thay.
## Lều bếp: tiếng lửa củi lách tách lặp lại (thả file vào assets/sfx/fire_crackle.ogg / .mp3 / .wav là có)
func _fire_sound() -> void:
	if id != "kitchen" or Engine.is_editor_hint() or _house.get_node_or_null("Crackle"):
		return
	for ext in ["ogg", "mp3", "wav"]:
		var p: String = "res://assets/sfx/fire_crackle." + ext
		if ResourceLoader.exists(p):
			var a := AudioStreamPlayer3D.new()
			a.name = "Crackle"
			var st: AudioStream = load(p)
			if "loop" in st:
				st.set(&"loop", true)
			a.stream = st
			a.unit_size = 4.0
			a.max_distance = 18.0
			a.volume_db = -6.0
			a.autoplay = true
			a.position = Vector3(1.3, 0.3, 0.6)
			_house.add_child(a)
			return


func _season() -> String:
	var gs := get_node_or_null(^"/root/GameState")
	return gs.season() if gs and not Engine.is_editor_hint() else "summer"


func _apply_art() -> void:
	var tex := art
	if tex == null:
		# lều vẽ tay theo mùa (tools/gen_village.py): <id>_<mùa>.png, không có thì <id>.png
		for p in ["res://assets/sprites/village/%s_%s.png" % [id, _season()], "res://assets/sprites/village/%s.png" % id]:
			if ResourceLoader.exists(p):
				tex = load(p)
				break
	if tex == null:
		return
	for n in _house.get_children():
		if n is MeshInstance3D or n is GPUParticles3D:
			n.visible = false
	var spr := _house.get_node_or_null("Art") as Sprite3D
	if spr == null:
		spr = Sprite3D.new()
		spr.name = "Art"
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.shaded = false
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.pixel_size = 0.045
		_house.add_child(spr)
	spr.texture = tex
	_fire_sound()
	spr.position = Vector3(0, tex.get_height() * spr.pixel_size * 0.45, 0)
	spr.visible = true
