class_name HordeManager
extends Node3D
## Quản lý cả đàn quái bằng mảng dữ liệu (không dùng mỗi con một vật thể vật lý) và vẽ bằng
## MultiMesh, mỗi loại quái một lần vẽ.
## - Chủ phòng (host): tính di chuyển, đẩy nhau, trúng đòn, chết, hồi sinh; gửi ảnh chụp vị trí.
## - Máy khách: chỉ nhận ảnh chụp rồi trượt mượt tới vị trí mới (nội suy).

signal player_contact(player: Node3D, from: Vector3)

const MAX := 600
const CELL := 3.2   # >= tầm đẩy bầu dục (2 bán kính / 0.6): >= 2 x bán kính thú lớn nhất: đẩy nhau chỉ cần xét 9 ô quanh
const SHADER := preload("res://shaders/horde_sprite.gdshader")
## thời gian tan biến khi chết (shader horde_sprite: loé trắng rồi cháy từ chân lên)
const DISSOLVE_T := 0.6
const TYPES := [
	{"tex": "res://assets/characters/mobs/blast_cherry.png", "hp": 30.0, "speed": 2.5, "radius": 0.36, "prep": "slice",
		"walk": [4, 5, 6, 7], "hurt": 12, "mat": "fruit", "death": "juice", "wind": [8, 9, 10, 11]},
	{"tex": "res://assets/characters/mobs/lightning_corn.png", "hp": 40.0, "speed": 1.8, "radius": 0.34, "prep": "chop",
		"walk": [4, 5, 6, 7], "hurt": 12, "mat": "veg", "death": "kernel", "wind": [8, 9, 10, 11]},
	# Ớt Phun Lửa: áp sát rồi phun lửa hình nón trước mặt (tinh anh: vòng lửa quanh mình)
	{"tex": "res://assets/characters/mobs/fire_chili.png", "hp": 36.0, "speed": 2.2, "radius": 0.32, "prep": "roast",
		"walk": [4, 5, 6, 7], "hurt": 12, "mat": "veg", "death": "ember", "wind": [8, 9, 10, 11]},
	# Nấm Bào Tử: chậm, đứng xa ném đám bào tử độc vào chỗ người chơi, độc đọng lại vài giây
	{"tex": "res://assets/characters/mobs/spore_shroom.png", "hp": 55.0, "speed": 1.3, "radius": 0.4, "prep": "pound",
		"walk": [4, 5, 6, 7], "hurt": 12, "mat": "veg", "death": "spore", "wind": [8, 9, 10, 11]},
	# Abyssal Squid (boss vùng 2, chỉ dùng làm boss qua BossArena.boss_kind = 4)
	{"tex": "res://assets/characters/mobs/abyssal_squid.png", "hp": 30.0, "speed": 1.6, "radius": 0.42,
		"walk": [4, 5, 6, 7], "hurt": 12, "mat": "fruit", "wind": [8, 9, 10, 11]},
	# Molten Blast Cherry (boss vùng 1, sprite PixelLab không mặt; BossArena.boss_kind = 5)
	{"tex": "res://assets/characters/boss/molten_blast_cherry.png", "hp": 30.0, "speed": 2.0, "radius": 0.42,
		"walk": [0, 1, 2, 3, 4, 5, 6, 7], "hurt": 12, "mat": "fruit", "wind": [8, 9, 10, 11]},	# Rocket Gourd (boss gác cổng vùng 1, cơ chế Pass the Fuse; BossArena.boss_kind = 6)
	{"tex": "res://assets/characters/boss/rocket_gourd.png", "hp": 30.0, "speed": 2.2, "radius": 0.42,
		"walk": [0, 1, 2, 3, 4, 5, 6, 7], "hurt": 12, "mat": "veg", "wind": [8, 9, 10, 11]},
	# Sói Lửa (thú hoang đầu tiên, 2026-12-08): sheet 4x4 ô 56 px (idle, chạy, gồng vồ, đau), vẽ 1:1.
	# Vồ: gồng rồi lao thẳng theo vạch báo (dùng chung Atk.ROLL). Lật ngang khi chạy sang trái.
	{"tex": "res://assets/characters/beasts/fire_wolf.png", "hp": 48.0, "speed": 3.0, "radius": 0.4, "cell": 56,
		"walk": [4, 5, 6, 7], "hurt": 12, "mat": "beast", "death": "ember", "wind": [8, 9, 10, 11]},
]
## Bộ hình thú hoang phản diện (PixelLab, 8 khung, 3 hướng), dùng cho cả game chính. Sheet 8 x 7 ô
## (tools/build_beast_sheet8.py): hàng 0 đứng/trúng đòn, rồi chạy + đánh cho ngang, trước, sau.
const BEAST8 := {"cols": 8, "rows": 7, "hurt": 4, "walk": [8, 9, 10, 11, 12, 13, 14, 15], "wind": [16, 17, 18, 19, 20, 21, 22, 23],
	"hurt_s": 6, "walk_s": [24, 25, 26, 27, 28, 29, 30, 31], "wind_s": [32, 33, 34, 35, 36, 37, 38, 39],
	"hurt_n": 7, "walk_n": [40, 41, 42, 43, 44, 45, 46, 47], "wind_n": [48, 49, 50, 51, 52, 53, 54, 55]}
const ISO_SKINS := {
	0: {"tex": "res://assets/characters/beasts/blast_boar.png", "cell": 102, "radius": 0.85, "hp": 45.0, "mat": "beast", "death": "juice"},
	1: {"tex": "res://assets/characters/beasts/volt_antelope.png", "cell": 96, "radius": 0.75, "hp": 55.0, "mat": "beast", "death": "fur"},
	2: {"tex": "res://assets/characters/beasts/ember_salamander.png", "cell": 74, "radius": 0.65, "hp": 50.0, "mat": "beast", "death": "ember"},
	3: {"tex": "res://assets/characters/beasts/spore_bear.png", "cell": 140, "radius": 1.0, "hp": 80.0, "mat": "beast", "death": "spore"}}


## Thông số loài ti, kèm bộ hình thú hoang.
static func skin(ti: int) -> Dictionary:
	var t: Dictionary = TYPES[ti]
	if ISO_SKINS.has(ti):
		return t.merged(BEAST8, true).merged(ISO_SKINS[ti], true)
	return t


## Hiệu ứng chết theo nhóm chất liệu ("death" trong TYPES, mặc định theo "mat"): loài mới chỉ cần khai báo
## nhóm. Mỗi nhóm: cảnh scenes/fx/death_<nhóm>.tscn + màu viền tan biến / mảnh vụn.
## juice: trái mọng nước, kernel: hạt / ngũ cốc, ember: cay / lửa, spore: nấm, leaf: rau lá, fur: thú
const DEATH_FAMILY := {
	"juice": Color(1.0, 0.35, 0.25), "kernel": Color(1.0, 0.88, 0.3), "ember": Color(0.97, 0.46, 0.13),
	"spore": Color(0.71, 0.31, 0.53), "leaf": Color(0.39, 0.78, 0.3), "fur": Color(0.92, 0.83, 0.67),
}
const MAT_DEATH := {"fruit": "juice", "veg": "leaf", "beast": "fur"}


static func death_family(k: int) -> String:
	var t: Dictionary = skin(k % TYPES.size())
	return String(t.get("death", MAT_DEATH.get(t.get("mat", "fruit"), "juice")))


static func death_color(k: int) -> Color:
	return DEATH_FAMILY[death_family(k)]


## tỉ lệ ớt / nấm khi sinh quái (phần còn lại chia anh đào / bắp)
const CHILI_RATIO := 0.14
## chỉ số loại Sói Lửa trong TYPES
const WOLF := 7
const SHROOM_RATIO := 0.11

@export var target_count := 34   # thú phản diện to gấp đôi người: 60 con kín màn hình
@export var arena_half := Vector2(10.6, 7.6)
@export var pixel_size := 0.036  # boss 96px ~3.5 m, không phóng to
## Quái thường (sheet 32px) vẽ nhỏ hơn để không trông như bị phóng to: ~0.85 m, nhỏ hơn đầu bếp một chút
@export var mob_pixel_size := 0.036
## Cột đá trong sân: (x, z, bán kính)
@export var pillars: Array[Vector3] = [
	Vector3(-5.5, -3.0, 0.7), Vector3(5.5, -3.0, 0.7), Vector3(-5.5, 3.5, 0.7), Vector3(5.5, 3.5, 0.7)]

var is_host := true
## true: quái chết thì hồi sinh ở mép sân (sân thử nghiệm). false: chế độ phòng, đợt quái hữu hạn.
var endless := true
## kích thước từng con (1 = thường, ~1.6 tinh anh, ~3 boss): phóng to hình, tầm va chạm, chậm hơn
var big := PackedFloat32Array()
## đang chui từ dưới đất lên (giây còn lại); trong lúc chui chưa đi, chưa cắn
const RISE := 0.5
var rise := PackedFloat32Array()
var players: Array[Node] = []
var kills := 0
var alive_count := 0

# ---- dữ liệu theo từng ô (slot)
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var target := PackedVector2Array()   # máy khách: vị trí đích từ ảnh chụp
var hp := PackedFloat32Array()
var kind := PackedByteArray()
var state := PackedByteArray()       # 0 trống, 1 sống, 2 đang chết
var flash := PackedFloat32Array()
var timer := PackedFloat32Array()    # đang chết: thời gian tan biến · đang sống: hồi đòn cắn
var anim_t := PackedFloat32Array()
var frame := PackedByteArray()
var burn_t := PackedFloat32Array()     # còn cháy bao lâu
var burn_dps := PackedFloat32Array()
var slow_t := PackedFloat32Array()
var slow_amt := PackedFloat32Array()
## Kết quả nhát chém gần nhất (để tính hiệu ứng món: nổ, sét lan...)
var last_hits := PackedInt32Array()
var last_kills := PackedVector2Array()
var flip := PackedByteArray()
## vị của đòn trúng gần nhất (hit_flash về màu vị). Người gọi đặt hit_flavor trước khi đánh.
var flash_fl := PackedByteArray()
var hit_flavor := 0
## Trạng thái do vũ khí để lại (giây còn lại)
var marin_t := PackedFloat32Array()   # Ướp Rượu (Bình Lắc): dễ cháy
var tender_t := PackedFloat32Array()  # Dần Mềm (Chảo Gang): choáng
var slice_n := PackedByteArray()     # Thái Lát (Dao Phay): số tầng 0..5
var slice_t := PackedFloat32Array()
var soak_t := PackedFloat32Array()    # Ngấm Nước Dùng (Muôi Lẩu)
var mark_t := PackedFloat32Array()    # Đánh Dấu Thớ (Dao Sushi): nhận thêm 30% sát thương
var skew_owner := PackedInt32Array()  # Xâu Que (Xiên Nướng): peer đang xâu con này, 0 = không
var skew_t := PackedFloat32Array()
var flat_t := PackedFloat32Array()    # Cán Dẹt (Cán Bột): bị đánh thì trượt xa, va quái khác
var whip_t := PackedFloat32Array()    # Đánh Bông (Phới Lồng): lơ lửng trên không, không đi, không cắn
## ---- Đòn đánh của quái (chủ phòng). Bắp: bắn sét theo đường thẳng từ xa (tinh anh: quạt 3 tia).
## Anh Đào: lại gần rồi phình lên tự nổ (tinh anh: dậm đất vòng tròn, không chết).
## Mọi đòn đều gồng trước (cảnh báo đỏ trên đất) -> người chơi né được; giết quái lúc gồng là huỷ đòn.
enum Atk { BOLT, FAN, BOMB, SLAM, CONE, RING, SPORE, SPORE3, ROLL, TORNADO }
const ATK_WIND := [0.9, 1.0, 1.0, 1.1, 0.75, 1.1, 1.2, 1.3, 0.8, 1.3]
## Lốc Xoáy (Sói Lửa): gồng 0.3 s rồi biến mất (ô trống 13 của sheet, máy khách cũng thấy),
## lốc trắng hình thành trên điểm đã khoá, hết gồng thì lốc cắm xuống và sói hiện ra ở đó
const TORNADO_HIDE := 0.25   # tiến độ gồng (0-1) lúc sói biến vào lốc
const TORNADO_R := 1.5       # bán kính vùng đạp xuống
const HIDDEN_FRAME := 13
const MAX_WINDING := 5
## khoảng nghỉ chung giữa hai lần bắt đầu gồng (để cảnh báo không đè kín màn hình)
const ATK_GAP := 0.22
var _atk_gap := 0.0
var atk_cd := PackedFloat32Array()
var atk_wind := PackedFloat32Array()
var atk_kind := PackedByteArray()
var atk_dir := PackedVector2Array()
## [Atk, chỉ số quái, vị trí, hướng, giai đoạn 0 = bắt đầu gồng / 1 = ra đòn]
var attack_events: Array = []
## Vật cản chữ nhật trên sân (khúc gỗ đổ...): quái bị đẩy ra; con đang húc lăn đâm vào thì choáng.
var rects: Array[Rect2] = []
## Vị trí các con vừa đâm vào vật cản (Vector2), cảnh xả mỗi frame để làm hiệu ứng
var stun_events: Array = []
## Thời gian choáng khi húc lăn đâm vào vật cản (s)
const STUN_TIME := 1.6
var _winding := 0

## Thời điểm bị hất văng gần nhất: bị đánh liên tục thì chỉ hất nhẹ (spam chém không giữ quái mãi ngoài tầm)
var knock_at := PackedFloat32Array()
const KNOCK_RESIST_T := 0.9
var car_t := PackedFloat32Array()     # Cháy Cạnh (Đèn Khò): đòn nặng làm vỏ đường vỡ tung
var pep_n := PackedByteArray()        # Rắc Tiêu (Cối Xay Tiêu): số tầng 0..4, đủ 5 thì hắt xì
var sneeze_t := PackedFloat32Array()  # đang hắt xì: khựng lại
# ---- trạng thái của món ăn (DishDB)
var fire_n := PackedByteArray()       # Dragon Chili: số tầng lửa
var slow_age := PackedFloat32Array()  # Weeping Onion: bị chậm liên tục bao lâu
var frost_n := PackedByteArray()      # lớp băng (Chill): đủ 4 = đóng băng
var ice := PackedByteArray()          # 1 = đóng băng do Chill (vỡ được); ghim / ngủ thì không
var froze: Array[int] = []            # vừa đóng băng (host phát hiệu ứng)
var shattered: Array = []             # [i, sát thương] vừa vỡ băng (host bắn mảnh băng)
var frozen_t := PackedFloat32Array()  # đóng băng / ngủ: đứng im, không cắn
var asleep := PackedByteArray()       # Lullaby Tea: đang ngủ (đòn đầu x1.5 rồi tỉnh)
var touched := PackedByteArray()      # Lullaby Shroom: đã từng bị đánh chưa
var fuse_t := PackedFloat32Array()    # Sticky Fuse Salad: ngòi còn bao lâu
var fuse_dmg := PackedFloat32Array()
var fuse_hits := PackedByteArray()
## Con chưa từng bị đánh vừa trúng đòn (horde_test tự xoá trước mỗi bước nấu)
var fresh_hits := PackedInt32Array()
## Con đang cháy sẵn khi trúng đòn (Wok-Fired Chili)
var hot_hits := PackedInt32Array()
## Ngòi nổ cần kích: [vị trí, sát thương] (chủ phòng đọc trong horde_test)
var fuse_pops: Array = []
## Boss: con nào là boss + hệ số sát thương nó nhận (cơ chế boss đổi: có giáp / bị lộ yếu điểm)
var boss_idx := -1
var boss_shield := 0.0          # máu khiên boss (0 = không khiên); floor_run bật / đọc
var boss_shield_key := ""       # cách phá: frost / fire / cuts / any (BossPhase.shield_break)
var shield_blast := false       # đang tính vụ nổ bom ném (F): mòn mọi loại khiên mạnh
## thử nghiệm (--hp-mult=): nhân máu quái thường
var test_hp_mult := 1.0
## Cân bằng (docs/balance.md): máu mọi quái x2.2 -> quái thường 4-6 nhát, tinh anh ~25-35 nhát với build đầu ván
const HP_SCALE := 2.2
var boss_dmg_mult := 1.0
## Boss gục (thanh Thế đầy): nhân sát thương thêm; 0 = bất tử (chuyển phase)
var boss_stagger_mult := 1.0
## Thế (poise) dồn lên boss từ các đòn trúng; FloorRun đọc rồi xoá mỗi khung hình.
## Người đánh đặt boss_poise_k trước nhát đánh (đòn mạnh / Plate / Món Hoàn Thành / chí mạng = cao hơn).
var boss_poise_in := 0.0
var boss_poise_k := 1.0
## Hiệu ứng dây chuyền chờ xử lý (chủ phòng): [loại, vị trí, sức mạnh]. 0 vỡ vỏ đường, 1 va chạm, 2 hắt xì
var _pending: Array = []
## Sự kiện để horde_test vẽ hiệu ứng: [loại, vị trí]
var fx_events: Array = []
## Cho hiệu ứng trên màn hình (horde_test xả mỗi frame): [vị trí, sát thương] và [vị trí, loại, cỡ]
var dmg_events: Array = []
## Ai đang gây sát thương (peer id; horde_test đặt trước mỗi đòn), 0 = không rõ
var dmg_owner := 0
## Đòn đang đánh là chí mạng / trúng điểm yếu (horde_test đặt trước đòn; về false mỗi nhịp mô phỏng).
## Chỉ các đòn này mới hiện số (GDD v3 mục 3).
var hit_crit := false
## Sơ chế (PrepData): cách của đòn đang đánh ("chop"/"pound"/"slice"/"roast", "" = không phải dụng cụ).
## horde_test đặt trước đòn; về "" mỗi nhịp mô phỏng.
var hit_prep := ""
## mỗi con: 1 = nhát cuối đúng cách (rơi đồ tươi); vỏ tinh anh còn bao nhiêu nhát
var fresh := PackedByteArray()
var shell := PackedByteArray()
## Anh đào lăn: thời gian còn lăn theo atk_dir
var roll_t := PackedFloat32Array()
const ROLL_SPEED := 12.0
const ROLL_TIME := 0.5
## Chữ sơ chế để horde_test hiện: [vị trí, khoá chữ ("chop".., "crack", "broken", "tough"), con số]
var prep_events: Array = []
var death_events: Array = []
const STATUS_MARINATE := 1
const STATUS_TENDER := 2
const STATUS_SLICE := 3
const STATUS_SOAK := 4
const STATUS_MARK := 5
var high := 0

## Bật để quái đổ bóng thật (đẹp nhưng nặng: mỗi đèn đuốc phải vẽ lại cả đàn 6 lần)
@export var real_shadows := false

var _mm: Array[MultiMesh] = []
## hình vẽ theo loại: sheet boss (khung 96 px) vẽ đúng x3 = 1:1; quái 32 px luôn 1:1.
## big[] chỉ còn là kích thước va chạm/tầm đánh, không phóng to pixel (tinh anh cần sprite riêng vẽ to hơn).
var _draw_scale := PackedFloat32Array()
var _shadow_mm: MultiMesh
var _shadow_buf := PackedFloat32Array()
var _buf: Array[PackedFloat32Array] = []
## Tinh anh (big > 1.2): sheet PixelLab riêng 8x4 ô 56 px (idle, walk, wind, hurt), vẽ đúng 1:1, không phóng to
const ELITE_TEX := {0: "res://assets/characters/mobs/elite_blast_cherry.png", 1: "res://assets/characters/mobs/elite_lightning_corn.png",
	2: "res://assets/characters/mobs/elite_fire_chili.png", 3: "res://assets/characters/mobs/elite_spore_shroom.png"}
var _elite_mm := {}
var _elite_buf := {}
var _row := PackedFloat32Array()


## Kiểu bóng của đàn quái: "blob" (bóng tròn), "real" (bóng thật), "none"
var shadow_mode := "real"   # user 2026-12-06: bóng thật theo nắng (blob nhìn giả); --shadows=blob để tắt


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shadows="):
			shadow_mode = a.trim_prefix("--shadows=")
	real_shadows = shadow_mode == "real"
	atk_cd.resize(MAX)
	atk_wind.resize(MAX)
	atk_kind.resize(MAX)
	atk_dir.resize(MAX)
	for arr in [pos, vel, target]:
		arr.resize(MAX)
	for arr in [hp, flash, timer, anim_t, burn_t, burn_dps, slow_t, slow_amt, marin_t, tender_t,
			slice_t, soak_t, mark_t, skew_t, big, rise, flat_t, whip_t, car_t, sneeze_t, slow_age, frozen_t, fuse_t, fuse_dmg, knock_at]:
		arr.resize(MAX)
	for arr in [kind, state, frame, flip, face, flash_fl, slice_n, pep_n, fire_n, frost_n, ice, asleep, touched, fuse_hits, fresh, shell]:
		arr.resize(MAX)
	roll_t.resize(MAX)
	sealed.resize(MAX)
	skew_owner.resize(MAX)
	for ti in TYPES.size():
		var t: Dictionary = skin(ti)
		var tex: Texture2D = load(t.tex)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true  # màu từng con: tô màu theo trạng thái
		var q := QuadMesh.new()
		var cell := int(t.get("cell", 0))   # ô sheet riêng (thú 56 px): vẽ 1:1, không phải boss
		q.size = Vector2(cell, cell) * mob_pixel_size if cell > 0 else Vector2(32, 32) * (pixel_size if tex.get_width() > 128 else mob_pixel_size)
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("sprite_texture", tex)
		mat.set_shader_parameter("frames", Vector2(t.get("cols", 4), t.get("rows", 4)))
		mat.set_shader_parameter("dissolve_edge", death_color(ti))
		mat.set_shader_parameter("lit_amount", 0.0)   # 2D pixel: màu phẳng, không nhận ánh đèn
		q.material = mat
		mm.mesh = q
		mm.instance_count = MAX
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if real_shadows 				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 6, 40))
		add_child(mmi)
		_mm.append(mm)
		_draw_scale.append(3.0 if tex.get_width() > 128 and cell == 0 else 1.0)
		var b := PackedFloat32Array()
		b.resize(MAX * 20)
		_buf.append(b)
	# bóng tròn dưới chân cả đàn: một MultiMesh duy nhất, rất nhẹ
	for ek in ELITE_TEX:
		if ISO_SKINS.has(ek) or not ResourceLoader.exists(ELITE_TEX[ek]):   # loài đã thành thú: tinh anh dùng sheet thú
			continue
		var emm := MultiMesh.new()
		emm.transform_format = MultiMesh.TRANSFORM_3D
		emm.use_custom_data = true
		emm.use_colors = true
		var eq := QuadMesh.new()
		eq.size = Vector2(56, 56) * mob_pixel_size
		eq.center_offset = Vector3(0, eq.size.y * 0.5, 0)
		var emat := ShaderMaterial.new()
		emat.shader = SHADER
		emat.set_shader_parameter("sprite_texture", load(ELITE_TEX[ek]))
		emat.set_shader_parameter("frames", Vector2(8, 4))
		emat.set_shader_parameter("dissolve_edge", death_color(ek))
		emat.set_shader_parameter("lit_amount", 0.0)
		eq.material = emat
		emm.mesh = eq
		emm.instance_count = 64
		emm.visible_instance_count = 0
		var emi := MultiMeshInstance3D.new()
		emi.multimesh = emm
		emi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if real_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emi.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 6, 40))
		add_child(emi)
		_elite_mm[ek] = emm
		var eb := PackedFloat32Array()
		eb.resize(64 * 20)
		_elite_buf[ek] = eb
	_row.resize(20)
	_shadow_mm = MultiMesh.new()
	_shadow_mm.transform_format = MultiMesh.TRANSFORM_3D
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.9, 0.9)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = load("res://assets/fx/particles/blob_shadow.png")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1, 1, 1, 0.75)
	pm.material = sm
	_shadow_mm.mesh = pm
	_shadow_mm.instance_count = MAX
	_shadow_mm.visible_instance_count = 0
	var smi := MultiMeshInstance3D.new()
	smi.multimesh = _shadow_mm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smi.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 2, 40))
	add_child(smi)
	_shadow_buf.resize(MAX * 12)


# =================================================================== HOST
func start() -> void:
	for i in target_count:
		_spawn(i, true)
	high = target_count


func _spawn(i: int, anywhere := false) -> void:
	fresh[i] = 0
	shell[i] = 0
	roll_t[i] = 0.0
	sealed[i] = 0
	var k := kind_pool[randi() % kind_pool.size()] if not kind_pool.is_empty() else pick_kind(0.45)   # lợn từ 52% xuống 41% bầy
	var p := Vector2.ZERO
	if anywhere:
		p = Vector2(randf_range(-arena_half.x, arena_half.x), randf_range(-arena_half.y, arena_half.y))
		if p.length() < 4.0:
			p = p.normalized() * 4.0 + Vector2(0.01, 0)
	else:
		# hồi sinh ở mép sân
		var side := randi() % 4
		match side:
			0: p = Vector2(randf_range(-arena_half.x, arena_half.x), -arena_half.y)
			1: p = Vector2(randf_range(-arena_half.x, arena_half.x), arena_half.y)
			2: p = Vector2(-arena_half.x, randf_range(-arena_half.y, arena_half.y))
			3: p = Vector2(arena_half.x, randf_range(-arena_half.y, arena_half.y))
	pos[i] = p
	target[i] = p
	vel[i] = Vector2.ZERO
	atk_cd[i] = randf_range(2.0, 4.5)
	atk_wind[i] = 0.0
	kind[i] = k
	hp[i] = float(skin(k).hp) * HP_SCALE * test_hp_mult
	state[i] = 1
	flash[i] = 0.0
	flash_fl[i] = 0
	timer[i] = randf()
	anim_t[i] = randf() * 2.0
	burn_t[i] = 0.0
	slow_t[i] = 0.0
	marin_t[i] = 0.0
	tender_t[i] = 0.0
	slice_n[i] = 0
	big[i] = 1.0
	rise[i] = RISE
	soak_t[i] = 0.0
	mark_t[i] = 0.0
	skew_owner[i] = 0
	flat_t[i] = 0.0
	whip_t[i] = 0.0
	car_t[i] = 0.0
	pep_n[i] = 0
	sneeze_t[i] = 0.0
	fire_n[i] = 0
	slow_age[i] = 0.0
	frost_n[i] = 0
	ice[i] = 0
	frozen_t[i] = 0.0
	asleep[i] = 0
	touched[i] = 0
	fuse_t[i] = 0.0


# ---- lưới ô phẳng: head[ô] = con đầu tiên, nxt[con] = con tiếp theo cùng ô (-1 = hết)
var _gw := 0
var _gh := 0
var _gorigin := Vector2.ZERO
var _head := PackedInt32Array()
var _nxt := PackedInt32Array()
# thông số từng loại quái chép ra mảng cho nhanh (tránh tra Dictionary mỗi con)
var _t_speed := PackedFloat32Array()
var _t_radius := PackedFloat32Array()
var _t_hurt := PackedInt32Array()
var _t_walk: Array[PackedInt32Array] = []
var _t_wind: Array[PackedInt32Array] = []
## hình theo hướng màn hình: [ngang, trước (chạy xuống), sau (chạy lên)]
var _t_walk3: Array = []
var _t_wind3: Array = []
var _t_hurt3: Array = []
## hướng đang quay của từng con: 0 ngang, 1 trước, 2 sau
var face := PackedByteArray()
## 1 = đã bị Bẻ bộ phận giữ đòn (nanh, sừng, vây, nấm): con này không ra đòn đặc biệt nữa
var sealed := PackedByteArray()
var _cam_right := Vector2.RIGHT
var _cam_up := Vector2.UP


func _init_tables() -> void:
	_gorigin = -arena_half - Vector2(2, 2)
	_gw = int(ceil((arena_half.x * 2.0 + 4.0) / CELL)) + 1
	_gh = int(ceil((arena_half.y * 2.0 + 4.0) / CELL)) + 1
	_head.resize(_gw * _gh)
	_nxt.resize(MAX)
	for ti in TYPES.size():
		var t: Dictionary = skin(ti)
		_t_speed.append(t.speed)
		_t_radius.append(t.radius)
		_t_hurt.append(t.hurt)
		_t_walk.append(PackedInt32Array(t.walk))
		_t_wind.append(PackedInt32Array(t.get("wind", t.walk)))
		_t_walk3.append([_t_walk[-1], PackedInt32Array(t.get("walk_s", t.walk)), PackedInt32Array(t.get("walk_n", t.walk))])
		_t_wind3.append([_t_wind[-1], PackedInt32Array(t.get("wind_s", t.get("wind", t.walk))), PackedInt32Array(t.get("wind_n", t.get("wind", t.walk)))])
		_t_hurt3.append(PackedInt32Array([t.hurt, t.get("hurt_s", t.hurt), t.get("hurt_n", t.hurt)]))


## Đổi cỡ sân (phòng rộng hơn): tính lại lưới tra cứu.
func set_arena_half(v: Vector2) -> void:
	arena_half = v
	if _gw == 0:
		return
	_gorigin = -arena_half - Vector2(2, 2)
	_gw = int(ceil((arena_half.x * 2.0 + 4.0) / CELL)) + 1
	_gh = int(ceil((arena_half.y * 2.0 + 4.0) / CELL)) + 1
	_head.resize(_gw * _gh)


func _cell_xy(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x - _gorigin.x) / CELL), 0, _gw - 1),
			clampi(int((p.y - _gorigin.y) / CELL), 0, _gh - 1))


func _build_grid() -> void:
	if _gw == 0:
		_init_tables()
	_head.fill(-1)
	for i in high:
		if state[i] != 1:
			continue
		var c := _cell_xy(pos[i])
		var idx := c.y * _gw + c.x
		_nxt[i] = _head[idx]
		_head[idx] = i


func simulate(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:   # hướng phải / lên của màn hình trên mặt đất, để chọn hình ngang / trước / sau
		var bx := cam.global_basis.x
		var bz := cam.global_basis.z
		_cam_right = Vector2(bx.x, bx.z).normalized()
		_cam_up = -Vector2(bz.x, bz.z).normalized()
	hit_crit = false
	hit_prep = ""
	last_kills.clear()
	_build_grid()
	_process_pending()
	var pl_pos: Array[Vector2] = []
	var pl_nodes: Array[Node3D] = []
	for p in players:
		if p is Node3D and not p.get(&"dead"):
			pl_pos.append(Vector2(p.global_position.x, p.global_position.z))
			pl_nodes.append(p)
	var npl := pl_pos.size()
	var steer := minf(1.0, 6.0 * delta)
	_winding = 0
	_atk_gap -= delta
	alive_count = 0
	for i in high:
		var st := state[i]
		if st == 0:
			continue
		if st == 2:
			timer[i] += delta
			flash[i] = 0.0
			if timer[i] > DISSOLVE_T:
				if endless:
					_spawn(i)
				else:
					state[i] = 0
			continue
		# cháy: mất máu theo thời gian
		if burn_t[i] > 0.0:
			burn_t[i] -= delta
			hp[i] -= burn_dps[i] * delta
			if hp[i] <= 0.0:
				# cháy tới chết = Nướng
				fresh[i] = 1 if (shell[i] == 0 and TYPES[kind[i]].get("prep", "") == "roast") else 0
				_kill(i)
				continue
		elif fire_n[i] > 0:
			fire_n[i] = 0
		if fuse_t[i] > 0.0:
			fuse_t[i] -= delta
			if fuse_t[i] <= 0.0:
				fuse_pops.append([pos[i], fuse_dmg[i] * (1.0 + 0.25 * fuse_hits[i])])
		alive_count += 1
		var k := kind[i]
		if rise[i] > 0.0:
			rise[i] -= delta
			anim_t[i] += delta
			flash[i] = maxf(0.0, flash[i] - delta * 6.0)
			continue
		var p := pos[i]
		var r := _t_radius[k] * big[i]
		var spd_mult := 1.0 / sqrt(big[i])
		if slow_t[i] > 0.0:
			slow_t[i] -= delta
			slow_age[i] += delta
			spd_mult *= 1.0 - slow_amt[i]
		else:
			slow_age[i] = 0.0
		if marin_t[i] > 0.0:
			marin_t[i] -= delta
		if tender_t[i] > 0.0:
			tender_t[i] -= delta
			spd_mult = 0.0  # choáng: đứng yên
		if slice_n[i] > 0:
			slice_t[i] -= delta
			if slice_t[i] <= 0.0:
				slice_n[i] = 0
		if soak_t[i] > 0.0:
			soak_t[i] -= delta
		if mark_t[i] > 0.0:
			mark_t[i] -= delta
		if flat_t[i] > 0.0:
			flat_t[i] -= delta
		if car_t[i] > 0.0:
			car_t[i] -= delta
		if whip_t[i] > 0.0 or sneeze_t[i] > 0.0 or frozen_t[i] > 0.0:
			# lơ lửng trong bọt kem / đang hắt xì / đóng băng / ngủ: không đi, không cắn
			whip_t[i] = maxf(whip_t[i] - delta, 0.0)
			frozen_t[i] = maxf(frozen_t[i] - delta, 0.0)
			if frozen_t[i] <= 0.0:
				asleep[i] = 0
				ice[i] = 0
			sneeze_t[i] = maxf(sneeze_t[i] - delta, 0.0)
			pos[i] += vel[i] * delta
			vel[i] = vel[i].move_toward(Vector2.ZERO, 12.0 * delta)
			pos[i].x = clampf(pos[i].x, -arena_half.x, arena_half.x)
			pos[i].y = clampf(pos[i].y, -arena_half.y, arena_half.y)
			anim_t[i] += delta
			flash[i] = maxf(0.0, flash[i] - delta * 6.0)
			frame[i] = _t_hurt[k]
			continue
		if skew_owner[i] != 0:
			# đang bị xâu trên que: người chơi giữ vị trí (horde_test đặt), không đi, không cắn
			skew_t[i] -= delta
			if skew_t[i] <= 0.0:
				skew_owner[i] = 0
			anim_t[i] += delta
			flash[i] = maxf(0.0, flash[i] - delta * 6.0)
			frame[i] = _t_hurt[k]
			continue
		# đuổi theo người chơi gần nhất
		var best := -1
		var best_d := INF
		for j in npl:
			var d := p.distance_squared_to(pl_pos[j])
			if d < best_d:
				best_d = d
				best = j
		var desired := Vector2.ZERO
		if best >= 0:
			var dl := sqrt(best_d)
			var to_pl := (pl_pos[best] - p) / maxf(dl, 0.01)
			# dừng ở rìa người chơi (vây quanh) thay vì chồng lên đúng tâm
			# đứng thành nhiều lớp so le (thú to: cả bầy dồn vào cùng một vòng là chồng lên nhau thành cục)
			if dl > r + 0.55 + float(i % 3) * 0.9:
				desired = to_pl * (_t_speed[k] * spd_mult)
			elif dl > 0.01:
				desired = -to_pl * 1.5
			# Bắp giữ khoảng cách: quá gần thì lùi, vừa tầm thì đi vòng quanh
			var kite_lo := 5.5
			if k == 1 and dl < 8.0:
				desired = Vector2.ZERO   # bắp đứng gác: vào tầm là đứng yên bắn hạt
			elif k == 3 and atk_wind[i] <= 0.0:
				if dl < kite_lo:
					desired = -to_pl * _t_speed[k] * spd_mult
				elif dl < kite_lo + 2.0:
					var side := 1.0 if (i % 2) == 0 else -1.0
					desired = Vector2(-to_pl.y, to_pl.x) * side * _t_speed[k] * 0.6 * spd_mult
			# ---- gồng / ra đòn
			if atk_wind[i] > 0.0:
				_winding += 1
				atk_wind[i] -= delta
				desired = Vector2.ZERO
				flash[i] = 0.2 + 0.2 * sin(anim_t[i] * 30.0)
				if atk_kind[i] == Atk.BOMB:
					big[i] = minf(big[i] + delta * 0.5, 1.6)  # phình lên trước khi nổ
				if atk_wind[i] <= 0.0:
					atk_cd[i] = randf_range(3.5, 5.5)
					attack_events.append([atk_kind[i], i, p, atk_dir[i], 1])
					if atk_kind[i] == Atk.ROLL:
						roll_t[i] = ROLL_TIME
					elif atk_kind[i] == Atk.TORNADO:   # sói hiện ra ngay tâm cú đạp
						p += atk_dir[i]
						vel[i] = Vector2.ZERO
			else:
				atk_cd[i] -= delta
				if atk_cd[i] <= 0.0 and _winding < MAX_WINDING and _atk_gap <= 0.0 and tender_t[i] <= 0.0:
					var a := -1
					if k == 1 and dl < 8.0:
						a = Atk.FAN if big[i] >= 1.4 else Atk.BOLT
					elif k == 0 and big[i] >= 1.4 and dl < 3.2:
						a = Atk.SLAM
					elif k == WOLF and dl < 7.5 and dl > 2.5 and randf() < 0.45 and i != boss_idx:
						a = Atk.TORNADO
					elif (k == 0 or k == WOLF) and dl < 6.0 and dl > 1.5 and i != boss_idx:
						a = Atk.ROLL  # anh đào lăn thẳng một đường (báo trước bằng vạch)
					elif k == 2 and big[i] >= 1.4 and dl < 3.5:
						a = Atk.RING
					elif k == 2 and dl < 3.0:
						a = Atk.CONE
					elif k == 3 and dl < 9.5:
						a = Atk.SPORE3 if big[i] >= 1.4 else Atk.SPORE
					if a >= 0 and i != boss_idx and sealed[i] == 0:
						atk_kind[i] = a
						atk_wind[i] = ATK_WIND[a]
						# bào tử: lưu cả khoảng cách (điểm rơi = vị trí quái + atk_dir)
						atk_dir[i] = to_pl * dl if (a == Atk.SPORE or a == Atk.SPORE3 or a == Atk.TORNADO) else to_pl
						_winding += 1
						_atk_gap = ATK_GAP
						attack_events.append([a, i, p, atk_dir[i], 0])
					else:
						atk_cd[i] = 0.5
			# cắn người chơi
			timer[i] -= delta
			if dl < r + 0.45 and timer[i] <= 0.0:
				timer[i] = 1.2
				player_contact.emit(pl_nodes[best], Vector3(p.x, 0, p.y))
		# đẩy nhau ra (chỉ xét 9 ô lưới xung quanh)
		var push := Vector2.ZERO
		var c := _cell_xy(p)
		var reach := r + 1.0   # bán kính to nhất của con khác
		for gz in range(maxi(c.y - 1, 0), mini(c.y + 2, _gh)):
			for gx in range(maxi(c.x - 1, 0), mini(c.x + 2, _gw)):
				var j := _head[gz * _gw + gx]
				while j != -1:
					if j != i:
						var dv := p - pos[j]
						# thú nhìn ngang dài hơn cao: tính khoảng cách theo hình bầu dục (trục ngang màn hình co 0.6)
						# -> hai con đứng cạnh nhau theo chiều ngang bị đẩy xa hơn, khỏi chồng thân lên nhau
						var ev := Vector2(dv.dot(_cam_right) * 0.6, dv.dot(_cam_up))
						var dd := ev.length_squared()
						if dd < reach * reach and dd > 0.000001:
							var min_d := r + _t_radius[kind[j]] * big[j]
							var dist := sqrt(dd)
							if dist < min_d:
								push += dv * ((min_d - dist) / dist)
					j = _nxt[j]
		var v := vel[i].lerp(desired, steer)
		if roll_t[i] > 0.0:
			# đang lăn: lao thẳng theo vạch đã báo, không bẻ lái
			roll_t[i] -= delta
			v = atk_dir[i] * ROLL_SPEED
		vel[i] = v
		p += v * delta + push * 0.7
		# cột đá + tường
		for pil in pillars:
			var dp := p - Vector2(pil.x, pil.y)
			var need := pil.z + r
			if dp.length_squared() < need * need:
				p = Vector2(pil.x, pil.y) + dp.normalized() * need
		for rc in rects:
			var g := rc.grow(r)
			if g.has_point(p):
				# đẩy ra cạnh gần nhất
				var dl := p.x - g.position.x
				var dr := g.end.x - p.x
				var dt := p.y - g.position.y
				var db := g.end.y - p.y
				var m := minf(minf(dl, dr), minf(dt, db))
				if m == dl: p.x = g.position.x
				elif m == dr: p.x = g.end.x
				elif m == dt: p.y = g.position.y
				else: p.y = g.end.y
				if roll_t[i] > 0.0:   # đang húc lăn: đâm vào gỗ -> choáng
					roll_t[i] = 0.0
					vel[i] = Vector2.ZERO
					sneeze_t[i] = STUN_TIME
					flash[i] = 1.0
					stun_events.append(p)
		p.x = clampf(p.x, -arena_half.x, arena_half.x)
		p.y = clampf(p.y, -arena_half.y, arena_half.y)
		pos[i] = p
		var f := maxf(0.0, flash[i] - delta * 6.0)
		flash[i] = f
		var at := anim_t[i] + delta
		anim_t[i] = at
		var sx := v.dot(_cam_right)
		var sy := v.dot(_cam_up)
		if absf(sx) > 0.1:
			flip[i] = 1 if sx < 0.0 else 0
		if v.length_squared() > 0.04:   # chạy gần thẳng lên / xuống màn hình mới dùng hình sau / trước
			face[i] = (2 if sy > 0.0 else 1) if absf(sy) > absf(sx) * 1.6 else 0
		var fc := face[i]
		var walk: PackedInt32Array = _t_walk3[k][fc]
		if atk_wind[i] > 0.0:  # đang gồng: hình tích lực theo tiến độ
			var wf: PackedInt32Array = _t_wind3[k][fc]
			var prog := 1.0 - atk_wind[i] / float(ATK_WIND[atk_kind[i]])
			frame[i] = wf[clampi(int(prog * wf.size()), 0, wf.size() - 1)]
			if atk_kind[i] == Atk.TORNADO and prog > TORNADO_HIDE:
				frame[i] = HIDDEN_FRAME   # đang ở trong lốc
		else:
			frame[i] = _t_hurt3[k][fc] if f > 0.3 else walk[int(at * 8.0) % walk.size()]


func _kill(i: int) -> void:
	state[i] = 2
	timer[i] = 0.0
	frame[i] = _t_hurt[kind[i]]
	kills += 1
	last_kills.append(pos[i])
	if death_events.size() < 64:
		death_events.append([pos[i], int(kind[i]), big[i], fresh[i] == 1])
	if fuse_t[i] > 0.0:
		fuse_t[i] = 0.0
		fuse_pops.append([pos[i], fuse_dmg[i] * 0.5])


## Loại quái ngẫu nhiên: 0 anh đào, 1 bắp, 2 ớt, 3 nấm.
## Đĩa Thế Giới: loài quái của khu đang đứng (rỗng = trộn theo tỉ lệ cũ)
var kind_pool := PackedInt32Array()


static func pick_kind(corn_ratio: float) -> int:
	var r := randf()
	if r < CHILI_RATIO:
		return 2
	if r < CHILI_RATIO + SHROOM_RATIO:
		return 3
	return 1 if randf() < corn_ratio else 0


## Chế độ phòng: gọi một đợt quái ở mép sân (xa người chơi). Trả về các ô đã dùng.
func spawn_group(count: int, corn_ratio := 0.3, scale := 1.0, hp_mult := 1.0) -> PackedInt32Array:
	var out := PackedInt32Array()
	var i := 0
	while out.size() < count and i < MAX:
		if state[i] == 0:
			_spawn(i)
			kind[i] = kind_pool[randi() % kind_pool.size()] if not kind_pool.is_empty() else pick_kind(corn_ratio)
			big[i] = scale
			hp[i] = float(skin(kind[i]).hp) * HP_SCALE * hp_mult
			# tinh anh "Thượng Hạng": có vỏ (boss thì không)
			shell[i] = PrepData.SHELL_HITS * PrepData.SHELL_CHIP if (scale >= 1.4 and scale < 2.4 and TYPES[kind[i]].has("prep")) else 0
			flash[i] = 1.0
			out.append(i)
			high = maxi(high, i + 1)
		i += 1
	return out


## Xoá sạch quái (khi sang phòng mới).
func clear_all() -> void:
	for j in high:
		state[j] = 0
		skew_owner[j] = 0
	_pending.clear()
	fx_events.clear()
	dmg_events.clear()
	death_events.clear()
	boss_idx = -1
	boss_dmg_mult = 1.0
	boss_stagger_mult = 1.0
	boss_poise_in = 0.0
	boss_poise_k = 1.0
	high = 0
	alive_count = 0


## Chủ phòng tính một nhát chém: trúng mọi con trong cung trước mặt. Trả về số con trúng.
## facing = Vector2.ZERO: trúng cả vòng tròn. burn/slow: hiệu ứng từ món ăn.
func apply_hit(origin: Vector2, facing: Vector2, radius: float, damage: float, knock: float,
		burn := 0.0, slow := 0.0, status := 0) -> int:
	if _gw == 0:
		_build_grid()
	last_hits.clear()
	last_kills.clear()
	var hits := 0
	var cmin := _cell_xy(origin - Vector2(radius + 0.5, radius + 0.5))
	var cmax := _cell_xy(origin + Vector2(radius + 0.5, radius + 0.5))
	for gz in range(cmin.y, cmax.y + 1):
		for gx in range(cmin.x, cmax.x + 1):
			var i := _head[gz * _gw + gx]
			while i != -1:
				var nxt_i := _nxt[i]
				if state[i] == 1 and _in_arc(pos[i], _t_radius[kind[i]] * big[i], origin, facing, radius):
					var dv: Vector2 = pos[i] - origin
					_damage(i, damage, dv.normalized() * knock, burn, slow)
					if status == STATUS_MARINATE:
						marin_t[i] = 7.0
					elif status == STATUS_TENDER:
						tender_t[i] = 1.0
					elif status == STATUS_SLICE:
						add_slice(i)
					elif status == STATUS_SOAK:
						soak_t[i] = 6.0
					elif status == STATUS_MARK:
						mark_t[i] = 6.0
					hits += 1
				i = nxt_i
	return hits


## Rắc Tiêu: +n tầng, đủ 5 thì hắt xì (khựng 1 giây, hắt văng quái xung quanh).
func add_pepper(i: int, n := 1) -> void:
	if state[i] != 1 or sneeze_t[i] > 0.0:
		return
	var v := pep_n[i] + n
	if v >= 5:
		pep_n[i] = 0
		sneeze_t[i] = 1.0
		_pending.append([2, pos[i], 0.0])
	else:
		pep_n[i] = v


## Chủ phòng: xử lý hiệu ứng dây chuyền đã hẹn (ngoài nhát đánh để không làm rối last_hits).
func _process_pending() -> void:
	if _pending.is_empty():
		return
	var list := _pending
	_pending = []
	for e in list.slice(0, 24):
		var t: int = e[0]
		var p: Vector2 = e[1]
		match t:
			0:  # vỏ đường vỡ: mảnh kẹo bắn ra xung quanh
				apply_hit(p, Vector2.ZERO, 1.5, 22.0 + e[2] * 0.3, 3.0)
			1:  # quái dẹt trượt va vào quái khác
				apply_hit(p, Vector2.ZERO, 0.9, e[2] * 0.4, 2.0)
			2:  # hắt xì: hắt văng quái xung quanh
				apply_hit(p, Vector2.ZERO, 1.4, 4.0, 5.0)
		fx_events.append([t, p])


## Kéo quái quanh một điểm về phía điểm đó (Cán Bột lăn, Phới Lồng xoáy).
func pull_toward(p: Vector2, radius: float, speed: float) -> int:
	var n := 0
	var r2 := radius * radius
	for i in high:
		if state[i] != 1 or skew_owner[i] != 0:
			continue
		var d := p - pos[i]
		var l2 := d.length_squared()
		if l2 > r2 or l2 < 0.05:
			continue
		vel[i] = d.normalized() * speed * clampf(sqrt(l2), 0.4, 1.0)
		n += 1
	return n


## Con đầu tiên trên đường bắn (Cối Xay Tiêu). Bỏ qua con đang hắt xì để hạt tiêu bay tiếp.
func first_in_line(origin: Vector2, dir: Vector2, length: float, width: float) -> int:
	var best := -1
	var bt := length
	for i in high:
		if state[i] != 1 or sneeze_t[i] > 0.0:
			continue
		var rel := pos[i] - origin
		var t := rel.dot(dir)
		if t < 0.0 or t > bt:
			continue
		if absf(rel.cross(dir)) <= width + _t_radius[kind[i]] * big[i]:
			best = i
			bt = t
	return best


func add_slice(i: int) -> void:
	slice_n[i] = mini(slice_n[i] + 1, 5)
	slice_t[i] = 5.0


## Gây hiệu ứng vùng không kèm sát thương (vũng nước dùng): chậm + Ngấm Nước Dùng.
func affect_area(origin: Vector2, radius: float, slow: float, soak: float) -> void:
	for i in high:
		if state[i] == 1 and pos[i].distance_squared_to(origin) <= radius * radius:
			if slow > 0.0:
				if slow_t[i] <= 0.0:
					slow_amt[i] = 0.0
				slow_t[i] = maxf(slow_t[i], 0.5)
				slow_amt[i] = maxf(slow_amt[i], slow)
			if soak > 0.0:
				soak_t[i] = maxf(soak_t[i], soak)


## Đánh đúng một con (Món Chớp Nhoáng nhắm từng con). Kết quả nằm trong last_hits / last_kills.
func hit_one(i: int, damage: float) -> void:
	last_hits.clear()
	last_kills.clear()
	if state[i] == 1:
		_damage(i, damage, Vector2.ZERO)


func max_hp_of(i: int) -> float:
	return float(TYPES[kind[i]].hp)


func _damage(i: int, damage: float, knock_v: Vector2, burn := 0.0, slow := 0.0) -> void:
	if mark_t[i] > 0.0:
		damage *= 1.3
	if i == boss_idx:
		damage *= boss_dmg_mult * boss_stagger_mult
		if boss_shield <= 0.0:
			boss_poise_in += boss_poise_k * (3.0 + minf(damage, 120.0) * 0.22)
	var shat := false
	if asleep[i] != 0:
		asleep[i] = 0
		frozen_t[i] = 0.0
		damage *= 1.5
	elif frozen_t[i] > 0.0 and ice[i] == 1:
		# VỠ BĂNG: đánh con đang đóng băng = +80% sát thương, host bắn mảnh băng sang con gần
		frozen_t[i] = 0.0
		frost_n[i] = 0
		ice[i] = 0
		damage *= 1.8
		shat = true
		shattered.append([i, damage])
	elif slow > 0.0:
		frost_n[i] = mini(frost_n[i] + 1, 4)
		if frost_n[i] >= 4:
			frost_n[i] = 0
			frozen_t[i] = 1.5 if i != boss_idx else 0.4
			ice[i] = 1
			froze.append(i)
	if touched[i] == 0:
		touched[i] = 1
		fresh_hits.append(i)
	if burn_t[i] > 0.0:
		hot_hits.append(i)
	if fuse_t[i] > 0.0:
		fuse_hits[i] = mini(fuse_hits[i] + 1, 40)
	if skew_owner[i] != 0:
		knock_v = Vector2.ZERO  # đang nằm trên que: không bị hất văng
	# --- sơ chế: vỏ tinh anh trước, rồi cách của loài
	var weak: String = TYPES[kind[i]].get("prep", "")
	var big_hit := hit_crit
	var right := false
	if weak != "" and i != boss_idx:
		if shell[i] > 0:
			# vỏ = SHELL_HITS nấc, mỗi nấc SHELL_CHIP điểm: đúng cách phá 1 nấc/nhát, dụng cụ khác chỉ mẻ 1 điểm
			var before := ceili(shell[i] / float(PrepData.SHELL_CHIP))
			if hit_prep == PrepData.shell_prep(weak):
				shell[i] = maxi(shell[i] - PrepData.SHELL_CHIP, 0)
			else:
				damage *= PrepData.SHELL_ABSORB
				if hit_prep != "":
					shell[i] -= 1
			var after := ceili(shell[i] / float(PrepData.SHELL_CHIP))
			if after < before:
				prep_events.append([pos[i], "broken" if shell[i] == 0 else "crack", PrepData.SHELL_HITS - after])
			elif hit_prep != "" and hit_prep != PrepData.shell_prep(weak) and randf() < 0.25:
				prep_events.append([pos[i], "tough", 0])
		elif hit_prep == weak:
			right = true
			damage *= PrepData.WEAK_MULT
			big_hit = true
			prep_events.append([pos[i], weak, 0])
	fresh[i] = 1 if right else 0
	if i == boss_idx and boss_shield > 0.0:
		# khiên: đỡ hết sát thương; đúng cách phá thì khiên mòn nhanh, sai cách chỉ 15%
		var sk := 0.15
		match boss_shield_key:
			"frost": sk = 6.0 if shat else (3.0 if slow > 0.0 else 0.15)
			"fire": sk = 3.0 if burn > 0.0 else 0.15
			"any": sk = 1.0
		if shield_blast:
			sk = maxf(sk, 6.0 if boss_shield_key == "fire" else 4.0)
		boss_shield = maxf(boss_shield - damage * sk, 0.0)
		damage = 0.0
	hp[i] -= damage
	if dmg_events.size() < 300 and damage > 0.0:
		dmg_events.append([pos[i], damage, dmg_owner, int(kind[i]), big_hit])
	flash[i] = 1.0
	flash_fl[i] = hit_flavor
	if car_t[i] > 0.0 and damage >= 20.0:
		car_t[i] = 0.0
		_pending.append([0, pos[i], damage])
	if flat_t[i] > 0.0 and knock_v != Vector2.ZERO and damage >= 8.0:
		knock_v *= 2.4   # quái dẹt trượt đi như đĩa khúc côn cầu
		_pending.append([1, pos[i] + knock_v.normalized() * 0.8, damage])
	if knock_v != Vector2.ZERO:
		# quái to chịu hất kém hơn; vừa bị hất xong thì lần sau chỉ còn 20% -> vẫn lấn vào được
		var now := Time.get_ticks_msec() * 0.001
		knock_v /= maxf(big[i], 1.0)
		if now - knock_at[i] < KNOCK_RESIST_T:
			knock_v *= 0.2
		else:
			knock_at[i] = now
		vel[i] = knock_v
	last_hits.append(i)
	if burn > 0.0:
		burn_t[i] = 3.0
		burn_dps[i] = maxf(burn_dps[i], burn)
	if slow > 0.0:
		slow_t[i] = 2.0
		slow_amt[i] = clampf(slow, 0.0, 0.8)
	if hp[i] <= 0.0:
		_kill(i)


## Chém theo đường thẳng (dao bay). Trả về số con trúng.
func apply_line(origin: Vector2, dir: Vector2, length: float, width: float, damage: float,
		burn := 0.0) -> int:
	last_hits.clear()
	last_kills.clear()
	var hits := 0
	for i in high:
		if state[i] != 1:
			continue
		var rel := pos[i] - origin
		var t := rel.dot(dir)
		if t < 0.0 or t > length:
			continue
		if absf(rel.cross(dir)) <= width + _t_radius[kind[i]] * big[i]:
			_damage(i, damage, dir * 3.0, burn)
			hits += 1
	return hits


## Các con còn sống gần một điểm nhất (cho sét lan), bỏ qua những con trong exclude.
func nearest_alive(origin: Vector2, count: int, max_dist: float, exclude: PackedInt32Array) -> PackedInt32Array:
	var cand: Array = []
	var md2 := max_dist * max_dist
	for i in high:
		if state[i] != 1 or exclude.has(i):
			continue
		var d := pos[i].distance_squared_to(origin)
		if d <= md2:
			cand.append([d, i])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var out := PackedInt32Array()
	for c in cand.slice(0, count):
		out.append(c[1])
	return out


## Vị trí các con trong tầm chém (chỉ để vẽ tia lửa trúng đòn, chạy trên mọi máy).
func enemies_in_arc(origin: Vector2, facing: Vector2, radius: float, max_n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _gw == 0:
		_init_tables()
	for i in high:
		if state[i] == 1 and _in_arc(pos[i], _t_radius[kind[i]] * big[i], origin, facing, radius):
			out.append(pos[i])
			if out.size() >= max_n:
				break
	return out


func _in_arc(p: Vector2, r: float, origin: Vector2, facing: Vector2, radius: float) -> bool:
	var dv := p - origin
	var d := dv.length()
	if d > radius + r:
		return false
	return d <= 0.3 or dv.normalized().dot(facing) >= -0.1


## Máy khách: nháy trắng ngay những con trong tầm chém (chỉ là hình ảnh, chủ phòng vẫn quyết định
## sát thương). Giúp đòn chém có cảm giác tức thì dù mạng chậm.
func predict_hit(origin: Vector2, facing: Vector2, radius: float) -> void:
	if _gw == 0:
		_init_tables()
	for i in high:
		if state[i] == 1 and _in_arc(pos[i], _t_radius[kind[i]] * big[i], origin, facing, radius):
			flash[i] = 1.0
			frame[i] = _t_hurt[kind[i]]


# =================================================================== MẠNG
## Ảnh chụp một đoạn quái [start, start+count): 10 byte đầu (tổng số ô, đầu đoạn, số con, số con đã giết)
## + 11 byte mỗi con (2 byte trạng thái, 1 byte cỡ). Chia đoạn để mỗi gói nằm gọn trong 1 gói mạng.
const SNAP_CHUNK := 120
func make_snapshot(start := 0, count := -1) -> PackedByteArray:
	if count < 0:
		count = high - start
	count = clampi(count, 0, high - start)
	var sp := StreamPeerBuffer.new()
	sp.put_u16(high)
	sp.put_u16(start)
	sp.put_u16(count)
	sp.put_u32(kills)
	for i in range(start, start + count):
		var p := pos[i]
		sp.put_16(int(p.x * 100.0))
		sp.put_16(int(p.y * 100.0))
		sp.put_u8(kind[i] | (state[i] << 4))
		sp.put_u8(frame[i])
		sp.put_u8(int(flash[i] * 127.0) << 1 | flip[i])
		sp.put_u8(int(clampf(timer[i] / DISSOLVE_T, 0.0, 1.0) * 255.0) if state[i] == 2 else 0)
		sp.put_u8((1 if marin_t[i] > 0.0 else 0) | (2 if tender_t[i] > 0.0 else 0)
				| (4 if slice_n[i] > 0 else 0) | (8 if skew_owner[i] != 0 else 0)
				| (16 if soak_t[i] > 0.0 else 0) | (32 if mark_t[i] > 0.0 else 0))
		sp.put_u8(clampi(int(big[i] * 20.0), 1, 255))
		sp.put_u8((1 if flat_t[i] > 0.0 else 0) | (2 if whip_t[i] > 0.0 else 0)
				| (4 if car_t[i] > 0.0 else 0) | (8 if sneeze_t[i] > 0.0 else 0) | (mini(pep_n[i], 7) << 4))
	return sp.data_array


func apply_snapshot(data: PackedByteArray) -> void:
	var sp := StreamPeerBuffer.new()
	sp.data_array = data
	var n := sp.get_u16()
	var start := sp.get_u16()
	var count := sp.get_u16()
	kills = sp.get_u32()
	for i in range(start, mini(start + count, state.size())):
		var x := sp.get_16() / 100.0
		var z := sp.get_16() / 100.0
		var ks := sp.get_u8()
		var was := state[i]
		kind[i] = ks & 15
		state[i] = ks >> 4
		frame[i] = sp.get_u8()
		var fl := sp.get_u8()
		flip[i] = fl & 1
		flash[i] = maxf(flash[i], float(fl >> 1) / 127.0)
		timer[i] = sp.get_u8() / 255.0
		var stb := sp.get_u8()
		marin_t[i] = 1.0 if stb & 1 else 0.0
		tender_t[i] = 1.0 if stb & 2 else 0.0
		slice_n[i] = 1 if stb & 4 else 0
		skew_owner[i] = 1 if stb & 8 else 0
		soak_t[i] = 1.0 if stb & 16 else 0.0
		mark_t[i] = 1.0 if stb & 32 else 0.0
		big[i] = sp.get_u8() / 20.0
		var st2 := sp.get_u8()
		flat_t[i] = 1.0 if st2 & 1 else 0.0
		whip_t[i] = 1.0 if st2 & 2 else 0.0
		car_t[i] = 1.0 if st2 & 4 else 0.0
		sneeze_t[i] = 1.0 if st2 & 8 else 0.0
		pep_n[i] = (st2 >> 4) & 7
		target[i] = Vector2(x, z)
		if was == 0 and state[i] == 1:
			rise[i] = RISE   # máy khách cũng thấy quái chui lên
		if was == 0 or pos[i].distance_squared_to(target[i]) > 9.0:
			pos[i] = target[i]   # vừa hồi sinh hoặc lệch quá xa: dịch chuyển thẳng
	for i in range(n, high):
		state[i] = 0
	high = n
	alive_count = 0
	for i in high:
		if state[i] == 1:
			alive_count += 1


func client_update(delta: float) -> void:
	if _gw == 0:
		_init_tables()
	var a := 1.0 - exp(-15.0 * delta)
	for i in high:
		if state[i] != 0:
			if rise[i] > 0.0:
				rise[i] -= delta
			anim_t[i] += delta
			pos[i] = pos[i].lerp(target[i], a)
			var f := maxf(0.0, flash[i] - delta * 6.0)
			flash[i] = f
			if f > 0.3 and state[i] == 1:
				frame[i] = _t_hurt[kind[i]]


# =================================================================== VẼ
## Khung sheet thường (4x4: idle 0-3, walk 4-7, wind 8-11, hurt 12) -> sheet tinh anh 8x4
static func _elite_frame(f: int, t: float) -> int:
	if f >= 12:
		return 24 + int(t * 12.0) % 4
	if f >= 8:
		return 16 + (f - 8) * 2 + int(t * 10.0) % 2
	if f >= 4:
		return 8 + int(t * 10.0) % 8
	return int(t * 8.0) % 8


func render() -> void:
	# mỗi loại quái: điền một buffer rồi giao cho MultiMesh trong một lần gọi
	for k in _mm.size():
		var nb: PackedFloat32Array = _buf[k]
		var has_e := _elite_mm.has(k)
		var eb: PackedFloat32Array = _elite_buf[k] if has_e else nb
		var c := 0
		var ec := 0
		for i in high:
			var st := state[i]
			if st == 0 or kind[i] != k:
				continue
			var el := has_e and big[i] > 1.2 and ec < 64
			var b := _row
			var o := 0
			var p := pos[i]
			var sc := _draw_scale[k]
			var sx := sc
			var sy := sc
			var dy := -0.95 * sc * clampf(rise[i] / RISE, 0.0, 1.0)   # chui từ đất lên
			if flat_t[i] > 0.0:
				sx = sc * 1.4   # Cán Dẹt: bẹp như bánh kếp
				sy = sc * 0.42
			if whip_t[i] > 0.0:
				dy += (0.9 + 0.12 * sin(anim_t[i] * 5.0)) * minf(whip_t[i] * 3.0, 1.0)   # lơ lửng trong bọt kem
			if sneeze_t[i] > 0.0:
				sx *= 1.0 + 0.15 * absf(sin(anim_t[i] * 22.0))   # hắt xì: giật giật
			b[o] = sx; b[o + 1] = 0.0; b[o + 2] = 0.0; b[o + 3] = p.x
			b[o + 4] = 0.0; b[o + 5] = sy; b[o + 6] = 0.0; b[o + 7] = dy
			b[o + 8] = 0.0; b[o + 9] = 0.0; b[o + 10] = sx; b[o + 11] = p.y
			# màu theo trạng thái: tím bóng = Ướp Rượu, vàng nhấp nháy = Dần Mềm
			var cr := 1.0
			var cg := 1.0
			var cb := 1.0
			if big[i] > 1.2:
				cr = 1.2; cg = 1.05; cb = 0.8   # tinh anh / boss: ánh vàng
			if marin_t[i] > 0.0:
				cr = 0.85; cg = 0.6; cb = 1.25
			if slice_n[i] > 0:
				var sk := slice_n[i] / 5.0
				cr = 1.0 + 0.4 * sk; cg = 1.0 - 0.45 * sk; cb = 1.0 - 0.4 * sk
			if soak_t[i] > 0.0:
				cr = 0.7; cg = 1.05; cb = 1.3
			if skew_owner[i] != 0:
				cr = 1.25; cg = 0.85; cb = 0.55
			if mark_t[i] > 0.0:
				var mb := 0.5 + 0.5 * sin(anim_t[i] * 18.0)
				cr += 0.5 * mb; cg += 0.5 * mb; cb += 0.5 * mb
			if tender_t[i] > 0.0:
				var blink := 0.75 + 0.25 * sin(anim_t[i] * 30.0)
				cr = 1.3; cg = 1.15 * blink; cb = 0.5
			if flat_t[i] > 0.0:
				cr = 1.2; cg = 1.05; cb = 0.78    # màu bột
			if whip_t[i] > 0.0:
				cr = 1.45; cg = 1.35; cb = 1.45   # bọc bọt kem trắng
			if car_t[i] > 0.0:
				var gl := 0.85 + 0.15 * sin(anim_t[i] * 9.0)
				cr = 1.5 * gl; cg = 0.95 * gl; cb = 0.35   # lớp đường cháy hổ phách
			if pep_n[i] > 0:
				var dk := 1.0 - 0.13 * pep_n[i]
				cr *= dk; cg *= dk; cb *= dk     # lấm tấm tiêu đen
			if sneeze_t[i] > 0.0:
				cr = 1.3; cg = 1.4; cb = 0.8
			if frozen_t[i] > 0.0 and asleep[i] == 0:
				cr = 0.75; cg = 1.15; cb = 1.45   # đóng băng: lạnh xanh
			b[o + 12] = cr; b[o + 13] = cg; b[o + 14] = cb; b[o + 15] = 1.0
			b[o + 16] = _elite_frame(frame[i], anim_t[i]) if el else frame[i]
			b[o + 17] = flash[i] + float(flash_fl[i]) * 2.0
			b[o + 18] = flip[i]
			b[o + 19] = (timer[i] / DISSOLVE_T if is_host else timer[i]) if st == 2 else 0.0
			if el:
				var eo := ec * 20
				for j in 20:
					eb[eo + j] = b[j]
				ec += 1
			else:
				var no := c * 20
				for j in 20:
					nb[no + j] = b[j]
				c += 1
			_row = b
		_buf[k] = nb
		_mm[k].buffer = nb
		_mm[k].visible_instance_count = c
		if has_e:
			_elite_buf[k] = eb
			_elite_mm[k].buffer = eb
			_elite_mm[k].visible_instance_count = ec
	var sb := _shadow_buf
	var n := 0
	for i in high:
		if state[i] != 1:
			continue
		var o := n * 12
		var p := pos[i]
		var ss := big[i] * (1.0 - clampf(rise[i] / RISE, 0.0, 1.0) * 0.7)
		if whip_t[i] > 0.0:
			ss *= 0.6   # đang bay: bóng nhỏ lại
		if frame[i] == HIDDEN_FRAME and kind[i] == WOLF:
			ss = 0.0   # sói trong lốc: không bóng
		sb[o] = ss; sb[o + 1] = 0.0; sb[o + 2] = 0.0; sb[o + 3] = p.x
		sb[o + 4] = 0.0; sb[o + 5] = 1.0; sb[o + 6] = 0.0; sb[o + 7] = 0.02
		sb[o + 8] = 0.0; sb[o + 9] = 0.0; sb[o + 10] = ss; sb[o + 11] = p.y
		n += 1
	_shadow_buf = sb
	_shadow_mm.buffer = sb
	_shadow_mm.visible_instance_count = n if shadow_mode == "blob" else 0
