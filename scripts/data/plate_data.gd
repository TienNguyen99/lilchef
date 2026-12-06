class_name PlateData
extends RefCounted
## Bản đồ thế giới "Nhật Ký Du Hành" (docs/world_map_design.md, chốt 2026-12-06): đảo 110 điểm.
## Dữ liệu (toạ độ, đồ thị) ở assets/data/journal_map.json, sinh bởi tools/gen_journal_map_svg.py cùng với hình vẽ.
## id 0 = Làng, 1..108 = 6 vùng × 18 điểm, 109 = Bàn Tiệc Cuối.
## Mỗi vùng (k = vị trí trong vùng): 0-2 đường A, 3-5 đường B, 6 boss gác cổng, 7-9 đường A2, 10-12 đường B2,
## 13 Bếp Trưởng, 14-15 trại lửa, 16 hang ẩn, 17 sự kiện.
## Lưu mãi ở GameState.meta.plate = {cleared, camps, v}. Đường đi trong chuyến (route) chỉ giữ tạm.

const DATA_PATH := "res://assets/data/journal_map.json"
const VILLAGE := 0
const BANQUET := 109
const COUNT := 110
const PER_REGION := 18
## Số "vòng" độ khó (giữ cho StoryData / zone())
const RINGS := 5
## Độ sâu (1..5, Bếp Trưởng = 6) theo k
const K_RING := [1, 2, 2, 1, 2, 2, 3, 4, 4, 5, 4, 4, 5, 6, 2, 4, 2, 4]
## Máu quái theo độ sâu 1..5, Bếp Trưởng
const RING_HP := [1.0, 1.4, 1.8, 2.3, 2.7, 3.2]
## Vùng -> vùng cũ trong WorldData (trời, cỏ, đất, vật trang trí)
const LOOK := {"boom": 0, "umami": 1, "shock": 2, "spicy": 3, "sour": 4, "sweet": 5}
## Loài quái chính của vị (HordeManager.TYPES). Ngọt / Chua chưa có loài riêng: quái lẫn, đồ rơi theo vị vùng.
const KIND := {"boom": 0, "shock": 1, "spicy": 2, "umami": 3}
## Tên 12 bãi mỗi vùng (thứ tự WHEEL: Nổ, Cay, Ngọt, Chua, Umami, Sét), rồi hang ẩn, 2 trại, sự kiện, gác cổng.
## Font chưa đủ dấu tiếng Việt nên dùng tên tiếng Anh.
const NAMES := [
	["Cherry Hill", "Ember Patch", "Fuse Lane", "Petal Shore", "Popping Dell", "Spark Meadow",
	 "Fuse Grove", "Ash Orchard", "Blast Ridge", "Cinder Bay", "Powder Glen", "Rocket Rise",
	 "Gourd Burrow", "Spark Camp", "Fuse Camp", "Lantern Stall", "Molten Blast Cherry"],
	["Spice Hollow", "Chili Ridge", "Red Steps", "Pepper Field", "Smoke Vale", "Hot Spring",
	 "Pepper Gorge", "Cinder Steps", "Forge Pass", "Bellows Hill", "Slag Flats", "Crater Rim",
	 "Bellows Mine", "Ember Camp", "Forge Camp", "Smith's Rest", "Roaring Magma Bull"],
	["Honey Field", "Candy Dunes", "Toffee Path", "Cloud Farm", "Mallow Banks", "Taffy Bridge",
	 "Sugar Crag", "Syrup Falls", "Cocoa Ledge", "Cotton Peak", "Caramel Cliffs", "Frosting Fields",
	 "Meringue Hollow", "Honey Camp", "Cloud Camp", "Candy Cart", "Ice Cream Bear"],
	["Lime Brook", "Brine Marsh", "Zest Trail", "Pickle Fen", "Citrus Grove", "Frost Steps",
	 "Vinegar Cave", "Sour Snow", "Salt Ridge", "Lemon Glacier", "Tart Pass", "Icicle Run",
	 "Urchin Grotto", "Lime Camp", "Snow Camp", "Pickler's Hut", "Frost Flan Colossus"],
	["Shroom Bank", "Spore Deep", "Kelp Path", "Coral Steps", "Tide Pools", "Glow Reef",
	 "Broth Cellar", "Kelp Terrace", "Miso Flats", "Dashi Cove", "Ink Shallows", "Soy Cliffs",
	 "Spore Nest", "Broth Camp", "Reef Camp", "Fisher's Pier", "Abyssal Squid"],
	["Corn Field", "Static Moor", "Wind Lane", "Breeze Hill", "Spark Plains", "Thunder Ford",
	 "Storm Peak", "Thunder Steppe", "Bolt Ridge", "Gale Fields", "Rumble Moor", "Lightning Rod",
	 "Hive Hollow", "Storm Camp", "Gale Camp", "Kite Tower", "Storm Bull"],
]
## Bếp Trưởng (story_design: Pháo, Bà Hoả, Ông Mật, Mụ Giấm, Lão Tương, Thầy Sấm)
const CHEFS := ["Chef Blast", "Madam Blaze", "Old Honey", "Madam Brine", "Old Soy", "Master Storm"]
## Mục tiêu bãi: dọn quái / hạ tinh anh / chặt cây nguyên liệu
const OBJ := ["hunt", "elite", "harvest"]
## Tối đa Đường Ghép mỗi chuyến
const MAX_PAIRS := 3

## Chuyến đang đi: khu xuất phát (village chọn) + các khu đã qua
static var run_start := -1
static var route: Array[int] = []

static var _map: Dictionary = {}
static var _adj: Array = []      # id -> Array[int] điểm kề
static var _pair: Dictionary = {}  # "a:b" -> true (Đường Ghép)


static func map() -> Dictionary:
	if _map.is_empty():
		_map = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_adj.resize(COUNT)
		for i in COUNT:
			_adj[i] = []
		for e in _map.edges:
			var a := int(e[0])
			var b := int(e[1])
			_adj[a].append(b)
			_adj[b].append(a)
			if e[2] == "pair":
				_pair["%d:%d" % [a, b]] = true
				_pair["%d:%d" % [b, a]] = true
	return _map


static func data() -> Dictionary:
	var d: Dictionary = GameState.meta.get("plate", {})
	if d.is_empty() or int(d.get("v", 1)) < 3:
		# bản đồ cũ (đĩa tròn 48 điểm) không khớp id mới: bắt đầu lại tiến độ bản đồ
		d = {"cleared": [], "camps": [], "v": 3}
		GameState.meta["plate"] = d
	return d


## Vị trí trong vùng (0..17); Làng / Bàn Tiệc = -1
static func local(z: int) -> int:
	return (z - 1) % PER_REGION if z > VILLAGE and z < BANQUET else -1


## Giữ tên cũ cho code gọi: = local()
static func slot(z: int) -> int:
	return local(z)


## "zone" (bãi), "gate", "chef", "camp", "side" (hang ẩn), "event", "village", "banquet"
static func kind(z: int) -> String:
	var k: String = map().nodes[z][0]
	match k:
		"glade":
			return "zone"
		"cave":
			return "side"
	return k


## Điểm có boss (gác cổng hoặc Bếp Trưởng)
static func is_boss(z: int) -> bool:
	return kind(z) in ["gate", "chef"]


## 0..5; Làng / Bàn Tiệc trả về 0 (để tra vị không lỗi)
static func region(z: int) -> int:
	return maxi(int(map().nodes[z][1]), 0)


## Độ sâu 1..5, Bếp Trưởng / Bàn Tiệc = 6
static func ring(z: int) -> int:
	var k := local(z)
	if k < 0:
		return 6 if z == BANQUET else 1
	return K_RING[k]


static func flavor(z: int) -> String:
	return DishDB.WHEEL[region(z)]


static func zone_name(z: int) -> String:
	if z == VILLAGE:
		return "Village"
	if z == BANQUET:
		return "Final Banquet"
	var k := local(z)
	var r := region(z)
	match kind(z):
		"chef":
			return CHEFS[r]
		"gate":
			return NAMES[r][16]
		"side":
			return NAMES[r][12]
		"camp":
			return NAMES[r][13 + k - 14]
		"event":
			return NAMES[r][15]
	# bãi: k 0..5 -> 0..5, k 7..12 -> 6..11
	return NAMES[r][k if k < 6 else k - 1]


static func objective(z: int) -> String:
	match kind(z):
		"gate", "chef", "banquet":
			return "boss"
		"side":
			return "elite"   # mini boss hang ẩn: tạm dùng tổ tinh anh cho tới khi có cơ chế riêng
		"camp":
			return "camp"
		"event":
			return "hunt"    # điểm sự kiện (nhân vật, phiếu món): chưa có cơ chế, tạm là bãi dọn quái
	return OBJ[(region(z) + local(z)) % 3]


static func has_camp(z: int) -> bool:
	return kind(z) == "camp"


## Toạ độ trên trang nhật ký (0..size.x, 0..size.y)
static func xy(z: int) -> Vector2:
	var n: Array = map().nodes[z]
	return Vector2(n[2], n[3])


## Tâm trang nhật ký (để vẽ căn giữa)
static func center() -> Vector2:
	var s: Array = map().size
	return Vector2(s[0], s[1]) * 0.5


## Điểm đại diện của vùng reg ở độ sâu rng_i (1..5): đầu đường A, giữa A, gác cổng, đầu A2, cuối A2
static func zone(reg: int, rng_i: int) -> int:
	var k: int = [0, 1, 6, 7, 9][clampi(rng_i, 1, 5) - 1]
	return 1 + posmod(reg, 6) * PER_REGION + k


## Vùng trên Bản Đồ Thế Giới (WorldData) -> khu vào đầu tiên: trại lửa đã thắp của vùng,
## không thì bãi đầu của vùng (vùng Nổ / Sét đi thẳng từ làng)
static func entry_zone(world_region: int) -> int:
	for f in LOOK:
		if int(LOOK[f]) == world_region:
			var r := DishDB.WHEEL.find(f)
			for k in [15, 14]:
				var camp: int = 1 + r * PER_REGION + int(k)
				if camp_lit(camp):
					return camp
			return zone(r, 1)
	return zone(0, 1)


## Các điểm đi tiếp được từ z. z = -1 (hoặc Làng): điểm kề làng + trại lửa đã thắp.
static func next(z: int) -> Array[int]:
	var out: Array[int] = []
	for c in _next_raw(z):
		# danh tiếng mở độ sâu 2 / 3 trở ra (StoryData.FAME_RING)
		if c == BANQUET or StoryData.ring_open(mini(ring(c), 3)):
			out.append(c)
	return out


static func _next_raw(z: int) -> Array[int]:
	map()
	var out: Array[int] = []
	var from := VILLAGE if z < 0 else z
	for c in _adj[from]:
		if c != VILLAGE and not c in out:
			out.append(c)
	if z < 0:
		for c in data().camps:
			if not int(c) in out:
				out.append(int(c))
		if _all_chefs_down():
			out.append(BANQUET)
	return out


static func _all_chefs_down() -> bool:
	for r in 6:
		if not cleared(1 + r * PER_REGION + 13):
			return false
	return true


## Bước a -> b là Đường Ghép (lối băng qua ranh giới hai vùng kề)
static func is_pair(a: int, b: int) -> bool:
	map()
	return a >= 0 and b >= 0 and _pair.has("%d:%d" % [a, b])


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
## còn lại -> nguyên liệu vị của vùng (càng sâu ra loại quý hơn).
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
