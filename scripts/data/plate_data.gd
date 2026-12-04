class_name PlateData
extends RefCounted
## Đĩa Thế Giới mở rộng (docs/world_map_design.md, duyệt 2026-12-04): 6 vùng theo DishDB.WHEEL × 5 vòng.
## Mỗi vùng 8 điểm: khu mở vòng 1/2/4/5, hang ẩn (mini boss), trại lửa, boss gác cổng (vòng 3), Bếp Trưởng (vành).
## id = SLOT * 6 + vùng (0..47). Slot 0..3 giữ đúng id cũ (vòng 1, vòng 2, vòng cuối, Bếp Trưởng) để save cũ còn dùng được.
## Đi tiếp: vòng 1 -> 2 -> (hang ẩn) -> gác cổng -> 4 -> (trại) -> 5 -> Bếp Trưởng; khu mở sang vùng kề cùng vòng.
## Lưu mãi ở GameState.meta.plate = {cleared, camps, v}. Đường đi trong chuyến (route) chỉ giữ tạm.

const RINGS := 5
const COUNT := 48
## Loại điểm theo slot và vòng của slot (6 = vành)
const SLOT_KIND := ["zone", "zone", "zone", "chef", "gate", "zone", "side", "camp"]
const SLOT_RING := [1, 2, 5, 6, 3, 4, 2, 4]
## slot của khu mở theo vòng (vòng 3 = gác cổng)
const RING_SLOT := {1: 0, 2: 1, 3: 4, 4: 5, 5: 2}
## Máu quái theo vòng 1..5, vành
const RING_HP := [1.0, 1.4, 1.8, 2.3, 2.7, 3.2]
## Vùng trên đĩa -> vùng cũ trong WorldData (trời, cỏ, đất, vật trang trí)
const LOOK := {"boom": 0, "umami": 1, "shock": 2, "spicy": 3, "sour": 4, "sweet": 5}
## Loài quái chính của vị (HordeManager.TYPES). Ngọt / Chua chưa có loài riêng: quái lẫn, đồ rơi theo vị vùng.
const KIND := {"boom": 0, "shock": 1, "spicy": 2, "umami": 3}
## Tên theo vùng (thứ tự WHEEL): vòng 1, vòng 2, vòng 5, vòng 4, hang ẩn, trại lửa, boss gác cổng
const NAMES := [
	["Cherry Hill", "Ember Patch", "Fuse Grove", "Ash Orchard", "Gourd Burrow", "Spark Camp", "Molten Blast Cherry"],
	["Spice Hollow", "Chili Ridge", "Pepper Gorge", "Cinder Steps", "Bellows Mine", "Ember Camp", "Roaring Magma Bull"],
	["Honey Field", "Candy Dunes", "Sugar Crag", "Syrup Falls", "Meringue Hollow", "Honey Camp", "Ice Cream Bear"],
	["Lime Brook", "Brine Marsh", "Vinegar Cave", "Pickle Fen", "Urchin Grotto", "Lime Camp", "Frost Flan Colossus"],
	["Shroom Bank", "Spore Deep", "Broth Cellar", "Kelp Terrace", "Spore Nest", "Broth Camp", "Abyssal Squid"],
	["Corn Field", "Static Moor", "Storm Peak", "Thunder Steppe", "Hive Hollow", "Storm Camp", "Storm Bull"],
]
const _NAME_COL := {0: 0, 1: 1, 2: 2, 5: 3, 6: 4, 7: 5, 4: 6}
## Bếp Trưởng (story_design: Pháo, Bà Hoả, Ông Mật, Mụ Giấm, Lão Tương, Thầy Sấm; font chưa đủ dấu tiếng Việt)
const CHEFS := ["Chef Blast", "Madam Blaze", "Old Honey", "Madam Brine", "Old Soy", "Master Storm"]
## Mục tiêu khu mở: dọn quái / hạ tinh anh / chặt cây nguyên liệu
const OBJ := ["hunt", "elite", "harvest"]
## Tối đa Đường Ghép mỗi chuyến
const MAX_PAIRS := 3

## Chuyến đang đi: khu xuất phát (village chọn) + các khu đã qua
static var run_start := -1
static var route: Array[int] = []


static func data() -> Dictionary:
	var d: Dictionary = GameState.meta.get("plate", {})
	if d.is_empty():
		d = {"cleared": [], "camps": [], "v": 2}
		GameState.meta["plate"] = d
	if int(d.get("v", 1)) < 2:
		# đĩa cũ: lửa trại nằm ở khu vòng 2, nay là điểm trại riêng -> thắp trại của vùng đó
		var lit: Array = []
		for c in d.camps:
			lit.append(6 * 7 + int(c) % 6)
		d.camps = lit
		d.v = 2
	return d


static func slot(z: int) -> int:
	return z / 6


static func kind(z: int) -> String:
	return SLOT_KIND[slot(z)]


## Điểm có boss (gác cổng hoặc Bếp Trưởng)
static func is_boss(z: int) -> bool:
	return kind(z) in ["gate", "chef"]


static func region(z: int) -> int:
	return z % 6


## 1..5, vành = 6
static func ring(z: int) -> int:
	return SLOT_RING[slot(z)]


static func flavor(z: int) -> String:
	return DishDB.WHEEL[region(z)]


static func zone_name(z: int) -> String:
	if kind(z) == "chef":
		return CHEFS[region(z)]
	return NAMES[region(z)][_NAME_COL[slot(z)]]


static func objective(z: int) -> String:
	match kind(z):
		"gate", "chef":
			return "boss"
		"side":
			return "elite"   # mini boss hang ẩn: tạm dùng tổ tinh anh cho tới khi có cơ chế riêng
		"camp":
			return "camp"
	return OBJ[(region(z) + ring(z) - 1) % 3]


static func has_camp(z: int) -> bool:
	return kind(z) == "camp"


## Vị trí trên đĩa: x = bán kính (tỉ lệ R), y = lệch góc (radian) so với giữa vùng
static func polar(z: int) -> Vector2:
	match kind(z):
		"side":
			return Vector2(0.43, 0.34)
		"camp":
			return Vector2(0.61, -0.34)
		"chef":
			return Vector2(0.925, 0.0)
	return Vector2(0.235 + (ring(z) - 1) * 0.13, 0.0)


## Khu mở / gác cổng của vùng reg ở vòng rng_i (1..5)
static func zone(reg: int, rng_i: int) -> int:
	return RING_SLOT[rng_i] * 6 + posmod(reg, 6)


## Vùng trên Bản Đồ Thế Giới (WorldData) -> khu vào đầu tiên trên Đĩa: lửa trại đã thắp của vùng, không thì vòng 1
static func entry_zone(world_region: int) -> int:
	for f in LOOK:
		if int(LOOK[f]) == world_region:
			var r := DishDB.WHEEL.find(f)
			var camp := _at(r, 7)
			return camp if camp_lit(camp) else zone(r, 1)
	return 0


static func _at(reg: int, s: int) -> int:
	return s * 6 + posmod(reg, 6)


## Các khu đi tiếp được từ z. z = -1: từ làng (vòng 1 + lửa trại đã thắp).
static func next(z: int) -> Array[int]:
	var out: Array[int] = []
	for c in _next_raw(z):
		# danh tiếng mở vòng 2 / vòng 3 trở ra (StoryData.FAME_RING)
		if StoryData.ring_open(mini(ring(c), 3)):
			out.append(c)
	return out


static func _next_raw(z: int) -> Array[int]:
	var out: Array[int] = []
	if z < 0:
		for r in 6:
			out.append(zone(r, 1))
		for c in data().camps:
			if not int(c) in out:
				out.append(int(c))
		return out
	var r := region(z)
	match kind(z):
		"chef":
			return out
		"side":
			out.append(zone(r, 3))
			return out
		"gate":
			out.append(zone(r, 4))
			return out
		"camp":
			out.append(zone(r, 5))
			return out
	var k := ring(z)
	match k:
		1:
			out.append(zone(r, 2))
		2:
			out.append(zone(r, 3))
			out.append(_at(r, 6))
		4:
			out.append(zone(r, 5))
			out.append(_at(r, 7))
		5:
			out.append(_at(r, 3))
	out.append(zone(r - 1, k))
	out.append(zone(r + 1, k))
	return out


## Bước a -> b là Đường Ghép (sang vùng kề trên bánh xe)
static func is_pair(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and kind(a) == "zone" and kind(b) == "zone" and region(a) != region(b) \
			and RunBuild._wheel_neighbors(flavor(a), flavor(b))


static func pairs() -> int:
	var n := 0
	for i in range(1, route.size()):
		if is_pair(route[i - 1], route[i]):
			n += 1
	return n


static func cleared(z: int) -> bool:
	return z in data().cleared or float(z) in data().cleared


static func camp_lit(z: int) -> bool:
	return z in data().camps or float(z) in data().camps


static func mark_cleared(z: int) -> void:
	if not cleared(z):
		data().cleared.append(z)
	if has_camp(z) and not camp_lit(z):
		data().camps.append(z)
	GameState.save_meta()


static func start_run(z: int) -> void:
	run_start = z
	route.clear()
	RunBuild.route_pairs.clear()


## Loài quái của khu: loài chính x4 + loài của hai vị kề (nếu có). Ngọt / Chua: trộn đủ 4 loài.
static func kind_pool(z: int) -> PackedInt32Array:
	var f := flavor(z)
	var pool := PackedInt32Array()
	if not KIND.has(f):
		return PackedInt32Array([0, 1, 2, 3])
	for i in 4:
		pool.append(KIND[f])
	var r := region(z)
	for g in [DishDB.WHEEL[posmod(r - 1, 6)], DishDB.WHEEL[(r + 1) % 6]]:
		if KIND.has(g):
			pool.append(KIND[g])
	return pool


## Nguyên liệu quái rơi trong khu: loài có vị đúng vùng -> nguyên liệu của loài;
## còn lại -> nguyên liệu vị của vùng (vòng sâu ra loại quý hơn).
static func drop(z: int, k: int, rare := false) -> String:
	var f := flavor(z)
	if not rare and KIND.get(f, -1) == k:
		return LarderData.KIND_DROP[k]
	var ids: Array = []
	for id in LarderData.ING:
		if LarderData.ING[id].flavor == f and id != "spore_cap":
			ids.append(id)
	ids.sort_custom(func(a, b): return int(LarderData.ING[a].region) < int(LarderData.ING[b].region))
	if ids.is_empty():
		return LarderData.KIND_DROP.get(k, "blast_cherry")
	var top := mini(mini(ring(z), 5) + (1 if rare else 0), ids.size())
	return ids[randi() % top]
