class_name WorldData
extends RefCounted
## Bản đồ thế giới: các vùng (khớp MenuBookData.CHAPTERS), đường nối, cột mốc dịch chuyển, anomaly ẩn.
## Vùng mở dần: KHÔNG phải đi lại vùng cũ cho quái mạnh lên — mỗi vùng có độ khó riêng (hp).
## Cột mốc: hạ boss vùng nào thì cột mốc vùng đó sáng, lần sau dịch chuyển thẳng tới.
## Anomaly: điểm lạ ẩn trong khu đã dọn, mờ gần như vô hình; lại gần thì loé lên và gây Sự Kiện.
## Thắng sự kiện -> mở khoá: vùng mới / công thức / hạt giống mới.
## Tiến độ lưu ở GameState.meta.world = {unlocked, waypoints, found, cur}.

const REGIONS := [
	{"name": "Firework Grove", "flavor": "boom", "hp": 1.0, "pos": Vector2(0.27, 0.64), "links": [1, 2],
		"sky": Color(0.35, 0.55, 0.85), "horizon": Color(0.95, 0.75, 0.6), "grass": [Color(0.35, 0.6, 0.25), Color(0.5, 0.72, 0.3)]},
	{"name": "Coral Abyss", "flavor": "umami", "hp": 1.6, "pos": Vector2(0.16, 0.47), "links": [0, 4],
		"sky": Color(0.12, 0.3, 0.5), "horizon": Color(0.35, 0.75, 0.8), "grass": [Color(0.2, 0.45, 0.45), Color(0.35, 0.6, 0.55)]},
	{"name": "Stormgrass Plains", "flavor": "shock", "hp": 1.6, "pos": Vector2(0.47, 0.47), "links": [0, 3],
		"sky": Color(0.3, 0.32, 0.45), "horizon": Color(0.8, 0.8, 0.55), "grass": [Color(0.45, 0.55, 0.25), Color(0.65, 0.7, 0.35)]},
	{"name": "Forge Mountain", "flavor": "spicy", "hp": 2.3, "pos": Vector2(0.6, 0.45), "links": [2, 5],
		"sky": Color(0.35, 0.18, 0.15), "horizon": Color(1.0, 0.5, 0.25), "grass": [Color(0.4, 0.3, 0.22), Color(0.55, 0.35, 0.2)]},
	{"name": "White Tundra", "flavor": "sour", "hp": 2.3, "pos": Vector2(0.35, 0.22), "links": [1, 5],
		"sky": Color(0.6, 0.72, 0.85), "horizon": Color(0.92, 0.96, 1.0), "grass": [Color(0.75, 0.82, 0.85), Color(0.88, 0.92, 0.95)]},
	{"name": "Floating Isles", "flavor": "sweet", "hp": 3.0, "pos": Vector2(0.535, 0.25), "links": [3, 4, 6],
		"sky": Color(0.55, 0.5, 0.85), "horizon": Color(1.0, 0.8, 0.9), "grass": [Color(0.5, 0.7, 0.45), Color(0.75, 0.85, 0.55)]},
	{"name": "The Final Banquet", "flavor": "", "props": "r3", "hp": 4.0, "pos": Vector2(0.75, 0.66), "links": [5],
		"sky": Color(0.15, 0.1, 0.25), "horizon": Color(1.0, 0.82, 0.4), "grass": [Color(0.35, 0.3, 0.4), Color(0.5, 0.4, 0.5)]},
]

## Anomaly theo vùng. clue: lời gợi ý (hiện ở bản đồ khi chưa tìm ra). kind: kiểu sự kiện.
## reward: {"t": "region"|"recipe"|"seed", ...}
const ANOMALIES := [
	{"id": "rift_tide", "region": 0, "name": "Salt Rift", "kind": "surge",
		"clue": "Fireworks smell of sea salt in a far clearing.", "reward": {"t": "region", "r": 1}},
	{"id": "rift_static", "region": 0, "name": "Static Bloom", "kind": "echo",
		"clue": "Cherry petals crackle where no one walks.", "reward": {"t": "region", "r": 2}},
	{"id": "ember_seed", "region": 0, "name": "Ember Nest", "kind": "surge",
		"clue": "Something warm hums under the roots.", "reward": {"t": "seed", "f": "boom", "n": 3}},
	{"id": "deep_song", "region": 1, "name": "Deep Song", "kind": "echo",
		"clue": "A whale sings inside the coral.", "reward": {"t": "recipe", "c": 1}},
	{"id": "rift_frost", "region": 1, "name": "Frozen Current", "kind": "surge",
		"clue": "The water runs cold, then stops.", "reward": {"t": "region", "r": 4}},
	{"id": "thunder_egg", "region": 2, "name": "Thunder Egg", "kind": "surge",
		"clue": "Lightning keeps striking the same spot.", "reward": {"t": "seed", "f": "shock", "n": 3}},
	{"id": "rift_ash", "region": 2, "name": "Ash Wind", "kind": "echo",
		"clue": "The storm blows ash from the north.", "reward": {"t": "region", "r": 3}},
	{"id": "molten_page", "region": 3, "name": "Molten Page", "kind": "surge",
		"clue": "A page glows inside the lava.", "reward": {"t": "recipe", "c": 3}},
	{"id": "rift_cloud_a", "region": 3, "name": "Updraft", "kind": "echo",
		"clue": "Heat lifts stones into the sky.", "reward": {"t": "region", "r": 5}},
	{"id": "sour_frost", "region": 4, "name": "Pickled Ice", "kind": "surge",
		"clue": "The snow tastes sour here.", "reward": {"t": "seed", "f": "sour", "n": 3}},
	{"id": "rift_cloud_b", "region": 4, "name": "Aurora Stair", "kind": "echo",
		"clue": "The aurora touches the ground.", "reward": {"t": "region", "r": 5}},
	{"id": "sugar_star", "region": 5, "name": "Sugar Star", "kind": "surge",
		"clue": "A falling star smells of caramel.", "reward": {"t": "recipe", "c": 5}},
	{"id": "rift_feast", "region": 5, "name": "Banquet Bell", "kind": "echo",
		"clue": "A dinner bell rings from beyond the clouds.", "reward": {"t": "region", "r": 6}},
]


static func w() -> Dictionary:
	var d: Dictionary = GameState.meta.get("world", {})
	if d.is_empty():
		d = {"unlocked": [0], "waypoints": [0], "found": [], "cur": 0}
		GameState.meta.world = d
	return d


static func cur() -> int:
	return int(w().get("cur", 0))


static func region(i := -1) -> Dictionary:
	return REGIONS[clampi(cur() if i < 0 else i, 0, REGIONS.size() - 1)]


static func is_unlocked(i: int) -> bool:
	return i in w().unlocked or float(i) in w().unlocked


static func has_waypoint(i: int) -> bool:
	return i in w().waypoints or float(i) in w().waypoints


static func found(id: String) -> bool:
	return id in w().found


static func light_waypoint(i: int) -> bool:
	if has_waypoint(i):
		return false
	w().waypoints.append(i)
	GameState.save_meta()
	return true


static func set_cur(i: int) -> void:
	w().cur = i
	GameState.save_meta()


## Anomaly còn ẩn trong vùng i
static func hidden_in(i: int) -> Array:
	var out: Array = []
	for a in ANOMALIES:
		if int(a.region) == i and not found(a.id):
			out.append(a)
	return out


static func anomaly(id: String) -> Dictionary:
	for a in ANOMALIES:
		if a.id == id:
			return a
	return {}


## Ghi nhận + trao thưởng. Trả {title, body, icon(Texture2D), color}
static func claim(id: String) -> Dictionary:
	var a := anomaly(id)
	if a.is_empty():
		return {}
	if not found(id):
		w().found.append(id)
	var rw: Dictionary = a.reward
	var out := {"title": a.name, "color": Color(0.7, 0.55, 1.0)}
	match rw.t:
		"region":
			var r := int(rw.r)
			if not is_unlocked(r):
				w().unlocked.append(r)
			out.kind = "New region"
			out.body = "%s is open on the world map." % REGIONS[r].name
			out.icon = Icons.ui("crown")
			out.color = REGIONS[r].horizon
		"recipe":
			var ch: Dictionary = MenuBookData.CHAPTERS[int(rw.c)]
			var rec: Dictionary = ch.recipes[0]
			for rr in ch.recipes:
				if not GameState.discovered.has(StringName(rr.id)):
					rec = rr
					break
			# gợi ý cho Nồi Làng: lộ thêm một nguyên liệu của công thức chưa tìm
			var hints: Dictionary = GameState.meta.get("hints", {})
			var n := int(hints.get(rec.id, 0)) + 1
			hints[rec.id] = n
			GameState.meta["hints"] = hints
			var ings: Array = LarderData.RECIPES.get(rec.id, {}).get("ings", [])
			var ing: String = ings[mini(n, ings.size()) - 1] if not ings.is_empty() else ""
			out.kind = "Recipe hint"
			out.body = "%s needs %s. Cook it at the Village Pot." % [rec.name, LarderData.ing_name(ing)]
			out.icon = LarderData.icon(ing) if ing != "" else Icons.dish(rec.icon)
			out.color = Color(1, 0.82, 0.4)
		"seed":
			GameState.add_seed(String(rw.f), int(rw.n))
			out.kind = "New seeds"
			out.body = "%d %s seeds for the Garden." % [int(rw.n), DishDB.FLAVORS[rw.f].name]
			out.icon = Icons.flavor(rw.f)
			out.color = DishDB.FLAVORS[rw.f].color
	GameState.save_meta()
	return out
