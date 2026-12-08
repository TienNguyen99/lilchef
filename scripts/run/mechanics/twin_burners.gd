class_name TwinBurners
extends BossMechanic
## "Vỏ Dung Nham – Đôi Bếp" — cơ chế buộc đồng đội phối hợp (gắn được cho mọi boss).
##
## 1. Máu boss xuống dưới mỗi mốc (Thresholds): boss đóng Vỏ Dung Nham, không nhận sát thương,
##    ngừng tung chiêu thường.
## 2. Hai Bếp Lửa hiện ở hai phía đối diện sân, cách nhau xa: một người không đứng được cả hai.
## 3. Cả hai bếp cùng có người đứng -> thanh nhóm lửa đầy dần (rời bếp thì tụt). Đầy: vỏ nứt,
##    boss choáng, nhận gấp Cracked Mult sát thương trong Cracked Time giây.
## 4. Hết giờ (Shell Time) chưa nứt: vỏ phun trào quanh boss (báo trước), boss hồi máu.
## Chơi một mình: chỉ có một bếp, giữ lâu hơn (Solo Hold).

@export_group("Shell")
## Mốc máu (tỉ lệ) boss đóng vỏ
@export var thresholds: Array[float] = [0.66, 0.33]
## Giữ cả hai bếp bao nhiêu giây thì nứt vỏ
@export var hold_time := 2.2
@export var solo_hold := 3.5
## Bao lâu chưa nứt thì phun trào
@export var shell_time := 15.0
## Bếp cách tâm sân bao xa (hai bếp đối diện nhau qua tâm)
@export var burner_distance := 5.5
@export var burner_radius := 1.1
## Bếp chỉ đặt trong sân: nửa chiều ngang, nửa chiều dọc
@export var arena_half := Vector2(9.0, 6.2)
@export_group("Result")
@export var cracked_time := 5.0
@export var cracked_mult := 2.2
@export var erupt_radius := 7.0
@export var erupt_warning := 1.3
@export_range(0.0, 1.0) var erupt_heal := 0.06
@export var shell_color := Color(1.0, 0.42, 0.12)
@export var lit_color := Color(1.0, 0.85, 0.35)

## 64 px PixelLab vẽ đúng cỡ (64 x 0.036 = 2.3 m ~ đường kính bếp), không phóng to
const BURNER_TEX := preload("res://assets/characters/boss/arena_burner.png")

## Mọi máy: idle · shell (đang đóng vỏ) · cracked (vỏ nứt)
var state := "idle"
var _next := 0                       # máy chủ: mốc kế tiếp
var _t := 0.0
var _prog := 0.0
var _need := 2.2
var _pts := PackedVector2Array()
var _sync_t := 0.0
# mọi máy: hình ảnh
var _plates: Array[Sprite3D] = []
var _rings: Array[MeshInstance3D] = []
var _tags: Array[Node] = []
var _shell: MeshInstance3D
var _label: Label3D
var _occ := 0
var _vis_prog := 0.0


func _begin() -> void:
	_next = 0
	state = "idle"
	_sync.rpc("idle", boss, PackedVector2Array())


func busy() -> bool:
	return state != "idle"


func blocks_skills() -> bool:
	return state != "idle"


func host_tick(delta: float) -> void:
	match state:
		"idle":
			# kiểm thử: --burner-now đóng vỏ ngay khi boss vừa ra
			var now := "--burner-now" in OS.get_cmdline_user_args() and _next == 0
			if _next < thresholds.size() and (now or run.horde.hp[boss] <= boss_max * thresholds[_next]) and not others_busy():
				_next += 1
				_close_shell()
		"shell":
			_t -= delta
			var occ := _occupied()
			var all_on := occ == (1 << _pts.size()) - 1
			if "--burner-test" in OS.get_cmdline_user_args() and _t < shell_time - 2.0:
				all_on = true
				occ = (1 << _pts.size()) - 1
			_prog = clampf(_prog + (delta if all_on else -delta * 0.6), 0.0, _need)
			_sync_t -= delta
			if _sync_t <= 0.0:
				_sync_t = 0.1
				_state_fx.rpc(occ, _prog / _need)
			if _prog >= _need:
				_crack()
			elif _t <= 0.0:
				_erupt()
		"cracked":
			_t -= delta
			if _t <= 0.0:
				run.horde.boss_dmg_mult = 1.0
				state = "idle"
				_sync.rpc("idle", boss, PackedVector2Array())


func _close_shell() -> void:
	var solo: bool = int(run.hg.call(&"party_size")) < 2
	_need = solo_hold if solo else hold_time
	_t = shell_time
	_prog = 0.0
	# hai bếp đối xứng qua tâm sân (luôn trong màn hình); chơi một mình: một bếp gần tâm
	var a := randf_range(-0.5, 0.5) + (0.0 if randf() < 0.5 else PI)
	_pts = PackedVector2Array()
	for k in (1 if solo else 2):
		var p := Vector2.from_angle(a + k * PI) * (burner_distance if not solo else 2.5)
		_pts.append(p.clamp(-arena_half, arena_half))
	run.horde.boss_dmg_mult = 0.0
	state = "shell"
	_sync.rpc("shell", boss, _pts)
	run._say.rpc("MOLTEN SHELL!  Light both burners together!" if not solo else "MOLTEN SHELL!  Hold the burner!", shell_color)


## Bitmask bếp đang có người đứng (mỗi bếp một người khác nhau vì cách nhau xa).
func _occupied() -> int:
	var m := 0
	for pl in run.hg.call(&"_players"):
		if pl.get(&"dead"):
			continue
		var pp := Vector2(pl.global_position.x, pl.global_position.z)
		for k in _pts.size():
			if pp.distance_to(_pts[k]) <= burner_radius:
				m |= 1 << k
	return m


func _crack() -> void:
	state = "cracked"
	_t = cracked_time
	run.horde.boss_dmg_mult = cracked_mult
	run.horde.tender_t[boss] = cracked_time
	_sync.rpc("cracked", boss, PackedVector2Array())
	run._say.rpc("SHELL CRACKED!  Strike now!", lit_color)


func _erupt() -> void:
	state = "cracked"   # chặn chiêu trong lúc gồng phun trào
	_t = erupt_warning + 0.4
	_sync.rpc("erupt", boss, PackedVector2Array())
	var bp: Vector2 = run.horde.pos[boss]
	run._tele.rpc(FX.Tele.CIRCLE, bp, Vector2.ONE * erupt_radius * 2.0, Vector2.RIGHT, erupt_warning, 0.0, 0.0)
	run._say.rpc("ERUPTION!", shell_color)
	run._after(erupt_warning, func():
		var p2: Vector2 = run.horde.pos[boss]
		run._boss_hit_circle(p2, erupt_radius, 0.0)
		run._impact.rpc(p2, erupt_radius * 0.6, 0)
		run.horde.hp[boss] = minf(boss_max, run.horde.hp[boss] + boss_max * erupt_heal)
		run.horde.boss_dmg_mult = 1.0)


func end() -> void:
	if run:
		run.horde.boss_dmg_mult = 1.0
	state = "idle"
	_sync.rpc("off", -1, PackedVector2Array())


# =================================================================== MỌI MÁY: HÌNH ẢNH
@rpc("authority", "call_local", "reliable")
func _sync(s: String, idx: int, pts: PackedVector2Array) -> void:
	state = "cracked" if s == "erupt" else ("idle" if s == "off" else s)
	boss = idx
	if s != "shell":
		_clear()
	if s == "shell":
		_build(pts)
		GameState.shake(0.35)
		var r := _floor()
		if r:
			r._show_banner("MOLTEN SHELL", shell_color)
	elif s == "cracked":
		var r := _floor()
		if r:
			r._show_banner("CRACKED!", lit_color)
		FX.explosion(get_parent(), boss_pos() + Vector3.UP, 2.4, lit_color, shell_color)
		GameState.shake(0.6)


@rpc("authority", "call_local", "unreliable")
func _state_fx(occ: int, prog: float) -> void:
	_occ = occ
	_vis_prog = prog


func _build(pts: PackedVector2Array) -> void:
	_clear()
	for p in pts:
		# bếp lửa vẽ bằng PixelLab, nằm phẳng trên đất
		var plate := Sprite3D.new()
		plate.texture = BURNER_TEX
		plate.axis = Vector3.AXIS_Y
		plate.pixel_size = 0.036
		plate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		plate.shaded = false
		plate.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(plate)
		plate.global_position = Vector3(p.x, 0.04, p.y)
		_plates.append(plate)
		# vòng tiến độ nhóm lửa: đĩa vàng nở dần trong bếp
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = burner_radius
		rm.bottom_radius = burner_radius
		rm.height = 0.1
		ring.mesh = rm
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(lit_color, 0.55)
		ring.material_override = rmat
		add_child(ring)
		ring.global_position = Vector3(p.x, 0.09, p.y)
		ring.scale = Vector3(0.01, 1, 0.01)
		_rings.append(ring)
	_shell = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.8
	sm.height = 3.4
	_shell.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(shell_color, 0.32)
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shell.material_override = smat
	add_child(_shell)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 30
	_label.pixel_size = 0.01
	_label.outline_size = 10
	_label.modulate = lit_color
	_label.text = "LIGHT THE BURNERS"
	# chữ "BẾP" nổi trên mỗi bếp
	for p in pts:
		var bl := Label3D.new()
		bl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bl.font_size = 26
		bl.pixel_size = 0.01
		bl.outline_size = 8
		bl.modulate = lit_color
		bl.text = "BURNER"
		add_child(bl)
		bl.global_position = Vector3(p.x, 1.2, p.y)
		_tags.append(bl)
	add_child(_label)
	_occ = 0
	_vis_prog = 0.0


func _clear() -> void:
	for n in _plates + _rings + _tags:
		if is_instance_valid(n):
			n.queue_free()
	_tags.clear()
	_plates.clear()
	_rings.clear()
	for n in [_shell, _label]:
		if n and is_instance_valid(n):
			n.queue_free()
	_shell = null
	_label = null


func _process(_delta: float) -> void:
	if _shell == null:
		return
	var bp := boss_pos()
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.04
	_shell.global_position = bp + Vector3.UP * 1.6
	_shell.scale = Vector3.ONE * pulse
	_label.global_position = bp + Vector3.UP * 3.8
	for k in _plates.size():
		var on := (_occ >> k) & 1 == 1
		_plates[k].modulate = Color(1.6, 1.4, 0.9) if on else Color(1.05, 0.95, 0.9)
		_rings[k].scale = Vector3(maxf(_vis_prog, 0.01), 1, maxf(_vis_prog, 0.01))
		if on and randf() < 0.3:
			FX.sparks(get_parent(), _plates[k].global_position + Vector3.UP * 0.2, lit_color, 2, 2.0, 0.3)
