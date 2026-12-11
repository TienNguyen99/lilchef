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
## Hình pixel của nhà (để trống = assets/world/village/sprites/<id>.png nếu có; không có thì dùng mesh cũ)
@export var art: Texture2D
@export_multiline var desc := ""
## Giá nâng từng cấp (số phần tử = cấp tối đa)
@export var costs: Array[int] = [40, 90, 160]
## Vật liệu mái + cờ (mỗi nhà một màu)
@export var roof_material: Material:
	set(v):
		roof_material = v
		_apply_roof()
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
	if "--built" in OS.get_cmdline_user_args():   # thử: xem mọi nhà đã xây
		return maxi(1, GameState.building_level(id))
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
	# không phóng to sprite theo cấp: cấp hiện bằng nhãn + chi tiết mở theo min_level
	_house.scale = Vector3.ONE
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
	tw.tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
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
## Lều bếp: tiếng lửa củi lách tách lặp lại (thả file vào assets/audio/sfx/fire_crackle.ogg / .mp3 / .wav là có)
func _fire_sound() -> void:
	if id != "kitchen" or Engine.is_editor_hint() or _house.get_node_or_null("Crackle"):
		return
	for ext in ["ogg", "mp3", "wav"]:
		var p: String = "res://assets/audio/sfx/fire_crackle." + ext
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


## Nhà 3D HD-2D (để trống = scenes/hd2d/house_<id>.tscn nếu có; không có thì dùng hình pixel)
@export var model: PackedScene


func _apply_model() -> bool:
	var scn := model
	if scn == null:
		var p := "res://scenes/hd2d/house_%s.tscn" % id
		if ResourceLoader.exists(p):
			scn = load(p)
	if scn == null:
		return false
	for n in _house.get_children():
		if n is MeshInstance3D or n is GPUParticles3D or n is Sprite3D or n.name == "ChimneySmoke":
			n.visible = false
	var inst := _house.get_node_or_null("Model") as Node3D
	if inst == null:
		inst = scn.instantiate()
		inst.name = "Model"
		_house.add_child(inst)
		# va chạm theo đúng nền nhà
		var fp: Vector2 = inst.get_meta(&"footprint", Vector2(3.2, 2.6))
		var box := BoxShape3D.new()
		box.size = Vector3(fp.x, 3.0, fp.y)
		_shape.shape = box
	inst.visible = true
	if _season() == "winter":
		_snow_roof(inst)
	_fire_sound()
	return true


## Mùa đông: mái phủ tuyết (texture PixelLab assets/world/textures/hd2d/winter/snow_<mái>.png)
func _snow_roof(inst: Node3D) -> void:
	var roof := str(inst.get_meta(&"roof", "thatch")).trim_prefix("roof_")
	var p := "res://assets/world/textures/hd2d/winter/snow_%s.png" % roof
	if not ResourceLoader.exists(p):
		return
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(p)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (1.0 / 1.152)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	for n in ["RoofFront", "RoofBack"]:
		var mi := inst.get_node_or_null(n) as MeshInstance3D
		if mi:
			mi.material_override = m


## Làng 2D (2026-12-09): nhà là sprite (assets/world/village/sprites/<id>.png); bật để dùng lại mô hình 3D cũ.
@export var use_model := false
## Khối lát (tools/build_stacks.py): có thì trạm hiện bằng khối voxel thay ảnh phẳng
@export var stack: Texture2D
@export var stack_slices := 1
## Miệng ống khói của khối (mét, so với gốc trạm; build_stacks.py in ra "smoke=..."), 0 = không khói
@export var stack_smoke := Vector3.ZERO


func _apply_art() -> void:
	if use_model and _apply_model():
		return
	if stack:
		for n in _house.get_children():   # nhà mesh cũ, ảnh phẳng, khói theo ảnh: tắt hết
			if n is MeshInstance3D or n is GPUParticles3D or n is Sprite3D or n.name == "ChimneySmoke":
				n.visible = false
		var vs := _house.get_node_or_null("Stack") as VoxelStack
		if vs == null:
			vs = VoxelStack.new()
			vs.name = "Stack"
			vs.slices = stack_slices
			vs.strip = stack
			_house.add_child(vs)
		vs.visible = true
		var sm := _house.get_node_or_null("StackSmoke") as Node3D
		if sm == null and stack_smoke != Vector3.ZERO:
			sm = SMOKE.instantiate()
			sm.name = "StackSmoke"
			_house.add_child(sm)
			sm.position = stack_smoke
		if sm:
			sm.visible = true
		_fire_sound()
		return
	var tex := art
	if tex == null:
		# lều vẽ tay theo mùa (tools/gen_village.py): <id>_<mùa>.png, không có thì <id>.png
		for p in ["res://assets/world/village/sprites/%s_%s.png" % [id, _season()], "res://assets/world/village/sprites/%s.png" % id]:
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
		_house.add_child(spr)
	# nhà 84px ở 0.036 (~3 m), chân chạm đất như chef (GroundSprite)
	GroundSprite.apply(spr, tex)
	_fire_sound()
	spr.position = Vector3.ZERO
	spr.visible = true
	_place_smoke(tex)


const SMOKE := preload("res://scenes/fx/chimney_smoke.tscn")
## Nhà có ống khói (bếp, lò rèn): khói GPUParticles3D bốc ra từ đỉnh ống khói trên hình.
const CHIMNEY_IDS := ["kitchen", "forge"]


func _place_smoke(tex: Texture2D) -> void:
	var old := _house.get_node_or_null("ChimneySmoke")
	if not id in CHIMNEY_IDS:
		if old:
			old.queue_free()
		return
	var img := tex.get_image()
	if img == null:
		return
	var r := img.get_used_rect()
	# đỉnh hình (ống khói / hơi khói vẽ sẵn): tâm các pixel ở hàng trên cùng
	var y0 := r.position.y
	var xs := 0.0
	var cnt := 0
	for x in range(r.position.x, r.end.x):
		if img.get_pixel(x, y0).a > 0.5:
			xs += x
			cnt += 1
	if cnt == 0:
		return
	var w := img.get_width()
	var dx := (xs / cnt - w / 2.0) * GroundSprite.PX
	var dy := (r.end.y - y0) * GroundSprite.PX
	# sprite là billboard: đặt theo trục ngang/dọc của camera để khói khớp đỉnh ống khói trên hình
	var right := Vector3.RIGHT
	var up := Vector3.UP
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		right = cam.global_basis.x
		up = cam.global_basis.y
	var smoke: Node3D = old if old else SMOKE.instantiate()
	if not old:
		smoke.name = "ChimneySmoke"
		_house.add_child(smoke)
	smoke.global_position = _house.global_position + right * dx + up * dy
