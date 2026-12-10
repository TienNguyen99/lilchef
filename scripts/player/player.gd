class_name Player
extends CharacterBody3D
## Đầu bếp thợ săn. Di chuyển 8 hướng, combo chém 3 nhát, lăn né.
## Hoạt ảnh do AnimationTree (state machine) điều khiển:
##   idle <-> run tự chuyển bằng advance_expression "is_moving"
##   attack_1 -> attack_2 -> attack_3 bằng playback.travel() khi bấm nối combo
##   roll / hurt bằng playback.start(), tự về idle khi hết hoạt ảnh.

@export var move_speed := 5.2
@export var acceleration := 45.0
@export var roll_speed := 12.0
@export var roll_cooldown := 0.35
@export var invuln_time := 0.9
## Thời điểm (giây) trong đòn chém mà bấm tiếp sẽ nối combo
@export var combo_window := 0.12

@onready var sprite: Sprite3D = $Sprite3D
@onready var anim_tree: AnimationTree = $AnimationTree
@onready var hitbox: Area3D = $Hitbox
@onready var light: SpotLight3D = $SpotLight3D

var playback: AnimationNodeStateMachinePlayback
var mat: ShaderMaterial

## Đọc bởi advance_expression trong AnimationTree
var is_moving := false
var facing := Vector3.BACK  # (0,0,1) = nhìn về camera
var input_locked := false
## Bị xúc tu ghim (Abyssal Squid): đứng yên tại chỗ nhưng vẫn chém / xoay hướng được
var pinned := false
var dead := false

var _roll_dir := Vector3.RIGHT
var _roll_cd := 0.0
## Dash theo lượt: mặc định 3, hồi dần (món Corn Churros +lượt). dash_charges là số thực (phần lẻ = đang hồi).
const DASH_BASE := 3
const DASH_RECHARGE := 1.6
var dash_max := DASH_BASE
var dash_charges := float(DASH_BASE)
## Giáp (món Frost Brûlée): mỗi tấm đỡ 1 đòn trước khi mất tim; 8 giây không bị đánh thì mọc lại 1 tấm.
const ARMOR_REGEN := 8.0
## Khiên ban đầu: mỗi tấm chặn trọn 1 đòn, hồi lại sau ARMOR_REGEN giây
const BASE_ARMOR := 2
var armor_max := 0
var armor := 0
var _armor_t := 0.0
var _attack_buffered := false
var _invuln := 0.0
var _flash := 0.0
var _combo_step := 0
## Nhát chém hiện tại có phải do một cú BẤM mới (không phải giữ chuột lặp lại)?
## Chỉ cú bấm mới mới tiến một bước Chuỗi Nấu; giữ chuột = băm thường, không nhảy bước.
var swing_fresh := false
var _press_queued := false
## Hồi chiêu ngắn sau nhát kết combo: không spam chém liền mạch mãi
const COMBO_RECOVER := 0.32
var _recover_until := 0.0
var _prev_state: StringName = &""
## Chuột di chuyển gần đây -> nhắm theo trỏ chuột; dùng phím/tay cầm -> theo hướng đi
var _mouse_used_t := -99.0

## Combo riêng của từng vũ khí. speed = tốc độ hoạt ảnh. steps = từng nhát:
## [sát thương, tầm, lực hất, lao người]. Nhát CUỐI của combo mới ra chiêu Chuỗi Nấu;
## các nhát trước là đòn thường của vũ khí -> muốn lên bước 1-2-3-4-5 phải đánh trọn combo.
const WEAPON_FEEL := {
	# Dao Phay: 3 nhát băm nhanh, gọn, hất nhẹ
	"cleaver": {"speed": 1.15, "steps": [[0.8, 1.0, 0.4, 2.5], [0.8, 1.0, 0.4, 2.5], [1.3, 1.15, 1.0, 4.0]]},
	# Chảo Gang: 2 cú nặng, chậm, rộng, hất xa
	"pan": {"speed": 0.72, "steps": [[1.5, 1.4, 1.3, 1.5], [2.3, 1.6, 2.2, 3.0]]},   # đại kiếm 40 px (~2 m): tầm theo lưỡi
	# Xiên: 3 cú đâm dài, mỗi cú lao người tới
	"spear": {"speed": 0.9, "steps": [[0.9, 1.65, 0.5, 5.5], [0.9, 1.65, 0.5, 5.5], [1.5, 1.95, 1.2, 8.5]]},   # giáo 48 px (~2.4 m)
	# Muôi: 2 cú quét rộng
	"ladle": {"speed": 0.85, "steps": [[1.1, 1.25, 0.8, 2.0], [1.7, 1.45, 1.5, 2.5]]},
	# Dao Sushi: 3 nhát cực nhanh, nhẹ, gần như không hất (đúng nhịp mới đau)
	"sushi": {"speed": 1.45, "steps": [[0.6, 0.85, 0.15, 3.0], [0.6, 0.85, 0.15, 3.0], [1.0, 0.95, 0.4, 6.0]]},
}


static func weapon_feel(w: String) -> Dictionary:
	return WEAPON_FEEL.get(w, WEAPON_FEEL.cleaver)


## Hệ số của nhát thứ `step` (1..n) với vũ khí w: {dmg, reach, knock, lunge, finisher}
static func step_feel(w: String, step: int) -> Dictionary:
	var st: Array = weapon_feel(w).steps
	var k := clampi(step, 1, st.size()) - 1
	var s: Array = st[k]
	return {"dmg": s[0], "reach": s[1], "knock": s[2], "lunge": s[3], "finisher": k == st.size() - 1}


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_mouse_used_t = Time.get_ticks_msec() * 0.001


## Điểm trỏ chuột trên mặt đất (y = 0). Không có camera thì trả về trước mặt.
func mouse_ground() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return global_position + facing * 3.0
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) < 0.001:
		return global_position + facing * 3.0
	var hit := o + d * (-o.y / d.y)
	return Vector3(hit.x, 0.0, hit.z)


## Hướng ra đòn: theo trỏ chuột nếu đang dùng chuột, không thì theo hướng di chuyển
func aim_dir(dir: Vector3) -> Vector3:
	if is_local() and Time.get_ticks_msec() * 0.001 - _mouse_used_t < 4.0:
		var v := mouse_ground() - global_position
		v.y = 0.0
		if v.length() > 0.2:
			return v.normalized()
	return dir.normalized() if dir.length() > 0.1 else facing

## --- chơi qua mạng
## Id người chơi sở hữu nhân vật này (1 = chủ phòng)
@export var peer_id := 1
## Đồng bộ qua MultiplayerSynchronizer: vị trí, hướng, trạng thái hoạt ảnh
var net_pos := Vector3.ZERO
var net_anim: StringName = &"idle"
## Vệt sáng lưỡi dao + tia lửa + hạt lửa
var slash_fx: SlashFX

const ATTACK_STATES := [&"attack_1", &"attack_2", &"attack_3"]

## --- vũ khí (dụng cụ bếp): mang 2 cái, Q để đổi tay
signal weapon_changed
## Hệ sát thương: đòn thường của dụng cụ mang hệ này (cộng chỉ số nhỏ khi đang cầm, RunBuild.set_element).
const ELEMENTS := {
	"cut": {"name": "Cut", "color": Color(0.9, 0.9, 0.95), "stats": {"crit": 10}, "text": "+10% crit"},
	"fire": {"name": "Fire", "color": Color(1.0, 0.45, 0.2), "stats": {"burn_dps": 4}, "text": "hits burn 4/s"},
	"ice": {"name": "Ice", "color": Color(0.55, 0.85, 1.0), "stats": {"slow_on_hit": 15}, "text": "hits chill 15%"},
	"shock": {"name": "Lightning", "color": Color(1.0, 0.9, 0.3), "stats": {"shock_chain": 1}, "text": "hits zap +1"},
	"blast": {"name": "Blast", "color": Color(1.0, 0.6, 0.3), "stats": {"boom_chance": 10}, "text": "10% hits explode"},
}
## attack: cách đánh, ngắn (đòn chính · phím phụ)
const WEAPON_INFO := {
	"cleaver": {"name": "Hoanh Dao", "icon": "", "element": "cut",
		"attack": "Hold: cuts speed up to x2 · full rhythm: Flurry"},
	"pan": {"name": "Greatsword", "icon": "", "element": "fire",
		"attack": "Hits build Heat · full Heat: Slam · Alt: guard + reflect"},
	"shaker": {"name": "Throwing Axe", "icon": "", "element": "shock",
		"attack": "Hold to charge, release to throw · leaves a shock field"},
	"spear": {"name": "Spear", "icon": "", "element": "shock",
		"attack": "Thrust pierces a line, skewers 8 · Alt: long throw, weak point x2, pins to walls"},
	"ladle": {"name": "Guan Dao", "icon": "", "element": "blast",
		"attack": "Sweeps leave war-cry zones (heal, speed) · Alt: ignite them"},
	"sushi": {"name": "Katana", "icon": "", "element": "ice",
		"attack": "Slash on the beat: PERFECT x2.2 · Alt: dash slice"},
	"rolling_pin": {"name": "War Hammer", "icon": "", "element": "blast",
		"attack": "Hold: charge grows and pulls · release: smash · Alt: roll"},
	"whisk": {"name": "Meteor Hammer", "icon": "", "element": "ice",
		"attack": "Hold to spin, pulls and lifts · release: frost ring · Alt: trap"},
	"blowtorch": {"name": "Fire Lance", "icon": "", "element": "fire",
		"attack": "Hold: flame beam · release in green: x2 · Alt: sweep"},
	"pepper_mill": {"name": "Throwing Darts", "icon": "", "element": "fire",
		"attack": "Hold: darts speed up to 12/s · Alt: dart fan"},
}
## 4 dụng cụ giữ-chuột: không chém theo hoạt ảnh, mỗi cái một kiểu giữ riêng
const HOLD_TOOLS := ["rolling_pin", "whisk", "blowtorch", "pepper_mill"]
## thời gian đang giữ chuột (< 0 = không giữ) và nhịp gửi đòn lên chủ phòng
var tool_hold := -1.0
var _tool_tick := 0.0
## Cán Bột: cục bột lăn trước mặt, to dần
var dough_r := 0.0
var _dough: MeshInstance3D
## Phới Lồng: mức xoáy 1..3
var whisk_lv := 0
var _swirl: MeshInstance3D
## Đèn Khò: nhiệt 0..100, quá 100 là quá nhiệt (khoá 1.5 giây)
var torch_heat := 0.0
var torch_over := 0.0
var _beam: MeshInstance3D
## Cối Xay Tiêu: số hạt đã bắn (mỗi 8 hạt = 1 bước Chuỗi Nấu), tốc độ xay
var mill_shots := 0
var mill_rpm := 0.0
var _mill_acc := 0.0
var weapons: Array[String] = ["cleaver", "cleaver"]
var weapon_idx := 0
## Chảo Gang: nhiệt chảo 0..100, đầy thì nhát sau là Đập Chảo
var pan_heat := 0.0
## Bình Lắc: thời gian đang lắc (< 0 = không lắc)
var shake_t := -1.0
## Chảo Gang: đang giơ chảo đỡ
var guarding := false
var _last_hit_time := -10.0
@onready var _weapon_label: Sprite3D = $WeaponIcon
## Vị trí + cỡ gốc của icon dụng cụ (lấy từ scene), code chỉ rung / phóng to quanh đó
var _icon_pos := Vector3(0.4, 0.75, 0.05)
var _icon_px := 0.0015
## Vũ khí cầm tay kiểu Terraria: chuôi ở tay, xoay theo hướng ngắm, chém quét cung, xiên đâm thẳng.
## Art vũ khí vẽ chéo 45° (chuôi dưới trái, mũi trên phải).
const SWING_THRUST := ["spear", "sushi"]
const SWING_HEAVY := ["pan", "rolling_pin", "ladle"]
var _swing_dir := 1.0     # đảo chiều mỗi nhát (trên xuống / dưới lên): slash_a / slash_b
## Góc vũ khí so với hướng ngắm (độ) và độ đâm tới (m). Do WeaponAnim ghi, WeaponTree chọn state:
## hold, hold_thrust, slash_a/b, heavy_a/b, thrust. Chỉnh nhịp vung trong player.tscn.
@export var swing_angle := 35.0
@export var swing_reach := 0.0
## 1 = vũ khí đeo sau lưng, 0 = đang cầm vung (WeaponAnim ghi: vung xong giữ một nhịp rồi bay về lưng)
@export var sheath := 1.0
## Đổi tay (Q): 1 -> 0 trong state "swap", hai dụng cụ trên lưng đổi chỗ cho nhau
@export var swap_k := 0.0
## Dụng cụ phụ (tay kia) đeo chéo trên lưng
@onready var _weapon_back: Sprite3D = $WeaponBack
@onready var _swing_pb: AnimationNodeStateMachinePlayback = $WeaponTree.get(&"parameters/playback")
## Dao Phay "Nhịp Băm": giữ chuột thì băm nhanh dần; thả rồi bấm lại ngay = Băm Nát
var chop_hold := 0.0
var chop_count := 0
var _chop_release := -10.0
var anim_speed := 1.0
## Dao Sushi "Nhịp Chuẩn": vạch nhịp dưới chân, bấm đúng nhịp = chí mạng chắc chắn
const BEAT := 0.5
const BEAT_WINDOW := 0.1
var sushi_perfect := false
var _beat_ring: MeshInstance3D
var _dash_t := 0.0
## hồi chiêu của nút phụ (Shift / LB): ném xâu, khuấy nồi, lướt thái
var _alt_cd := 0.0
## vũng nước dùng: chạy nhanh hơn
var speed_mult := 1.0
## Trong làng: không chém, chỉ đi lại / né / tương tác
var peaceful := false


func _enter_tree() -> void:
	if not GameState.net_mode:
		return
	set_multiplayer_authority(peer_id)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop in [":net_pos", ":facing", ":net_anim", ":is_moving", ":dead"]:
		var path := NodePath("." + prop)
		cfg.add_property(path)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	sync.replication_config = cfg
	sync.replication_interval = 1.0 / 30.0
	add_child(sync)


## Nơi gắn hiệu ứng (không gắn vào node cha, vì khi chơi mạng node cha là danh sách người chơi)
func _fx_root() -> Node:
	return get_tree().current_scene


func is_local() -> bool:
	return not GameState.net_mode or is_multiplayer_authority()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():   # kiểm thử: --spawn=x,z
		if a.begins_with("--spawn="):
			var v := a.trim_prefix("--spawn=").split_floats(",")
			global_position = Vector3(v[0], global_position.y, v[1])
	add_to_group(&"player")
	net_pos = global_position
	slash_fx = SlashFX.new()
	add_child(slash_fx)
	# icon dụng cụ trên đầu: node WeaponIcon trong player.tscn (kéo vị trí / Pixel Size trong editor)
	_icon_pos = _weapon_label.position
	_icon_px = _weapon_label.pixel_size
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weapons="):
			var parts := a.trim_prefix("--weapons=").split(",")
			if parts.size() == 2:
				weapons = [parts[0], parts[1]]
	_update_weapon_label()
	_hold_pose(weapon())
	_build_beat_ring()
	# tự tua hoạt ảnh để Dao Phay băm nhanh dần được
	anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	motion_mode = MOTION_MODE_FLOATING
	mat = (sprite.material_override as ShaderMaterial).duplicate(true)
	sprite.material_override = mat   # mỗi người chơi một bản (hướng sprite / nháy riêng)
	playback = anim_tree.get("parameters/playback")
	GameState.hp_changed.emit(GameState.hp, GameState.max_hp)


func _physics_process(delta: float) -> void:
	if not is_local():
		anim_tree.advance(delta)
		_remote_update(delta)
		_dash_fx(delta)
		return
	anim_tree.advance(delta * anim_speed)
	_alt_cd -= delta
	var state: StringName = playback.get_current_node()
	var input := Vector2.ZERO
	if not input_locked and not dead:
		input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var dir := IsoRoom.input_to_world(Vector3(input.x, 0.0, input.y))

	_roll_cd -= delta
	_invuln -= delta
	_tick_dash_armor(delta)

	if _dash_t > 0.0:
		_dash_t -= delta
		state = &"dash"
	match state:
		&"dash":
			velocity = facing * 24.0
		&"roll":
			velocity = _roll_dir * roll_speed
		&"hurt":
			velocity = velocity.move_toward(Vector3.ZERO, acceleration * 0.5 * delta)
		&"attack_1", &"attack_2", &"attack_3":
			# vừa chạy vừa chém: giữ nguyên tốc độ chạy, hướng chém giữ theo lúc vung
			velocity = velocity.move_toward(dir * move_speed * speed_mult, acceleration * delta)
		_:
			# chém / giữ dụng cụ / lắc bình không làm chậm; chỉ đỡ đòn (guard) mới chậm
			var spd := move_speed * speed_mult
			if guarding:
				spd *= 0.35
			velocity = velocity.move_toward(dir * spd, acceleration * delta)
			if dir.length() > 0.1:
				facing = dir.normalized()

	if pinned:
		velocity = Vector3.ZERO
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

	is_moving = dir.length() > 0.1 and not dead and not pinned
	_update_dir_sprite()
	hitbox.rotation.y = atan2(-facing.z, facing.x)

	if not input_locked and not dead:
		_handle_combat(state, dir, delta)
	_update_weapon_visual(delta)

	# hiệu ứng nháy khi bất tử sau khi trúng đòn
	_flash = move_toward(_flash, 0.0, delta * 5.0)
	mat.set_shader_parameter("flash_amount", _flash)
	if _invuln > 0.0 and state != &"roll":
		sprite.visible = fmod(_invuln, 0.12) > 0.05
	else:
		sprite.visible = true
	_dash_fx(delta)
	# hào quang buff
	var glow := 0.0
	var glow_col := Color.BLACK
	if GameState.has_buff(&"thunder_blade"):
		glow = 0.6
		glow_col = Color(0.4, 0.8, 1.0)
	if GameState.has_buff(&"blast_step"):
		glow = 0.6
		glow_col = glow_col.lerp(Color(1.0, 0.4, 0.2), 0.5) if glow_col != Color.BLACK else Color(1.0, 0.4, 0.2)
	mat.set_shader_parameter("glow_amount", glow)
	mat.set_shader_parameter("glow_color", glow_col)
	net_pos = global_position
	net_anim = playback.get_current_node()


## Nhân vật của người khác: trượt mượt tới vị trí nhận được, phát đúng hoạt ảnh.
func _remote_update(delta: float) -> void:
	global_position = global_position.lerp(net_pos, 1.0 - exp(-18.0 * delta))
	_update_dir_sprite()
	if net_anim != &"" and playback.get_current_node() != net_anim:
		playback.start(net_anim)
	light.shadow_enabled = false


## Sprite 8 hướng: mỗi hướng một sheet cùng bố cục 6x7 (assets/characters/chef/chef_<hướng>.png),
## AnimationPlayer vẫn đặt frame như cũ, ở đây chỉ đổi texture theo hướng nhìn.
const DIR_NAMES := ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
var _dir_tex: Array[Texture2D] = []
var _dir_idx := -1


func _update_dir_sprite() -> void:
	if IsoRoom.active:
		_iso_sprite()
		return
	if _dir_tex.is_empty():
		if _dir_idx == -1:
			_dir_idx = -2
			for n in DIR_NAMES:
				var path := "res://assets/characters/chef/chef_%s.png" % n
				if not ResourceLoader.exists(path):
					_dir_tex.clear()
					break
				_dir_tex.append(load(path))
		if _dir_tex.is_empty():
			if absf(facing.x) > 0.1:
				sprite.flip_h = facing.x < 0.0
			return
	var a := atan2(facing.x, facing.z)
	var idx := posmod(int(round(a / (PI / 4.0))), 8)
	if idx == _dir_idx:
		return
	_dir_idx = idx
	var tex := _dir_tex[idx]
	sprite.flip_h = false
	sprite.texture = tex
	mat.set_shader_parameter("sprite_texture", tex)
	if mat.next_pass is ShaderMaterial:
		(mat.next_pass as ShaderMaterial).set_shader_parameter("sprite_texture", tex)


## Phòng iso: đầu bếp isometric 8 hướng (assets/demo_iso/chef_iso.png, tools/build_chef_iso.py: 33 cột x 8 hàng
## ô 68 px: cột 0 đứng, 1-8 đi, 9-16 vung cận chiến, 17-24 ném, 25-32 lướt; hàng Đ, ĐN, N, TN, T, TB, B, ĐB theo
## hướng MÀN HÌNH). Động tác dùng chung cho mọi vũ khí: cận chiến = vung, đánh xa = ném. Trúng đòn: nháy trắng.
## Hướng nhìn tính sau khi bỏ góc xoay camera iso. Sheet có mặt vẽ sẵn nên tắt mắt và áo choàng vẽ bằng code.
const CHEF_ISO := "res://assets/demo_iso/chef_iso.png"
var _iso_on := false
var _iso_t := 0.0
## động tác đang chiếu: 0 không, 1 vung, 2 ném, 3 lướt; thời gian đã chiếu / tổng
var _iso_act := 0
var _iso_act_t := 0.0
var _iso_act_len := 0.4
var _iso_state: StringName = &""
const ISO_RANGED := ["pepper_mill", "shaker"]


## Đánh xa (ném chai, phi đao, phóng giáo): chiếu động tác ném thay cho vung.
func iso_throw() -> void:
	_iso_act = 2
	_iso_act_t = 0.0
	_iso_act_len = 0.4


func _iso_sprite() -> void:
	if not _iso_on:
		_iso_on = true
		var tex: Texture2D = load(CHEF_ISO)
		sprite.texture = tex
		sprite.hframes = 33
		sprite.vframes = 8
		sprite.offset = Vector2(0, 34 - 12)   # chân hình (đáy hình ~ y 55 trong ô 68) chạm đất
		mat.set_shader_parameter("sprite_texture", tex)
		if mat.next_pass is ShaderMaterial:
			(mat.next_pass as ShaderMaterial).set_shader_parameter("sprite_texture", tex)
		for n in [^"Sprite3D/Eyes", ^"Cloak"]:
			var nd := get_node_or_null(n) as Node3D
			if nd:
				nd.visible = false
				nd.process_mode = Node.PROCESS_MODE_DISABLED
	sprite.flip_h = false
	var f := facing.rotated(Vector3.UP, -IsoRoom.YAW)   # hướng trên màn hình
	var row := posmod(roundi(atan2(f.z, f.x) / (PI / 4.0)), 8)
	var dt := get_physics_process_delta_time()
	_iso_t += dt
	var st: StringName = playback.get_current_node() if playback else &""
	if st != _iso_state:
		_iso_state = st
		if String(st).begins_with("attack") and not (_iso_act == 2 and _iso_act_t < 0.1):
			_iso_act = 2 if weapon() in ISO_RANGED else 1
			_iso_act_t = 0.0
			_iso_act_len = 0.42 / maxf(anim_speed, 0.3)
		elif st == &"roll":
			_iso_act = 3
			_iso_act_t = 0.0
			_iso_act_len = 0.36
	if _iso_act > 0:
		_iso_act_t += dt
		if _iso_act_t >= _iso_act_len:
			_iso_act = 0
	var moving := is_moving if is_local() else net_anim == &"run"
	var col := 1 + int(_iso_t * 10.0) % 8 if moving else 0
	if _iso_act == 1 and _swing_pb:
		# vung: khung thân đi theo đúng tiến độ quét của vũ khí (WeaponTree) -> vung tới đâu, lưỡi tới đó
		var node := String(_swing_pb.get_current_node())
		var ln := _swing_pb.get_current_length()
		if not node.begins_with("hold") and ln > 0.0:
			var pr := _swing_pb.get_current_play_position() / ln
			col = 9 + mini(int(pr * 8.0), 7)
		else:
			_iso_act = 0
	elif _iso_act > 0:
		col = 1 + _iso_act * 8 + mini(int(_iso_act_t / _iso_act_len * 8.0), 7)
	sprite.frame = row * 33 + col


## Biểu cảm mắt (scripts/fx/chef_eyes.gd): sleepy / happy / round / dot / closed, giữ trong `hold` giây.
func emote(face: String, hold := 1.2) -> void:
	var eyes := sprite.get_node_or_null(^"Eyes")
	if eyes:
		eyes.call(&"set_face", face, hold)


func weapon() -> String:
	return weapons[weapon_idx]


## Lượt dash + giáp: tối đa lấy từ build của ván (DishDB: stat "dash", "armor"), hồi theo thời gian.
func _tick_dash_armor(delta: float) -> void:
	var hg := _horde_game()
	var b: RunBuild = hg.get(&"build") if hg else null
	var rate := 1.0
	if b:
		dash_max = DASH_BASE + int(b.stat("dash"))
		rate = 1.0 + b.stat("dash_slow") / 100.0
		var am := BASE_ARMOR + int(b.stat("armor"))
		if am > armor_max:
			armor += am - armor_max  # vừa ăn món giáp: có ngay tấm mới
		armor_max = am
		armor = mini(armor, armor_max)
	if dash_charges < dash_max:
		dash_charges = minf(dash_charges + delta / (DASH_RECHARGE * rate), float(dash_max))
	else:
		dash_charges = float(dash_max)
	if armor < armor_max:
		_armor_t += delta
		if _armor_t >= ARMOR_REGEN:
			_armor_t = 0.0
			armor += 1


func _horde_game() -> Node:
	return get_tree().get_first_node_in_group(&"horde_game")


func _handle_combat(state: StringName, dir: Vector3, delta := 0.016) -> void:
	if peaceful:
		_dodge_input(state, dir)
		return
	# mỗi nhân vật chỉ cầm 1 vũ khí: không còn phím đổi (Q)
	var w := weapon()
	guarding = w == "pan" and Input.is_action_pressed(&"guard") and (state == &"idle" or state == &"run")
	if Input.is_action_just_pressed(&"guard") and w != "pan" and _alt_cd <= 0.0 and state != &"hurt":
		_alt_action(w, dir)
	_cleaver_rhythm(w, delta)
	if w == "shaker":
		_shaker_input(state, dir, delta)
	elif w in HOLD_TOOLS:
		_tool_input(w, state, dir, delta)
	elif not guarding:
		_melee_input(state, dir)
	_dodge_input(state, dir)


## Dao Phay: giữ chuột băm nhanh dần (tối đa x2 sau 2 giây). Thả rồi bấm lại trong 0.35 giây = Băm Nát.
func _cleaver_rhythm(w: String, delta: float) -> void:
	if w != "cleaver":
		chop_hold = 0.0
		anim_speed = float(weapon_feel(w).speed)
		return
	var now := Time.get_ticks_msec() / 1000.0
	if Input.is_action_just_pressed(&"attack") and now - _chop_release < 0.35 and chop_count >= 3:
		_mince()
	if Input.is_action_pressed(&"attack"):
		chop_hold += delta
	elif chop_hold > 0.0:
		chop_hold = 0.0
		_chop_release = now
	if not Input.is_action_pressed(&"attack") and now - _chop_release > 0.35:
		chop_count = 0
	# giữ lâu băm nhanh dần, nhưng chỉ tới +30% (trước đây x2 -> spam không ai lại gần được)
	anim_speed = float(weapon_feel("cleaver").speed) + minf(chop_hold / 2.0, 1.0) * 0.3


## Băm Nát: một nhát nặng, sức mạnh theo số nhát vừa băm.
func _mince() -> void:
	var n := mini(chop_count, 24)
	chop_count = 0
	_chop_release = -10.0
	var hg := _horde_game()
	var at := global_position + facing * 0.9
	FX.damage_number(_fx_root(), global_position, "MINCE x%d!" % n, Color(1, 0.5, 0.4), true)
	FX.slash(_fx_root(), global_position + facing * 0.3, facing, 2.6, false, Color(1, 0.55, 0.45))
	FX.slash(_fx_root(), global_position + facing * 0.5, facing, 2.2, true, Color(1, 0.8, 0.7))
	slash_fx.swing(global_position + facing * 0.15, facing, 2.2, false, Color(1, 0.6, 0.5), 1.0, 260.0)
	FX.sparks(_fx_root(), at + Vector3.UP * 0.5, Color(1, 0.5, 0.4), 30, 7.0, 0.4)
	GameState.shake(0.3 + n * 0.015)
	if hg:
		hg.weapon_action(&"mince", at, facing, n)


## Nút phụ (Shift / LB) theo dụng cụ: Xiên Nướng ném cả xâu, Muôi Lẩu khuấy nồi, Dao Sushi lướt thái.
func _alt_action(w: String, dir: Vector3) -> void:
	var hg := _horde_game()
	if dir.length() > 0.1:
		facing = dir.normalized()
	match w:
		"spear":
			_alt_cd = 0.9
			FX.play(_fx_root(), "spear_thrust", global_position, facing)
			FX.damage_number(_fx_root(), global_position, "KEBAB LANCE!", Color(1, 0.7, 0.35), true)
			GameState.shake(0.3)
			if hg:
				iso_throw()
				hg.weapon_action(&"spear_throw", global_position, facing, 0)
		"ladle":
			_alt_cd = 1.5
			FX.sparks(_fx_root(), global_position + Vector3.UP * 0.6, Color(1, 0.85, 0.5), 20, 3.0, 0.5)
			FX.damage_number(_fx_root(), global_position, "STIR!", Color(1, 0.85, 0.5), true)
			GameState.shake(0.2)
			if hg:
				hg.weapon_action(&"ladle_stir", global_position, facing, 0)
		"rolling_pin":
			# ném cán bột lăn dọc mặt đất như quả bowling
			_alt_cd = 1.1
			FX.streak(_fx_root(), global_position + Vector3.UP * 0.3,
					global_position + facing * 7.0 + Vector3.UP * 0.3, Color(0.92, 0.83, 0.67))
			FX.damage_number(_fx_root(), global_position, "PIN BOWL!", Color(1.0, 0.85, 0.6), true)
			GameState.shake(0.25)
			if hg:
				hg.weapon_action(&"pin_bowl", global_position, facing, 0)
		"whisk":
			# thả một cơn lốc kem đứng yên 4 giây, hút quái vào
			_alt_cd = 3.0
			FX.damage_number(_fx_root(), global_position, "WHIPPED VORTEX!", Color(1.0, 0.9, 1.0), true)
			GameState.shake(0.2)
			if hg:
				hg.weapon_action(&"whisk_trap", global_position + facing * 3.0, facing, 0)
		"blowtorch":
			# quét lửa nửa vòng, xả bớt nhiệt
			_alt_cd = 1.4
			torch_heat = maxf(torch_heat - 35.0, 0.0)
			FX.slash(_fx_root(), global_position + facing * 0.4, facing, 3.0, false, Color(1.0, 0.55, 0.15))
			slash_fx.swing(global_position + facing * 0.2, facing, 2.8, false, Color(1.0, 0.5, 0.1), 1.0, 220.0)
			GameState.shake(0.25)
			if hg:
				hg.weapon_action(&"torch_sweep", global_position, facing, 0)
		"pepper_mill":
			# vặn mạnh cối: một đám mây tiêu dày trước mặt
			_alt_cd = 2.2
			FX.sparks(_fx_root(), global_position + facing * 2.5 + Vector3.UP * 0.6, Color(0.25, 0.22, 0.2), 40, 2.5, 0.9, true)
			FX.damage_number(_fx_root(), global_position, "PEPPER CLOUD!", Color(0.9, 0.8, 0.6), true)
			if hg:
				hg.weapon_action(&"pepper_cloud", global_position + facing * 2.5, facing, 0)
		"sushi":
			_alt_cd = 1.0
			_dash_t = 0.22
			_invuln = maxf(_invuln, 0.35)
			var from := global_position
			FX.slash(_fx_root(), from + facing * 2.6, facing, 2.8, false, Color(0.85, 0.95, 1.0))
			slash_fx.swing(from + facing * 1.5, facing, 2.6, false, Color(0.85, 0.95, 1.0), 0.2, 40.0)
			GameState.shake(0.2)
			if hg:
				hg.weapon_action(&"sushi_dash", from, facing, 0)


## Vạch nhịp của Dao Sushi: vòng sáng thu nhỏ dần, chạm chân = đúng nhịp.
func _build_beat_ring() -> void:
	_beat_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	tm.rings = 32
	tm.ring_segments = 4
	_beat_ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 0.95, 1.0, 0.6)
	_beat_ring.material_override = m
	_beat_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beat_ring.position.y = 0.05
	_beat_ring.scale = Vector3(1, 0.1, 1)
	_beat_ring.visible = false
	add_child(_beat_ring)


## 0 = đúng nhịp, 0.5 = lệch xa nhất (tính theo phần nhịp)
func beat_offset() -> float:
	var ph := fmod(Time.get_ticks_msec() / 1000.0, BEAT) / BEAT
	return minf(ph, 1.0 - ph)


func on_beat() -> bool:
	return beat_offset() * BEAT <= BEAT_WINDOW


## Bình Lắc: giữ chuột để lắc (3 mức lực), thả ra để ném chai.
func _shaker_input(state: StringName, dir: Vector3, delta: float) -> void:
	var can := state == &"idle" or state == &"run"
	if Input.is_action_pressed(&"attack") and can:
		if shake_t < 0.0:
			shake_t = 0.0
		shake_t += delta
	elif shake_t >= 0.0:
		facing = aim_dir(dir)
		_throw_bottle(shake_level())
		shake_t = -1.0


## Chỗ chai rơi: đúng trỏ chuột (lắc càng lâu ném càng xa, tối đa max_dist), không dùng chuột thì ném thẳng trước mặt
func _throw_target(max_dist: float) -> Vector3:
	var to := global_position + facing * max_dist
	if is_local() and Time.get_ticks_msec() * 0.001 - _mouse_used_t < 4.0:
		var m := mouse_ground()
		var v := m - global_position
		v.y = 0.0
		to = global_position + v.limit_length(max_dist)
		if v.length() < 1.2:
			to = global_position + facing * 1.2
	to.y = 0.0
	return to


func shake_level() -> int:
	if shake_t < 0.0:
		return 0
	return 1 + (1 if shake_t >= 0.35 else 0) + (1 if shake_t >= 0.8 else 0)


func _throw_bottle(level: int) -> void:
	var dist: float = [3.5, 5.0, 6.5][level - 1]
	var from := global_position + Vector3(facing.x * 0.3, 1.0, facing.z * 0.3)
	var to := _throw_target(dist)
	iso_throw()
	playback.travel(&"attack_3")
	_last_hit_time = Time.get_ticks_msec() / 1000.0
	var b := Bottle.throw(_fx_root(), from, to, level)
	var hg := _horde_game()
	if hg and is_local():
		var f := facing
		b.landed.connect(func(pos: Vector3): hg.request_throw(pos, f, level))


# ------------------------------------------------------------------ 4 dụng cụ giữ-chuột
func _tool_input(w: String, state: StringName, dir: Vector3, delta: float) -> void:
	var can := state == &"idle" or state == &"run"
	var hg := _horde_game()
	torch_over -= delta
	if tool_hold < 0.0:
		torch_heat = maxf(torch_heat - 28.0 * delta, 0.0)
		mill_rpm = maxf(mill_rpm - 3.0 * delta, 0.0)
	var holding := Input.is_action_pressed(&"attack") and can
	if w == "blowtorch" and torch_over > 0.0:
		holding = false
	if holding:
		if dir.length() > 0.1:
			facing = dir.normalized()
		if tool_hold < 0.0:
			tool_hold = 0.0
			_tool_tick = 0.0
			dough_r = 0.35
			mill_shots = 0
		tool_hold += delta
		_tool_tick -= delta
		match w:
			"rolling_pin": _pin_hold(delta, hg)
			"whisk": _whisk_hold(delta, hg)
			"blowtorch": _torch_hold(delta, hg)
			"pepper_mill": _mill_hold(delta, hg)
	elif tool_hold >= 0.0:
		_tool_release(w, hg)


func _tool_release(w: String, hg: Node) -> void:
	_last_hit_time = Time.get_ticks_msec() / 1000.0
	match w:
		"rolling_pin":
			# thả: cục bột đập bẹp mọi thứ quanh nó -> Cán Dẹt
			var at := _dough_at()
			FX.play(_fx_root(), "flour_puff", at)
			FX.debris(_fx_root(), at, 6, dough_r + 0.8, Color(0.9, 0.8, 0.6))
			GameState.shake(0.2 + dough_r * 0.25)
			GameState.hitstop(0.05)
			playback.travel(&"attack_3")
			if hg and is_local():
				hg.request_custom("rolling_pin", at, facing, 0.8 + dough_r * 0.9, dough_r + 0.8)
		"whisk":
			# thả: vòng kem văng ra -> Đánh Bông
			var lv := maxi(whisk_lv, 1)
			FX.play(_fx_root(), "cream_puff", global_position)
			FX.sparks(_fx_root(), global_position + Vector3.UP * 0.6, Color(1, 0.95, 1), 20 + lv * 8, 5.0, 0.5)
			GameState.shake(0.12 + lv * 0.06)
			playback.travel(&"attack_3")
			if hg and is_local():
				hg.request_custom("whisk", global_position, facing, 0.6 + 0.3 * lv, 1.8 + lv * 0.4)
		"blowtorch":
			# thả trong vùng nhiệt vàng (55..90) = Khò Bùng: lửa bùng mạnh hơn hẳn
			var perfect := torch_heat >= 55.0 and torch_heat <= 90.0
			var at := global_position + facing * 2.2
			if perfect:
				FX.play(_fx_root(), "blue_flame", at)
				FX.damage_number(_fx_root(), global_position, "FLARE!", Color(0.6, 0.8, 1.0), true)
				GameState.hitstop(0.06)
				GameState.shake(0.35)
			else:
				FX.play(_fx_root(), "flavor_spicy", at)
				GameState.shake(0.15)
			if hg and is_local():
				hg.request_custom("blowtorch", at, facing, 1.7 if perfect else 0.8, 2.2)
			torch_heat *= 0.5
	tool_hold = -1.0
	whisk_lv = 0


## Cán Bột: cục bột lăn trước mặt, to dần, hút quái xung quanh vào cục bột.
func _pin_hold(delta: float, hg: Node) -> void:
	dough_r = minf(dough_r + delta * 0.3, 1.1)
	if _tool_tick <= 0.0:
		_tool_tick = 0.25
		var at := _dough_at()
		FX.sparks(_fx_root(), at, Color(0.95, 0.85, 0.65), 4, 2.0, 0.3)
		if hg:
			hg.weapon_action(&"pin_roll", at, facing, int(dough_r * 100.0))


func _dough_at() -> Vector3:
	var at := global_position + facing * (0.8 + dough_r)
	at.y = 0.0
	return at


## Phới Lồng: quay càng lâu xoáy càng mạnh (3 mức), hút quái vào quanh mình.
func _whisk_hold(_delta: float, hg: Node) -> void:
	var lv := 1 + (1 if tool_hold >= 0.6 else 0) + (1 if tool_hold >= 1.4 else 0)
	if lv > whisk_lv and whisk_lv > 0:
		FX.damage_number(_fx_root(), global_position + Vector3.UP * 0.3, "WHIP %d" % lv, Color(1, 0.9, 1), false)
	whisk_lv = lv
	if _tool_tick <= 0.0:
		_tool_tick = 0.3
		if hg:
			hg.weapon_action(&"whisk_spin", global_position, facing, lv)


## Đèn Khò: phun lửa thẳng, nhiệt tăng dần. Quá 100 là quá nhiệt.
func _torch_hold(delta: float, hg: Node) -> void:
	torch_heat += 38.0 * delta
	if torch_heat >= 100.0:
		torch_heat = 0.0
		torch_over = 1.5
		tool_hold = -1.0
		FX.sparks(_fx_root(), global_position + Vector3.UP * 0.8, Color(0.5, 0.5, 0.5), 30, 2.0, 1.0, true)
		FX.damage_number(_fx_root(), global_position, "OVERHEAT!", Color(1.0, 0.4, 0.3), true)
		GameState.shake(0.2)
		return
	if _tool_tick <= 0.0:
		_tool_tick = 0.15
		var tip := global_position + facing * 4.5 + Vector3.UP * 0.5
		FX.sparks(_fx_root(), tip, Color(1.0, 0.6, 0.2), 6, 3.0, 0.3)
		if hg:
			hg.weapon_action(&"torch_beam", global_position, facing, int(torch_heat))


## Cối Xay Tiêu: xay càng lâu bắn càng nhanh (3 -> 12 hạt/giây). Mỗi 8 hạt = 1 bước Chuỗi Nấu.
func _mill_hold(delta: float, hg: Node) -> void:
	mill_rpm = minf(mill_rpm + delta / 1.5, 1.0)
	_mill_acc += delta * (3.0 + 9.0 * mill_rpm)
	if _tool_tick > 0.0:
		return
	_tool_tick = 0.1
	var n := int(_mill_acc)
	if n <= 0:
		return
	_mill_acc -= n
	for k in n:
		var spread := facing.rotated(Vector3.UP, randf_range(-0.06, 0.06))
		_tracer(global_position + Vector3.UP * 0.6 + facing * 0.4, global_position + spread * 7.0 + Vector3.UP * 0.5)
	if hg:
		hg.weapon_action(&"pepper", global_position, facing, n)
	var before := mill_shots / 8
	mill_shots += n
	if mill_shots / 8 > before:
		_last_hit_time = Time.get_ticks_msec() / 1000.0
		FX.sparks(_fx_root(), global_position + facing * 2.5 + Vector3.UP * 0.6, Color(0.3, 0.25, 0.2), 16, 3.0, 0.5, true)
		GameState.shake(0.1)
		if hg and is_local():
			hg.request_custom("pepper_mill", global_position + facing * 2.5, facing, 0.7, 2.0)


## Vệt hạt tiêu bay: một sợi mảnh tối màu loé lên rồi tắt.
func _tracer(from: Vector3, to: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var ln := from.distance_to(to)
	bm.size = Vector3(0.09, 0.09, ln)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.9)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx_root().add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.look_at(to, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.16)
	tw.tween_callback(mi.queue_free)


## Hình ảnh lúc giữ: cục bột, vòng xoáy kem, luồng lửa.
func _tool_visuals(w: String) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var on_pin := w == "rolling_pin" and tool_hold >= 0.0
	var on_whisk := w == "whisk" and tool_hold >= 0.0
	var on_torch := w == "blowtorch" and tool_hold >= 0.0
	if on_pin and _dough == null:
		_dough = _make_vis(SphereMesh.new(), Color(0.95, 0.85, 0.65), 0.0)
	if on_whisk and _swirl == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 1.0
		_swirl = _make_vis(tm, Color(1.0, 0.85, 1.0, 0.32), 0.4)
	if on_torch and _beam == null:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.22, 4.5)
		_beam = _make_vis(bm, Color(1.0, 0.6, 0.2, 0.8), 2.5)
	if _dough:
		_dough.visible = on_pin
		if on_pin:
			var d := dough_r * 2.0
			_dough.global_position = _dough_at() + Vector3.UP * dough_r
			_dough.scale = Vector3(d, d, d)
			_dough.rotation.z = -t * 6.0
	if _swirl:
		_swirl.visible = on_whisk
		if on_whisk:
			var s := 1.4 + whisk_lv * 0.45
			_swirl.global_position = global_position + Vector3.UP * (0.3 + 0.1 * sin(t * 9.0))
			_swirl.scale = Vector3(s, 0.25, s)
			_swirl.rotation.y = t * (6.0 + whisk_lv * 4.0)
	if _beam:
		_beam.visible = on_torch
		if on_torch:
			var h := torch_heat / 100.0
			var gold := torch_heat >= 55.0 and torch_heat <= 90.0
			var col := Color(0.55, 0.75, 1.0, 0.85) if gold else Color(1.0, 0.65 - 0.3 * h, 0.2, 0.8)
			var m: StandardMaterial3D = _beam.material_override
			m.albedo_color = col
			m.emission = Color(col.r, col.g, col.b)
			var flick := 1.0 + 0.15 * sin(t * 40.0)
			_beam.global_position = global_position + facing * 2.55 + Vector3.UP * 0.55
			_beam.look_at(_beam.global_position + facing, Vector3.UP)
			_beam.scale = Vector3(flick * (1.0 + h), flick * (1.0 + h), 1.0)


func _make_vis(mesh: Mesh, col: Color, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = Color(col.r, col.g, col.b)
		m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	return mi


func _melee_input(state: StringName, dir: Vector3) -> void:
	# giữ nút chém (chuột trái / J) là chém liên tục: combo 1-2-3 rồi lặp lại
	# Dao Sushi: giữ vẫn chém được, nhưng chỉ cú BẤM đúng nhịp mới chí mạng chắc chắn
	var sushi := weapon() == "sushi"
	var pressed := Input.is_action_pressed(&"attack")
	if Input.is_action_just_pressed(&"attack"):
		_press_queued = true
	if sushi and Input.is_action_just_pressed(&"attack"):
		sushi_perfect = on_beat()
		if sushi_perfect:
			FX.damage_number(_fx_root(), global_position + Vector3.UP * 0.4, "PERFECT!", Color(0.7, 1.0, 1.0), false)
			(_beat_ring.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 1)
	var now := Time.get_ticks_msec() * 0.001
	if _prev_state in ATTACK_STATES and not state in ATTACK_STATES:
		_recover_until = now + COMBO_RECOVER  # vừa hết combo: thở một nhịp
	_prev_state = state
	if pressed and now >= _recover_until:
		if state == &"idle" or state == &"run":
			facing = aim_dir(dir)
			_combo_step = 1
			swing_fresh = _press_queued
			_press_queued = false
			playback.travel(&"attack_1")
			velocity = facing * float(step_feel(weapon(), 1).lunge)
		elif state in ATTACK_STATES:
			_attack_buffered = true

	# nối combo
	if _attack_buffered and state in ATTACK_STATES:
		var pos := playback.get_current_play_position()
		if state == &"attack_1" and pos >= combo_window:
			_attack_buffered = false
			_next_attack(&"attack_2", dir)
		elif state == &"attack_2" and pos >= combo_window:
			_attack_buffered = false
			_next_attack(&"attack_3", dir)
	if state == &"idle" or state == &"run":
		_attack_buffered = false
	if not pressed and state != &"idle" and state != &"run" and not state in ATTACK_STATES:
		_press_queued = false
	# vũ khí combo 2 nhát (Chảo, Muôi): không nối sang nhát 3
	if state == &"attack_2" and (weapon_feel(weapon()).steps as Array).size() <= 2:
		_attack_buffered = false


var _was_roll := false
var _dust_t := 0.0
var _sprite_scale0 := Vector3.ZERO


## Lướt: nhân vật tan thành bụi (biến mất), để lại vệt bụi dọc đường lướt, rồi hiện ra ở chỗ dừng
## với một làn bụi tung + dáng vươn dài bật về. Chạy cả với nhân vật của người khác (theo hoạt ảnh roll).
func _dash_fx(delta: float) -> void:
	if _sprite_scale0 == Vector3.ZERO:
		_sprite_scale0 = sprite.scale
	var rolling: bool = playback.get_current_node() == &"roll"
	var p := global_position
	if rolling and not _was_roll:
		FX.play(_fx_root(), "dust_kick", Vector3(p.x, 0.0, p.z), _roll_dir if _roll_dir != Vector3.ZERO else facing)
		_dust_t = 0.0
	if rolling:
		sprite.visible = false
		_weapon_label.visible = false
		_weapon_back.visible = false
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.06
			FX.play(_fx_root(), "dust_trail", Vector3(p.x, 0.0, p.z))
	elif _was_roll:
		sprite.visible = true
		_weapon_label.visible = true
		_weapon_back.visible = true
		FX.play(_fx_root(), "dust_land", Vector3(p.x, 0.0, p.z))
		sprite.scale = _sprite_scale0 * Vector3(0.6, 1.0, 1.0)   # chỉ bóp ngang, không kéo dài (không phóng to pixel)
		create_tween().tween_property(sprite, "scale", _sprite_scale0, 0.22) 				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_was_roll = rolling


func _dodge_input(state: StringName, dir: Vector3) -> void:
	if Input.is_action_just_pressed(&"dodge") and _roll_cd <= 0.0 and dash_charges >= 1.0 \
			and state != &"roll" and state != &"hurt":
		dash_charges -= 1.0
		_roll_dir = dir.normalized() if dir.length() > 0.1 else facing
		facing = _roll_dir
		_roll_cd = roll_cooldown
		_invuln = max(_invuln, 0.3)
		playback.start(&"roll")
		Sfx.play(&"dash", -6.0)
		var hg := get_tree().get_first_node_in_group(&"horde_game")
		if hg:
			hg.on_dodge(global_position)
		if GameState.has_buff(&"blast_step"):
			_blast_step()


func _next_attack(anim: StringName, dir: Vector3) -> void:
	facing = aim_dir(dir)
	swing_fresh = _press_queued
	_press_queued = false
	playback.travel(anim)
	velocity = facing * float(step_feel(weapon(), 3 if anim == &"attack_3" else 2).lunge)


## Gọi từ method track trong AnimationPlayer đúng khung hình lưỡi dao chém xuống.
func _do_hit(damage: int, knockback: float, step: int) -> void:
	var w := weapon()
	if w == "shaker" or w in HOLD_TOOLS:
		return  # Bình Lắc / dụng cụ giữ-chuột đánh lúc giữ/thả, hoạt ảnh chỉ để nhìn
	_last_hit_time = Time.get_ticks_msec() / 1000.0
	if w == "cleaver" and is_local():
		chop_count += 1
	var hg0 := _horde_game()
	if hg0:
		if is_local():
			# Chuỗi Nấu quyết định bước này là gì và dụng cụ nào đánh
			hg0.request_hit(Vector2(global_position.x, global_position.z), Vector2(facing.x, facing.z),
					1.9 if step == 3 else 1.6, float(damage), knockback, step)
		else:
			play_weapon_swing(w, step, false, false)
		return
	var col := Color(0.92, 0.97, 1.0) if step == 3 else Color(0.75, 0.92, 1.0)
	_start_swing(w, false, step == 2)
	var rk := float(step_feel(w, step).reach)   # vệt chém dài theo tầm của vũ khí (đúng độ dài lưỡi)
	FX.slash(_fx_root(), global_position + facing * 0.3, facing,
			(1.9 if step == 3 else 1.5) * rk, step == 2, col)
	slash_fx.swing(global_position + facing * 0.15, facing, (1.75 if step == 3 else 1.4) * rk,
			step == 2, col, 0.2 if step == 3 else 0.0, 200.0 if step == 3 else 150.0)
	if not is_local():
		return  # chỉ máy sở hữu nhân vật mới tính sát thương
	var horde_game := get_tree().get_first_node_in_group(&"horde_game")
	if horde_game:
		horde_game.request_hit(Vector2(global_position.x, global_position.z),
				Vector2(facing.x, facing.z), 1.9 if step == 3 else 1.6, float(damage), knockback, step)
		GameState.shake(0.1 if step < 3 else 0.25)
		return
	var hit_any := false
	var hit_list: Array[Node3D] = []
	for body in hitbox.get_overlapping_bodies():
		if body.has_method(&"take_hit"):
			var d: Vector3 = body.global_position - global_position
			d.y = 0.0
			body.take_hit(damage, d.normalized() * knockback, self)
			FX.hit_burst(_fx_root(), body.global_position + Vector3.UP * 0.6, slash_fx.fire_amount(), not hit_any)
			hit_any = true
			hit_list.append(body)
	if hit_any:
		GameState.hitstop(0.05 if step < 3 else 0.09)
		GameState.shake(0.12 if step < 3 else 0.3)
		if GameState.has_buff(&"thunder_blade"):
			_chain_lightning(hit_list)


## Buff "Lưỡi Sấm": mỗi nhát trúng phóng sét sang tối đa 3 kẻ địch gần đó.
func _chain_lightning(from_list: Array[Node3D]) -> void:
	var src: Node3D = from_list[0]
	var count := 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if count >= 3:
			break
		if e in from_list or not is_instance_valid(e) or e.dead:
			continue
		if e.global_position.distance_to(src.global_position) < 4.5:
			FX.lightning(_fx_root(), src.global_position + Vector3.UP * 0.6,
					e.global_position + Vector3.UP * 0.6, 0.25, 0.8)
			e.take_hit(10, Vector3.ZERO, self)
			count += 1


## Buff "Bước Pháo Hoa": lăn né để lại vụ nổ chỉ gây hại kẻ địch.
func _blast_step() -> void:
	var p := global_position
	FX.explosion(_fx_root(), p, 1.8)
	GameState.shake(0.15)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(p) < 1.8:
			var d: Vector3 = e.global_position - p
			e.take_hit(20, d.normalized() * 6.0, self)


func take_damage(amount: int, from_pos: Vector3) -> void:
	if dead or _invuln > 0.0 or playback.get_current_node() == &"roll":
		return
	emote("round" if guarding else "closed", 0.8)
	if guarding:
		# Chảo Gang đỡ: không mất máu, hất lùi và làm choáng quái xung quanh
		_invuln = 0.35
		FX.damage_number(_fx_root(), global_position, "BLOCK!", Color(0.8, 0.9, 1.0), true)
		FX.sparks(_fx_root(), global_position + facing * 0.4 + Vector3.UP * 0.7, Color(1, 0.9, 0.6), 18, 6.0, 0.25)
		GameState.shake(0.15)
		pan_heat = minf(pan_heat + 15.0, 100.0)
		var hg := _horde_game()
		if hg:
			hg.weapon_action(&"pan_guard", global_position, facing, 0)
		return
	var hg2 := _horde_game()
	if hg2 and hg2.has_method(&"absorb_hit") and hg2.absorb_hit():
		_invuln = 0.5
		FX.damage_number(_fx_root(), global_position, "HONEY!", Color(1.0, 0.75, 0.3), true)
		return
	_armor_t = 0.0
	if armor > 0:
		armor -= 1
		_invuln = 0.6
		FX.damage_number(_fx_root(), global_position, "ARMOR", Color(0.7, 0.85, 1.0), true)
		FX.sparks(_fx_root(), global_position + Vector3.UP * 0.8, Color(0.75, 0.9, 1.0), 14, 5.0, 0.25)
		GameState.shake(0.15)
		return
	GameState.damage_player(amount)
	_invuln = invuln_time
	_flash = 1.0
	var d := global_position - from_pos
	d.y = 0.0
	velocity = d.normalized() * 7.0
	GameState.shake(0.35)
	GameState.hitstop(0.08, 0.1)
	FX.damage_number(_fx_root(), global_position, "-%d" % amount, Color(1.0, 0.35, 0.35), true)
	Sfx.play(&"hurt")
	if GameState.hp <= 0:
		_die()
	else:
		playback.start(&"hurt")


func _die() -> void:
	dead = true
	emote("closed", 999.0)
	playback.start(&"hurt")
	GameState.say("The chef is down... Try again!", Color(1, 0.4, 0.4))
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_method(func(v: float): mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 1.2)
	tw.tween_interval(1.0)
	tw.tween_callback(func():
		var hg := _horde_game()
		if GameState.run_active and hg and multiplayer.get_peers().is_empty():
			hg.call(&"end_run", false)
			return
		GameState.reset_run()
		if GameState.net_mode:
			_respawn()
		else:
			get_tree().reload_current_scene())


## Chơi qua mạng: không tải lại scene, chỉ hồi sinh tại giữa sân.
func _respawn() -> void:
	dead = false
	mat.set_shader_parameter("dissolve", 0.0)
	global_position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	_invuln = 2.0
	playback.start(&"idle")


# =================================================================== VŨ KHÍ
## Chảo Gang: mỗi nhát nóng thêm theo số quái trúng; đầy nhiệt thì nhát này là Đập Chảo.
func _pan_hit() -> void:
	var hg := _horde_game()
	var slam := pan_heat >= 100.0
	var col := Color(1.0, 0.45, 0.15) if slam else Color(0.95, 0.8, 0.6)
	FX.slash(_fx_root(), global_position + facing * 0.3, facing, 2.7 if slam else 2.3, false, col)   # theo lưỡi đại kiếm ~2 m
	slash_fx.swing(global_position + facing * 0.15, facing, 2.6 if slam else 2.2, false, col,
			1.0 if slam else 0.5, 220.0 if slam else 170.0)
	if slam:
		pan_heat = 0.0
		FX.ground_impact(_fx_root(), global_position + facing * 0.8, 3.0, Color(1.0, 0.45, 0.12)); FX.play(_fx_root(), "fire_ring", global_position + facing * 0.8)
		GameState.shake(0.5)
		GameState.hitstop(0.08)
		if hg:
			hg.weapon_action(&"pan_slam", global_position + facing * 0.8, facing, 0)
		return
	GameState.shake(0.18)
	if hg:
		var n: int = hg.horde.enemies_in_arc(Vector2(global_position.x, global_position.z),
				Vector2(facing.x, facing.z), 2.1, 20).size()
		pan_heat = minf(pan_heat + 8.0 + n * 6.0, 100.0)
		hg.weapon_action(&"pan", global_position, facing, 0)


## Đổi tay. Đổi ngay sau một nhát (0.6 giây) thì ra Đòn Đổi Tay của dụng cụ mới.
func _swap_weapon() -> void:
	weapon_idx = 1 - weapon_idx
	shake_t = -1.0
	tool_hold = -1.0
	whisk_lv = 0
	guarding = false
	_update_weapon_label()
	if _swing_pb:
		_swing_pb.start(&"swap", true)   # hai dụng cụ trên lưng đổi chỗ
	weapon_changed.emit()
	var now := Time.get_ticks_msec() / 1000.0
	var hg := _horde_game()
	if now - _last_hit_time < 0.6 and hg:
		_last_hit_time = -10.0
		var w := weapon()
		FX.damage_number(_fx_root(), global_position, "SWAP STRIKE!", Color(1, 0.9, 0.4), true)
		_start_swing(w, false, false)
		FX.slash(_fx_root(), global_position, facing, 2.4, false, Color(1, 0.9, 0.5))
		slash_fx.swing(global_position, facing, 2.0, false, Color(1, 0.9, 0.5), 0.8, 300.0)
		GameState.shake(0.3)
		hg.weapon_action(StringName("swap_" + w), global_position + facing * 0.6, facing, 0)
	else:
		FX.sparks(_fx_root(), global_position + Vector3.UP * 0.9, Color(1, 1, 0.8), 8, 2.0, 0.3)


## Món cầm nhỏ (16px) dời xuống sát tay; vũ khí dài (32px) giữ chuôi ở tay
func _fit_held_icon() -> void:
	pass  # gốc xoay đặt trong _aim_weapon


func _update_weapon_label() -> void:
	if _weapon_label:
		_weapon_label.texture = Icons.weapon_cur_held(weapon())
		_weapon_back.texture = Icons.weapon_cur_held(weapons[1 - weapon_idx])
		_fit_held_icon()


## Hình ảnh: bình rung khi lắc, chảo đỏ dần theo nhiệt, giơ chảo khi đỡ.
func _update_weapon_visual(_delta: float) -> void:
	if not _weapon_label:
		return
	var side := -1.0 if sprite.flip_h else 1.0
	var base := Vector3(_icon_pos.x * side, _icon_pos.y, _icon_pos.z)
	var w := weapon()
	_tool_visuals(w)
	_beat_ring.visible = w == "sushi" and is_local()
	if _beat_ring.visible:
		var off := beat_offset()
		var k := fmod(Time.get_ticks_msec() / 1000.0, BEAT) / BEAT   # 0 -> 1 trong một nhịp
		var sc := lerpf(2.2, 1.0, k)
		_beat_ring.scale = Vector3(sc, 0.1, sc)
		var mat3: StandardMaterial3D = _beat_ring.material_override
		var hot := off * BEAT <= BEAT_WINDOW
		mat3.albedo_color = mat3.albedo_color.lerp(Color(1, 1, 1, 0.95) if hot else Color(0.55, 0.85, 1.0, 0.45), 0.35)
	if w == "shaker" and shake_t >= 0.0:
		var lv := shake_level()
		var t := Time.get_ticks_msec() / 1000.0
		base += Vector3(sin(t * 55.0) * 0.06 * lv, cos(t * 47.0) * 0.05 * lv, 0)
		_weapon_label.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.6, 1.3), lv / 3.0)
		_weapon_label.pixel_size = _icon_px   # không phóng to sprite: tín hiệu bằng màu/rung
	elif w == "cleaver":
		var sp := clampf(anim_speed - 1.0, 0.0, 1.0)
		_weapon_label.modulate = Color(1, 1, 1).lerp(Color(1.8, 0.7, 0.6), sp)
		_weapon_label.pixel_size = _icon_px   # không phóng to sprite: tín hiệu bằng màu/rung
		var t2 := Time.get_ticks_msec() / 1000.0
		base += Vector3(0, sin(t2 * 40.0) * 0.04 * sp, 0)
	elif w == "blowtorch":
		var hh := torch_heat / 100.0
		_weapon_label.modulate = Color(0.6, 0.6, 0.6) if torch_over > 0.0 else Color(1, 1, 1).lerp(Color(2.0, 0.7, 0.3), hh)
		_weapon_label.pixel_size = _icon_px   # không phóng to sprite: tín hiệu bằng màu/rung
	elif w == "pepper_mill" and tool_hold >= 0.0:
		var t3 := Time.get_ticks_msec() / 1000.0
		base += Vector3(sin(t3 * 60.0) * 0.03 * mill_rpm, 0, 0)
		_weapon_label.modulate = Color.WHITE
		_weapon_label.pixel_size = _icon_px   # không phóng to sprite: tín hiệu bằng màu/rung
	elif w == "pan":
		var h := pan_heat / 100.0
		_weapon_label.modulate = Color(1, 1, 1).lerp(Color(2.0, 0.6, 0.3), h)
		_weapon_label.pixel_size = _icon_px   # không phóng to sprite: tín hiệu bằng màu/rung
		if guarding:
			base = Vector3(_icon_pos.x * 0.88 * side, _icon_pos.y - 0.15, 0.3)
	else:
		_weapon_label.modulate = Color.WHITE
		_weapon_label.pixel_size = _icon_px   # không phóng to sprite: tín hiệu bằng màu/rung
	_aim_weapon(base - Vector3(_icon_pos.x * side, _icon_pos.y, _icon_pos.z), _delta)


## rev: cùng cờ reverse truyền cho FX.slash / slash_fx.swing, để lưỡi dao quét đúng chiều vệt chém.
func _start_swing(performer: String, slam := false, rev := false) -> void:
	var st := "thrust"
	if not performer in SWING_THRUST:
		st = ("heavy_" if performer in SWING_HEAVY or slam else "slash_") + ("b" if rev else "a")
	_swing_pb.start(StringName(st), true)


## Về tư thế nghỉ: vũ khí đeo sau lưng
func _hold_pose(w: String) -> void:
	if _swing_pb:
		_swing_pb.start(&"hold_thrust" if w in SWING_THRUST else &"hold", true)


## Đang dùng dụng cụ kiểu giữ (lắc, đỡ, giữ chuột): cầm trên tay, không đeo lưng.
func _tool_in_use() -> bool:
	return shake_t >= 0.0 or tool_hold >= 0.0 or guarding or chop_hold > 0.0


## Góc trên màn hình (ngược chiều kim đồng hồ) của hướng dir trên mặt đất, nhìn từ điểm at.
func _screen_angle(cam: Camera3D, at: Vector3, dir: Vector3) -> float:
	var s0 := cam.unproject_position(at)
	var s1 := cam.unproject_position(at + dir)
	return atan2(-(s1.y - s0.y), s1.x - s0.x)


## Chỗ đeo trên lưng (gốc chuôi + góc màn hình của mũi). slot 0: dụng cụ chính, chuôi trên vai sau,
## mũi chếch xuống phía sau; slot 1: dụng cụ phụ đeo chéo ngược lại. bs: phía lưng trên màn hình (+1 phải).
const BACK_TILT := 25.0
func _back_slot(cam: Camera3D, slot: float, bs: float) -> Array:
	# thân chef là billboard quay về camera, gốc ở chân: đo theo trục camera để chuôi đúng vai.
	# Quay lưng về camera thì lưng (và vũ khí) ở trước thân, quay mặt về camera thì ở sau thân;
	# đẩy theo tia nhìn nên không lệch trên màn hình.
	var cb := cam.global_basis
	var to_cam := Vector3(cb.z.x, 0.0, cb.z.z).normalized()
	var lateral := absf(facing.dot(Vector3(cb.x.x, 0.0, cb.x.z).normalized()))
	var away := facing.dot(to_cam) < -0.2
	var depth := 0.22 if away else -0.28
	# đeo chéo chữ X: chuôi trên một vai, mũi về hông bên kia. Quay mặt về camera thì chuôi
	# dạt ra hai vai cho thò khỏi mũ trùm, không thì gọn sau lưng.
	# quay lưng: chéo gọn giữa lưng, vẽ trước thân. Nghiêng: dồn về phía lưng cho thò khỏi thân.
	# Quay mặt: chuôi dạt ra hai vai, cao hơn mũ trùm cho thấy được.
	# [x, cao, nghiêng(+ = mũi ra phía lưng)] cho dụng cụ chính / phụ
	var m: Vector3
	var o: Vector3
	if away:
		m = Vector3(0.07, 1.1, -BACK_TILT)
		o = Vector3(-0.07, 1.05, BACK_TILT)
	else:
		# quay mặt / nghiêng: đeo chéo sau lưng như khi quay lưng (user 2026-12-11: kiếm chĩa lên trông như
		# đang giơ kiếm). Chuôi ló qua vai, lưỡi chúc chéo xuống hông bên kia, thân che phần lưỡi.
		m = Vector3(0.42, 1.72, -34.0).lerp(Vector3(0.34, 1.66, -26.0), lateral)
		o = Vector3(-0.42, 1.68, 34.0).lerp(Vector3(0.16, 1.6, 18.0), lateral)
	var v := m.lerp(o, slot)
	var sx := v.x * bs
	var h := v.y
	var tilt := deg_to_rad(v.z) * bs
	var pos := global_position + cb.y * h + cb.x * sx + cb.z * (depth - slot * 0.03)
	var up := -1.0   # mũi luôn chúc xuống: đeo chéo sau lưng
	return [pos, atan2(up * cos(tilt), sin(tilt))]


## Đặt một sprite dụng cụ: chuôi (góc dưới art) ở pos, mũi chỉ theo góc màn hình ang, mặt phẳng hướng camera.
## Điểm Chuôi / Mũi của lưỡi vũ khí đang cầm (con của WeaponIcon): node shader vệt chém / va chạm
## bám theo hai điểm này mỗi khung, nên vệt đi đúng đường lưỡi. Hình vũ khí: chuôi góc dưới trái, mũi góc trên phải.
var blade_hilt: Marker3D
var blade_tip: Marker3D


func _place_tool(spr: Sprite3D, cam: Camera3D, pos: Vector3, ang: float, sd: float) -> void:
	var tex := spr.texture
	var half := tex.get_size() / 2.0 if tex else Vector2(8, 8)
	if spr == _weapon_label:
		if blade_tip == null:
			blade_hilt = Marker3D.new()
			blade_hilt.name = "Hilt"
			blade_tip = Marker3D.new()
			blade_tip.name = "Tip"
			spr.add_child(blade_hilt)
			spr.add_child(blade_tip)
		blade_tip.position = Vector3(half.x * 2.0 * sd, half.y * 2.0, 0.0) * spr.pixel_size
	spr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	spr.flip_h = sd < 0.0
	spr.offset = Vector2(half.x * sd, half.y)
	var r := ang - (deg_to_rad(45.0) if sd > 0.0 else deg_to_rad(135.0))
	spr.global_basis = cam.global_basis * Basis(Vector3(0, 0, 1), r)
	spr.global_position = pos


## Vũ khí: bình thường đeo thẳng sau lưng (không theo chuột). Khi chém, rời lưng và quét đúng cung
## của nhát (swing_angle do WeaponAnim ghi, cùng chiều vệt chém), giữ một nhịp rồi bay về lưng (sheath).
func _aim_weapon(jitter: Vector3, _delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var in_use := _tool_in_use()
	var aim := aim_dir(Vector3.ZERO) if in_use and is_local() else facing
	aim.y = 0.0
	if aim.length() < 0.1:
		aim = Vector3(1, 0, 0)
	aim = aim.normalized()
	var chest := global_position + Vector3.UP * 0.62
	var th := _screen_angle(cam, chest, aim)
	var sd := 1.0 if cos(th) >= 0.0 else -1.0       # quay phải / trái
	# tư thế cầm: dụng cụ giữ thì chếch lên theo hướng ngắm, còn lại quét theo cung nhát chém
	var out_ang: float
	var out_pos: Vector3
	if in_use:
		var hold_deg := 80.0 if weapon() == "pan" and guarding else 35.0
		out_ang = th + sd * deg_to_rad(hold_deg)
		out_pos = chest + aim * (0.18 + (0.25 if guarding else 0.0))
	else:
		var dir := aim.rotated(Vector3.UP, deg_to_rad(swing_angle))   # góc mặt đất = hướng - swing_angle, như slash_fx
		out_ang = _screen_angle(cam, chest, dir)
		out_pos = chest + dir * 0.18 + aim * swing_reach
	var out_k := 1.0 if in_use else 1.0 - sheath
	# trên lưng: swap_k 1 -> 0 đưa dụng cụ chính từ chỗ phụ về chỗ chính, dụng cụ phụ đi ngược lại
	var bs := -sd
	var a: Array = _back_slot(cam, 0.0, bs)
	var b: Array = _back_slot(cam, 1.0, bs)
	var arc := sin(PI * swap_k) * 0.3
	var main_pos: Vector3 = (a[0] as Vector3).lerp(b[0], swap_k) + Vector3.UP * arc
	var main_ang := lerp_angle(a[1], b[1], swap_k)
	_place_tool(_weapon_label, cam, main_pos.lerp(out_pos, out_k) + jitter * out_k,
			lerp_angle(main_ang, out_ang, out_k), sd)
	_place_tool(_weapon_back, cam, (b[0] as Vector3).lerp(a[0], swap_k) - Vector3.UP * arc * 0.5,
			lerp_angle(b[1], a[1], swap_k), sd)



## Hình ảnh nhát đánh theo dụng cụ thực sự ra tay (có thể khác dụng cụ đang cầm khi tự đổi tay).
func play_weapon_swing(performer: String, step: int, slam: bool, native: bool) -> void:
	_swing_dir = -_swing_dir
	var rev := _swing_dir < 0.0 if performer == "pan" else step == 2
	_start_swing(performer, slam, rev)
	match performer:
		"pan":
			var col := Color(1.0, 0.45, 0.15) if slam else Color(0.95, 0.8, 0.6)
			FX.slash(_fx_root(), global_position + facing * 0.3, facing, 2.3 if slam else 1.9, rev, col)
			slash_fx.swing(global_position + facing * 0.15, facing, 2.2 if slam else 1.8, rev, col,
					1.0 if slam else 0.5, 220.0 if slam else 170.0)
			FX.play(_fx_root(), "pan_sweep", global_position, facing)
			GameState.shake_level(GameState.Shake.HEAVY if slam else GameState.Shake.LIGHT)
			if slam:
				FX.ground_impact(_fx_root(), global_position + facing * 0.8, 3.0, Color(1.0, 0.45, 0.12)); FX.play(_fx_root(), "fire_ring", global_position + facing * 0.8)
				FX.damage_number(_fx_root(), global_position, "PAN SLAM!", Color(1, 0.6, 0.2), true)
				GameState.hitstop_frames(GameState.HITSTOP_FINISH)
		"spear":
			# đâm thẳng: vệt sáng dài, hẹp
			var tip := global_position + facing * 4.5 + Vector3.UP * 0.55
			FX.play(_fx_root(), "spear_thrust", global_position, facing)
			slash_fx.swing(global_position + facing * 0.6, facing, 1.2, step == 2, Color(1.0, 0.75, 0.4), 0.7, 40.0)
			FX.sparks(_fx_root(), tip, Color(1.0, 0.7, 0.35), 8, 3.0, 0.25)
			GameState.shake_level(GameState.Shake.LIGHT if step < 3 else GameState.Shake.MEDIUM)
		"ladle":
			# múc rộng, tạt nước dùng vàng
			var col := Color(1.0, 0.82, 0.45)
			FX.slash(_fx_root(), global_position + facing * 0.3, facing, 2.0, step == 2, col)
			slash_fx.swing(global_position + facing * 0.15, facing, 1.9, step == 2, col, 0.25, 210.0)
			FX.sparks(_fx_root(), global_position + facing * 1.3 + Vector3.UP * 0.5, Color(1.0, 0.85, 0.5), 18, 4.0, 0.4)
			GameState.shake(0.14)
		"rolling_pin":
			FX.slash(_fx_root(), global_position + facing * 0.3, facing, 2.0, step == 2, Color(1.0, 0.88, 0.65))
			slash_fx.swing(global_position + facing * 0.15, facing, 1.9, step == 2, Color(1.0, 0.88, 0.65), 0.0, 190.0)
			FX.debris(_fx_root(), global_position + facing * 1.0, 3, 1.0, Color(0.9, 0.8, 0.6))
			GameState.shake(0.2)
		"whisk":
			FX.slash(_fx_root(), global_position + facing * 0.2, facing, 1.9, step == 2, Color(1.0, 0.92, 1.0))
			slash_fx.swing(global_position, facing, 1.8, step == 2, Color(1.0, 0.92, 1.0), 0.3, 340.0)
			FX.sparks(_fx_root(), global_position + Vector3.UP * 0.6, Color(1, 0.95, 1), 14, 4.0, 0.4)
			GameState.shake(0.12)
		"blowtorch":
			FX.play(_fx_root(), "blue_flame", global_position + facing * 1.6)
			GameState.shake(0.15)
		"pepper_mill":
			for k in 4:
				_tracer(global_position + Vector3.UP * 0.6, global_position + facing.rotated(Vector3.UP, randf_range(-0.2, 0.2)) * 5.0 + Vector3.UP * 0.5)
			GameState.shake(0.08)
		"sushi":
			var perfect := sushi_perfect and performer == weapon()
			var col := Color(0.7, 1.0, 1.0) if perfect else Color(0.92, 0.97, 1.0)
			FX.slash(_fx_root(), global_position + facing * 0.35, facing, 1.7, step == 2, col)
			FX.play(_fx_root(), "speed_lines", global_position + facing * 0.6, facing)
			slash_fx.swing(global_position + facing * 0.15, facing, 1.6, step == 2, col, 0.1, 170.0)
			if perfect:
				FX.sparks(_fx_root(), global_position + facing * 1.0 + Vector3.UP * 0.7, Color(0.7, 1.0, 1.0), 16, 6.0, 0.3)
				GameState.hitstop(0.05)
			GameState.shake(0.1 if not perfect else 0.25)
		_:
			var col := Color(0.92, 0.97, 1.0) if step == 3 else Color(0.75, 0.92, 1.0)
			FX.slash(_fx_root(), global_position + facing * 0.3, facing, 1.9 if step == 3 else 1.5, step == 2, col)
			FX.play(_fx_root(), "speed_lines", global_position + facing * 0.6, facing)
			slash_fx.swing(global_position + facing * 0.15, facing, 1.75 if step == 3 else 1.4,
					step == 2, col, 0.2 if step == 3 else 0.0, 200.0 if step == 3 else 150.0)
			GameState.shake(0.1 if step < 3 else 0.25)
	if native:
		FX.sparks(_fx_root(), global_position + facing * 0.8 + Vector3.UP * 0.8, Color(1.0, 0.85, 0.3), 10, 3.0, 0.35)
	if performer != weapon():
		_flash_auto_swap(performer)


## Chuỗi Nấu tự rút dụng cụ phụ ném một chai nhanh (không cần lắc).
func quick_throw(level: int, on_land: Callable) -> void:
	var dist: float = [3.5, 4.5, 5.5][clampi(level, 1, 3) - 1]
	facing = aim_dir(Vector3.ZERO)
	iso_throw()
	var from := global_position + Vector3(facing.x * 0.3, 1.0, facing.z * 0.3)
	var to := _throw_target(dist)
	var b := Bottle.throw(_fx_root(), from, to, level)
	b.landed.connect(on_land)
	if weapon() != "shaker":
		_flash_auto_swap("shaker")


## Hiện icon dụng cụ phụ trong chốc lát khi Chuỗi Nấu tự đổi tay.
func _flash_auto_swap(performer: String) -> void:
	if not _weapon_label:
		return
	_weapon_label.texture = Icons.weapon_cur_held(performer)
	_fit_held_icon()
	FX.sparks(_fx_root(), global_position + Vector3.UP * 0.9, Color(1, 1, 0.8), 6, 2.0, 0.25)
	get_tree().create_timer(0.35).timeout.connect(_update_weapon_label)
