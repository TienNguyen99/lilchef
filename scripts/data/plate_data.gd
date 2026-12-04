class_name PlateData
extends RefCounted
## Đĩa Thế Giới (docs/world_map_design.md): 6 vùng theo DishDB.WHEEL × 3 vòng + 6 Bếp Trưởng trên vành.
## Khu thường: id = vòng*6 + vùng (0..17). Boss: id = 18 + vùng.
## Đi tiếp được: sâu hơn cùng vùng, sang vùng bên cạnh cùng vòng; vòng 3 -> Bếp Trưởng của vùng.
## Lưu mãi ở GameState.meta.plate = {cleared, camps}. Đường đi trong chuyến (route) chỉ giữ tạm.

const RINGS := 3
const BOSS0 := 18
## Máu quái theo vòng (boss dùng mức vòng 3)
const RING_HP := [1.0, 1.6, 2.3, 3.0]
## Vùng trên đĩa -> vùng cũ trong WorldData (trời, cỏ, đất, vật trang trí)
const LOOK := {"boom": 0, "umami": 1, "shock": 2, "spicy": 3, "sour": 4, "sweet": 5}
## Loài quái chính của vị (HordeManager.TYPES). Ngọt / Chua chưa có loài riêng: quái lẫn, đồ rơi theo vị vùng.
const KIND := {"boom": 0, "shock": 1, "spicy": 2, "umami": 3}
const NAMES := [
	["Cherry Hill", "Ember Patch", "Fuse Grove", "Spice Hollow", "Chili Ridge", "Pepper Gorge",
		"Honey Field", "Candy Dunes", "Sugar Crag", "Lime Brook", "Brine Marsh", "Vinegar Cave",
		"Shroom Bank", "Spore Deep", "Broth Cellar", "Corn Field", "Static Moor", "Storm Peak"],
]
## Bếp Trưởng (story_design: Pháo, Bà Hoả, Ông Mật, Mụ Giấm, Lão Tương, Thầy Sấm; font chưa đủ dấu tiếng Việt)
const CHEFS := ["Chef Blast", "Madam Blaze", "Old Honey", "Madam Brine", "Old Soy", "Master Storm"]
## Mục tiêu khu: dọn quái / hạ tinh anh / chặt cây nguyên liệu
const OBJ := ["hunt", "elite", "harvest"]
## Tối đa Đường Ghép mỗi chuyến
const MAX_PAIRS := 3

## Chuyến đang đi: khu xuất phát (village chọn) + các khu đã qua
static var run_start := -1
static var route: Array[int] = []


static func data() -> Dictionary:
	var d: Dictionary = GameState.meta.get("plate", {})
	if d.is_empty():
		d = {"cleared": [], "camps": []}
		GameState.meta["plate"] = d
	return d


static func is_boss(z: int) -> bool:
	return z >= BOSS0


static func region(z: int) -> int:
	return z - BOSS0 if is_boss(z) else z % 6


## 1..3, boss = 4
static func ring(z: int) -> int:
	return 4 if is_boss(z) else z / 6 + 1


static func flavor(z: int) -> String:
	return DishDB.WHEEL[region(z)]


static func zone_name(z: int) -> String:
	if is_boss(z):
		return CHEFS[region(z)]
	# tên theo vùng, mỗi vùng 3 tên (vòng 1..3)
	return NAMES[0][region(z) * 3 + ring(z) - 1]


static func objective(z: int) -> String:
	if is_boss(z):
		return "boss"
	return OBJ[(region(z) + ring(z) - 1) % 3]


## Khu vòng 2 có lửa trại
static func has_camp(z: int) -> bool:
	return not is_boss(z) and ring(z) == 2


static func zone(reg: int, rng_i: int) -> int:
	return (rng_i - 1) * 6 + posmod(reg, 6)


## Các khu đi tiếp được từ z. z = -1: từ làng (vòng 1 + lửa trại đã thắp).
static func next(z: int) -> Array[int]:
	var out: Array[int] = []
	for c in _next_raw(z):
		# danh tiếng mở vòng 2 / vòng 3 (StoryData.FAME_RING); boss đi theo vòng 3
		if StoryData.ring_open(mini(ring(c), RINGS)):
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
	if is_boss(z):
		return out
	var r := region(z)
	var k := ring(z)
	out.append(BOSS0 + r if k == RINGS else zone(r, k + 1))
	out.append(zone(r - 1, k))
	out.append(zone(r + 1, k))
	return out


## Bước a -> b là Đường Ghép (sang vùng kề trên bánh xe)
static func is_pair(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and not is_boss(a) and not is_boss(b) and region(a) != region(b) \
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
static func drop(z: int, kind: int, rare := false) -> String:
	var f := flavor(z)
	if not rare and KIND.get(f, -1) == kind:
		return LarderData.KIND_DROP[kind]
	var ids: Array = []
	for id in LarderData.ING:
		if LarderData.ING[id].flavor == f and id != "spore_cap":
			ids.append(id)
	ids.sort_custom(func(a, b): return int(LarderData.ING[a].region) < int(LarderData.ING[b].region))
	if ids.is_empty():
		return LarderData.KIND_DROP.get(kind, "blast_cherry")
	var top := mini(ring(z) + (1 if rare else 0), ids.size())
	return ids[randi() % top]
