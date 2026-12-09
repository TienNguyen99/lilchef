class_name DayNight
extends Node
## giá trị đêm hiện tại (0 ngày .. 1 đêm) cho node khác đọc (hồ, hiệu ứng mùa)
static var current_night := 0.0
## giờ chung giữa các scene (làng -> màn chiến đấu -> làng): -1 = chưa có, dùng start_time
static var clock := -1.0
## Chu kỳ ngày đêm: lái DirectionalLight3D (mặt trời ban ngày, mặt trăng ban đêm) + môi trường + đèn.
## Mặt trời mọc ở đông, lên cao nhất buổi trưa, lặn ở tây: hướng bóng xoay theo giờ, bóng dài lúc sáng/chiều,
## ngắn lúc trưa. Gần chân trời ánh sáng tắt dần rồi đổi sang trăng (đổi hướng lúc tối nhất nên không thấy giật).
## Đèn trong nhóm "night_light" (đèn lồng, đuốc) sáng lên khi trời tối; đom đóm chỉ hiện chiều tối và đêm.
##
## t trong ngày: 0 = nửa đêm, 0.25 = bình minh, 0.5 = trưa, 0.75 = hoàng hôn.
## Thử: -- --time=0.3 (đứng yên ở giờ đó) · --day-speed=20 (tua nhanh).

@export var sun_path: NodePath
@export var env_path: NodePath
## Phẳng 2D pixel: tắt glow/SSAO/sương/chỉnh màu, tonemap tuyến tính (giữ bóng nắng + màu ngày đêm).
@export var flat_2d := false
## Độ dài một ngày (giây thật)
@export var day_length := 480.0
## Giờ lúc vào scene
@export_range(0.0, 1.0) var start_time := 0.38
## Mặt trời cao nhất lúc trưa (độ). Cao = bóng ngắn, dễ nhìn trong góc camera top-down.
@export var noon_elevation := 62.0
@export var low_elevation := 20.0
@export var sun_energy := 1.15
@export var moon_energy := 0.32
## Node ẩn ban ngày (đom đóm...)
@export var night_only: Array[NodePath] = []

const SUNRISE := 0.23
const SUNSET := 0.77
const FADE := 0.035   # nửa độ rộng khoảng tối khi đổi mặt trời <-> trăng

var time := 0.38
var frozen := false
var speed := 1.0
var _sun: DirectionalLight3D
var _env: Environment
var _amb0 := 0.7
var _amb_col0 := Color(0.75, 0.72, 0.68)
var _fog_col0 := Color.WHITE
var _sky0 := 1.0

# màu nắng theo giờ (chỉ trong ban ngày)
var _sun_grad := Gradient.new()


## Chỉnh giờ từ ngoài (Settings > World): mọi DayNight đang chạy nhảy tới giờ t (0..1)
static func set_time(t: float) -> void:
	clock = fposmod(t, 1.0)
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		for n in tree.get_nodes_in_group(&"day_night"):
			n.time = clock
			n._apply()


func _ready() -> void:
	add_to_group(&"day_night")
	_sun = get_node_or_null(sun_path) as DirectionalLight3D
	var we := get_node_or_null(env_path) as WorldEnvironment
	if we and we.environment:
		_env = we.environment.duplicate()   # không sửa tài nguyên env dùng chung trên đĩa
		we.environment = _env
		if flat_2d:
			for k in [&"glow_enabled", &"ssao_enabled", &"ssil_enabled", &"sdfgi_enabled",
					&"volumetric_fog_enabled", &"fog_enabled", &"adjustment_enabled"]:
				_env.set(k, false)
			_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			_env.tonemap_exposure = 1.0
		_amb0 = _env.ambient_light_energy
		_amb_col0 = _env.ambient_light_color
		_fog_col0 = _env.volumetric_fog_albedo
		_sky0 = _env.background_energy_multiplier
	_sun_grad.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 0.88, 1.0])
	_sun_grad.colors = PackedColorArray([Color(1.0, 0.55, 0.35), Color(1.0, 0.8, 0.6), Color(1.0, 0.95, 0.86),
			Color(1.0, 0.66, 0.4), Color(1.0, 0.45, 0.24)])
	time = start_time if clock < 0.0 else clock
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--time="):
			time = float(a.trim_prefix("--time="))
			frozen = true
		elif a.begins_with("--day-speed="):
			speed = float(a.trim_prefix("--day-speed="))
	_apply()


func _process(delta: float) -> void:
	if not frozen:
		time = fposmod(time + delta * speed / day_length, 1.0)
	_apply()


## 0 = ban ngày hẳn, 1 = đêm hẳn
func night_amount() -> float:
	if time < 0.5:
		return 1.0 - smoothstep(SUNRISE - FADE, SUNRISE + 0.06, time)
	return smoothstep(SUNSET - 0.06, SUNSET + FADE, time)


func _apply() -> void:
	clock = time   # HUD (DayDial) + scene sau đọc giờ này
	if _sun == null:
		return
	var day := time > SUNRISE and time < SUNSET
	var energy: float
	var col: Color
	var elev: float
	var azim: float
	if day:
		var d := (time - SUNRISE) / (SUNSET - SUNRISE)          # 0 mọc -> 1 lặn
		elev = lerpf(low_elevation, noon_elevation, sin(d * PI))
		azim = lerpf(115.0, 245.0, d)                           # mặt trời ở phía sau cảnh: bóng đổ về phía người chơi, sáng ngả trái, chiều ngả phải
		col = _sun_grad.sample(d)
		# tắt dần sát chân trời để đổi sang trăng
		var edge := minf(time - SUNRISE, SUNSET - time)
		energy = sun_energy * smoothstep(0.0, FADE * 2.0, edge) * lerpf(1.0, 0.72, sin(d * PI))   # trưa nắng chiếu thẳng đã sáng hơn: hạ năng lượng cho khỏi chói
	else:
		# trăng: cao vừa, lạnh, đứng gần một chỗ
		var nt := fposmod(time - SUNSET, 1.0) / (1.0 - (SUNSET - SUNRISE))
		elev = lerpf(48.0, 58.0, sin(nt * PI))
		azim = lerpf(155.0, 200.0, nt)
		col = Color(0.58, 0.68, 1.0)
		var edge := minf(fposmod(time - SUNSET, 1.0), fposmod(SUNRISE - time, 1.0))
		energy = moon_energy * smoothstep(0.0, FADE * 2.0, edge)
	_sun.rotation_degrees = Vector3(-elev, azim, 0.0)
	_sun.light_color = col
	_sun.light_energy = energy
	# bóng: trưa nắng gắt bóng đậm và sắc, sáng/chiều mềm hơn, đêm nhạt
	_sun.shadow_opacity = lerpf(0.55, 0.85, clampf(energy / sun_energy, 0.0, 1.0)) if day else 0.5
	var n := night_amount()
	RenderingServer.global_shader_parameter_set(&"night_amount", n)
	current_night = n
	if _env:
		_env.ambient_light_energy = lerpf(_amb0, _amb0 * 0.45, n)
		# sáng sớm / chiều tà: ánh trời ngả cam; đêm: xanh lạnh
		var low := 0.0
		if day:
			low = 1.0 - sin((time - SUNRISE) / (SUNSET - SUNRISE) * PI)
		_env.ambient_light_color = _amb_col0.lerp(Color(0.95, 0.66, 0.5), low * 0.55).lerp(Color(0.42, 0.5, 0.78), n)
		_env.volumetric_fog_albedo = _fog_col0.lerp(Color(0.35, 0.4, 0.6), n)
		_env.background_energy_multiplier = lerpf(_sky0, _sky0 * 0.25, n)
	for l in get_tree().get_nodes_in_group(&"night_light"):
		l.set(&"night", lerpf(0.3, 1.8, n))
	for p in night_only:
		if GameState.season() == "winter":
			break   # SnowField đã ẩn đom đóm mùa đông
		var nd := get_node_or_null(p)
		if nd:
			nd.set(&"visible", n > 0.3)
