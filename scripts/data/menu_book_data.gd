class_name MenuBookData
extends RefCounted
## Sổ Menu — cốt truyện "Đi tìm thực đơn thất lạc".
##
## Ngày xưa Đại Thực Đơn Ngàn Vị giữ cho các vùng đất no ấm. Kẻ Háu Ăn Rỗng (Hollow Gourmand) nuốt
## nó, các trang văng khắp 6 vùng và hoá thành quái nguyên liệu. Mỗi đầu bếp mang một cuốn menu riêng
## theo vai trò; mỗi trang tìm lại được viết thêm vào sổ → hạng menu tăng → đĩa quý hơn, món mạnh hơn,
## nhưng cũng mở ra những món "hiểm" (sức mạnh lớn kèm cái giá).
##
## Tổng: 6 vùng + Bàn Tiệc Cuối · 13 boss (6 boss giữ cổng + 7 boss chúa) · 12 elite · 19 công thức thất lạc
## · 4 nhánh menu · 5 hạng. Boss nào cũng có cơ chế cần đồng đội phối hợp (chơi một mình có cách thay thế).

## Nhánh menu theo vai trò. Mỗi người chơi chọn một cuốn ở làng, đổi được giữa các ván.
const ROLES := {
	"tank": {"name": "Hearty Stewpot", "role": "Tank", "color": Color(0.85, 0.55, 0.25), "flavor": "umami",
		"desc": "Slow-cooked comfort. Thick armor, holds aggro, shrugs off hits.",
		"perk": "+1 armor plate"},
	"dps": {"name": "Blazing Wok", "role": "DPS", "color": Color(1.0, 0.32, 0.2), "flavor": "spicy",
		"desc": "High heat, fast hands. Burst damage and chain combos.",
		"perk": "+15% damage"},
	"healer": {"name": "Sweet Bakery", "role": "Healer", "color": Color(1.0, 0.6, 0.82), "flavor": "sweet",
		"desc": "Warm pastries for the whole crew. Shares dishes, mends allies.",
		"perk": "crew heals 1 heart every 45 kills (sweet heals 20% sooner)"},
	"support": {"name": "Tea House", "role": "Support", "color": Color(0.35, 0.85, 0.8), "flavor": "shock",
		"desc": "Calm brews that bend the fight: haste, slows, shields.",
		"perk": "+10% speed · foes near you -15% speed"},
}
const ROLE_ORDER := ["tank", "dps", "healer", "support"]

## Mỗi nhân vật nấu món khai vị của 2 vị riêng (2 vị kề nhau trên Bánh Xe Vị nên tự ghép được fusion).
## Món chính, đồ uống, tráng miệng thì bếp nào cũng nấu được. Ghép đội = ghép vị.
const CHAR_FLAVORS := {
	"tank": ["sour", "umami"],
	"dps": ["boom", "spicy"],
	"healer": ["sweet", "sour"],
	"support": ["shock", "boom"],
}
## Dụng cụ sở trường: mỗi nhân vật chỉ cầm bộ của mình. Cái đầu có sẵn, còn lại rèn (GameState.WEAPON_TREE).
const CHAR_WEAPONS := {
	"tank": ["pan", "ladle"],
	"dps": ["cleaver", "sushi", "spear"],
	"healer": ["whisk", "rolling_pin", "blowtorch"],
	"support": ["shaker", "pepper_mill"],
}

## Nguyên liệu quý: mỗi cuốn menu được nấu từ một loại. Có càng nhiều, menu càng lên cấp (tối đa
## PRIME_MAX). Rơi từ elite/boss cho một người ngẫu nhiên, nên thường rơi vào tay người không cần:
## đứng gần đồng đội bấm [G] để tặng đúng loại menu của họ cần.
const PRIMES := {
	"tank": {"id": "marrow_bone", "name": "Marrow Bone", "flavor": "umami"},
	"dps": {"id": "ember_pepper", "name": "Ember Pepper", "flavor": "spicy"},
	"healer": {"id": "golden_honey", "name": "Golden Honey", "flavor": "sweet"},
	"support": {"id": "storm_leaf", "name": "Storm Leaf", "flavor": "shock"},
}
const PRIME_MAX := 5

## Món hiểm: sức mạnh lớn kèm cái giá. Mỗi hạng menu mở thêm một món (món của nhánh mình trước),
## bật/tắt trong Sổ Menu, áp vào chỉ số cả ván (RunBuild.stat).
const RISKY := {
	"tank": {"id": "iron_stew", "name": "Iron Cauldron Stew", "text": "+3 armor, -30% speed",
		"stats": {"armor": 3, "speed": -30}},
	"dps": {"id": "inferno_chili", "name": "Inferno Chili", "text": "+60% damage, scorch yourself every 30s",
		"stats": {"power": 60, "self_burn": 30}},
	"healer": {"id": "sugar_crash_cake", "name": "Sugar Crash Cake", "text": "+2 max hearts, -20% speed",
		"stats": {"max_hp": 2, "speed": -20}},
	"support": {"id": "overbrewed_tea", "name": "Overbrewed Tea", "text": "+25% speed, +10% damage, -1 max heart",
		"stats": {"speed": 25, "power": 10, "max_hp": -1}},
}

## Hạng menu theo số công thức đã tìm. luck: cộng vào tỉ lệ đĩa quý; risky: số món "hiểm" được mở.
const RANKS := [
	{"name": "Street Stall", "need": 0, "luck": 0.0, "risky": 0},
	{"name": "Bistro", "need": 3, "luck": 15.0, "risky": 1},
	{"name": "Fine Dining", "need": 7, "luck": 30.0, "risky": 2},
	{"name": "Royal Banquet", "need": 12, "luck": 50.0, "risky": 3},
	{"name": "Legend's Feast", "need": 17, "luck": 80.0, "risky": 4},
]

## Chương = vùng đất (khớp docs/showcase: region_1..6 + Bàn Tiệc Cuối). Mỗi vùng: 1 boss giữ trang chính,
## 2 elite giữ trang phụ. recipe: id (khớp RecipeData nếu đã có), tên, icon món (assets/icons/px/dish_*),
## nhánh vai trò, ai giữ.
const CHAPTERS := [
	{"region": "Firework Grove", "page": "Firework Festival", "flavor": "boom",
		"spec": {"name": "Cherry Mines", "desc": "Perfect dishes drop 3 cherry mines"},
		"story": "Cherry trees that bloom into fireworks. The first torn page fell here.",
		"boss": "Molten Blast Cherry", "boss_mech": "Fuse Pits: snuff the fuse seeds spread around the arena · Molten Shell: hold both burners together to crack it.",
			"guardian": "Rocket Gourd", "guardian_mech": "Pass the Fuse: a lit fuse sticks to one chef; touch a teammate to pass it, pass it back into the gourd to stun it.", "elites": ["Fuse Matriarch", "Thunder Corn Captain"],
		"recipes": [
			{"id": "cherry_tart", "name": "Cherry Tart", "icon": "blast_cherry", "role": "dps", "from": "Molten Blast Cherry"},
			{"id": "thunder_popcorn", "name": "Thunder Popcorn", "icon": "static_popcorn", "role": "support", "from": "Thunder Corn Captain"},
			{"id": "storm_stew", "name": "Storm Stew", "icon": "savory_broth", "role": "tank", "from": "Fuse Matriarch"},
		]},
	{"region": "Coral Abyss", "page": "Deep Sea Soup", "flavor": "umami",
		"spec": {"name": "Whirlpool", "desc": "Pot dishes pull foes in first"},
		"story": "A sunken banquet hall. Something huge stirs the broth below.",
		"boss": "Abyssal Squid", "boss_mech": "Tentacle Pin: a tentacle pins a chef in place; teammates chop it free before it squeezes.",
			"guardian": "Brine Urchin Bloom", "guardian_mech": "Huddle: before its spine burst, chefs standing together split the damage; alone takes it all.", "elites": ["Swordfish Duelist", "Weeping Onion Siren"],
		"recipes": [
			{"id": "deep_sea_soup", "name": "Deep Sea Soup", "icon": "tentacle_salad", "role": "healer", "from": "Abyssal Squid"},
			{"id": "tentacle_kebab", "name": "Tentacle Kebab", "icon": "tentacle_kebab", "role": "tank", "from": "Swordfish Duelist"},
			{"id": "lullaby_tea", "name": "Lullaby Tea", "icon": "lullaby_tea", "role": "support", "from": "Weeping Onion Siren"},
		]},
	{"region": "Stormgrass Plains", "page": "Thunder Bread", "flavor": "shock",
		"spec": {"name": "Live Wire", "desc": "Each prepped slot zaps a foe"},
		"story": "Endless wheat that crackles before every storm.",
		"boss": "Storm Bull", "boss_mech": "Matador: the bull locks onto one chef and charges; lead it into a pillar while the others ring the bell.",
			"guardian": "Thunder Hive", "guardian_mech": "Spread Out: lightning chains between chefs standing close; keep apart.", "elites": ["Static Marshmallow", "Capacitor Hen"],
		"recipes": [
			{"id": "thunder_bread", "name": "Thunder Bread", "icon": "capacitor_rolls", "role": "support", "from": "Storm Bull"},
			{"id": "thunder_smoothie", "name": "Thunder Smoothie", "icon": "thunder_smoothie", "role": "dps", "from": "Static Marshmallow"},
			{"id": "magnet_mochi", "name": "Magnet Mochi", "icon": "magnet_mochi", "role": "healer", "from": "Capacitor Hen"},
		]},
	{"region": "Forge Mountain", "page": "Volcano Roast", "flavor": "spicy",
		"spec": {"name": "Charcoal", "desc": "Burnt dishes become a fire pool"},
		"story": "A volcano kitchen where the lava never stops simmering.",
		"boss": "Roaring Magma Bull", "boss_mech": "Heat Share: chefs heat up; stand by a teammate to share the heat before someone boils over.",
			"guardian": "Bellows Golem", "guardian_mech": "Bellows: two pumps must be struck in turn by different chefs to cool its core.", "elites": ["Ember Skewer Knight", "Cinder Chili Brute"],
		"recipes": [
			{"id": "volcano_roast", "name": "Volcano Roast", "icon": "magma_meatball", "role": "tank", "from": "Roaring Magma Bull"},
			{"id": "ember_skewers", "name": "Ember Skewers", "icon": "ember_skewers", "role": "dps", "from": "Ember Skewer Knight"},
			{"id": "blazing_ginger_tea", "name": "Blazing Ginger Tea", "icon": "blazing_ginger_tea", "role": "healer", "from": "Cinder Chili Brute"},
		]},
	{"region": "White Tundra", "page": "Everfrost Gelato", "flavor": "sour",
		"spec": {"name": "Flash Freeze", "desc": "Pot dishes slow foes 50%"},
		"story": "A frozen pantry. Everything here is pickled, iced or both.",
		"boss": "Ice Cream Bear", "boss_mech": "Scoop Stack: scoops pile on a chef and slow them; touch a teammate or the bowl to unload.",
			"guardian": "Frost Flan Colossus", "guardian_mech": "Thaw Circle: a frozen chef thaws faster with more teammates around.", "elites": ["Glacier Flan Sentinel", "Rime Pickle Witch"],
		"recipes": [
			{"id": "everfrost_gelato", "name": "Everfrost Gelato", "icon": "frost_cream", "role": "healer", "from": "Ice Cream Bear"},
			{"id": "frost_brulee", "name": "Frost Brulee", "icon": "frost_brulee", "role": "tank", "from": "Glacier Flan Sentinel"},
			{"id": "brine_pickles", "name": "Brine Pickles", "icon": "brine_pickles", "role": "support", "from": "Rime Pickle Witch"},
		]},
	{"region": "Floating Isles", "page": "Cloud Tea", "flavor": "sweet",
		"spec": {"name": "Second Helping", "desc": "Every 3rd pot dish heals 1 heart"},
		"story": "Islands of meringue drifting on warm clouds.",
		"boss": "Cloud Whale", "boss_mech": "Split Isles: the arena splits; ring the bells on both islands at once to break its shell.",
			"guardian": "Meringue Wyrm", "guardian_mech": "Anchor: gusts sweep the arena; chefs close together are not blown away.", "elites": ["Cloudpuff Queen", "Honey Stinger Ace"],
		"recipes": [
			{"id": "cloud_tea", "name": "Cloud Tea", "icon": "whirlwind_noodles", "role": "support", "from": "Cloud Whale"},
			{"id": "breeze_gelato", "name": "Breeze Gelato", "icon": "breeze_gelato", "role": "healer", "from": "Cloudpuff Queen"},
			{"id": "stinger_honey", "name": "Stinger Honey", "icon": "stinger_honey", "role": "dps", "from": "Honey Stinger Ace"},
		]},
	{"region": "The Final Banquet", "page": "Thousand-Flavor Feast", "flavor": "",
		"spec": {"name": "Thousand Flavors", "desc": "Perfect window 50% wider"},
		"story": "Where the Hollow Gourmand sits, still chewing the last page.",
		"boss": "Hollow Gourmand", "boss_mech": "Course Service: it calls a dish; drop the right prime ingredients on its plate as a team · Echo Menu: replays every mechanic you have met.",
			"guardian": "", "guardian_mech": "", "elites": [],
		"recipes": [
			{"id": "thousand_flavor_feast", "name": "Thousand-Flavor Feast", "icon": "magma_pie", "role": "", "from": "Hollow Gourmand"},
		]},
]


## Đặc Sản Vùng: tìm đủ mọi công thức của một chương -> mở vĩnh viễn kỹ thuật đổi cách Nồi nấu.
## Test: --spec=all hoặc --spec=0,3
static func specialty_on(i: int) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spec="):
			var v := a.trim_prefix("--spec=")
			return v == "all" or str(i) in v.split(",")
	for r in CHAPTERS[i].recipes:
		if not (GameState.discovered.has(StringName(r.id)) or GameState.discovered.has(String(r.id))):
			return false
	return true


static func specialties() -> Array:
	var out: Array = []
	for i in CHAPTERS.size():
		if specialty_on(i):
			out.append(i)
	return out


static func total_recipes() -> int:
	var n := 0
	for c in CHAPTERS:
		n += (c.recipes as Array).size()
	return n


static func found_count() -> int:
	var n := 0
	for c in CHAPTERS:
		for r in c.recipes:
			if GameState.discovered.has(StringName(r.id)) or GameState.discovered.has(String(r.id)):
				n += 1
	return n


static func rank_index(found: int) -> int:
	var idx := 0
	for i in RANKS.size():
		if found >= int(RANKS[i].need):
			idx = i
	return idx


## Các nhánh có món hiểm đã mở, theo thứ tự: nhánh đang chọn trước rồi tới các nhánh khác.
static func risky_unlocked() -> Array:
	var n := int(RANKS[rank_index(found_count())].risky)
	var order: Array = [GameState.menu_role()]
	for r in ROLE_ORDER:
		if r != order[0]:
			order.append(r)
	return order.slice(0, n)


## Món hiểm đang bật (chỉ tính món đã mở).
static func risky_active() -> Array:
	var on: Array = GameState.meta.get("risky_on", [])
	var out := []
	for r in risky_unlocked():
		if r in on:
			out.append(r)
	return out


static func toggle_risky(role: String) -> void:
	var on: Array = (GameState.meta.get("risky_on", []) as Array).duplicate()
	if role in on:
		on.erase(role)
	else:
		on.append(role)
	GameState.meta["risky_on"] = on
	GameState.save_meta()


## Hình nguyên liệu quý (PixelLab, assets/sprites/primes/<id>.png).
static func prime_tex(role: String) -> Texture2D:
	return load("res://assets/sprites/primes/%s.png" % PRIMES[role].id)


static func prime_count(role: String) -> int:
	return int((GameState.meta.get("primes", {}) as Dictionary).get(role, 0))


static func add_prime(role: String, n: int) -> void:
	var d: Dictionary = (GameState.meta.get("primes", {}) as Dictionary).duplicate()
	d[role] = maxi(int(d.get(role, 0)) + n, 0)
	GameState.meta["primes"] = d
	GameState.save_meta()


## Cấp menu của nhánh = số nguyên liệu quý loại đó (tối đa PRIME_MAX).
static func menu_level(role: String) -> int:
	return mini(prime_count(role), PRIME_MAX)


## Dòng mô tả thưởng nhánh theo cấp.
static func perk_text(role: String, lv: int) -> String:
	match role:
		"tank": return "+%d armor plate%s" % [1 + int(lv / 2.0), "" if lv < 2 else "s"]
		"dps": return "+%d%% damage" % (15 + 5 * lv)
		"healer": return "crew heals 1 heart every %d kills" % (45 - 4 * lv)
		"support": return "+%d%% speed · foes near you -%d%% speed" % [10 + 2 * lv, 15 + 3 * lv]
	return ""


## Nhân vật có nấu được món này không (khai vị phải thuộc 2 vị của họ)
static func char_can_cook(role: String, dish: Dictionary) -> bool:
	return dish.course != "appetizer" or dish.flavor in CHAR_FLAVORS.get(role, [])


## Món khai vị riêng của nhân vật, xếp theo vị
static func char_appetizers(role: String) -> Array:
	var out: Array = []
	for f in CHAR_FLAVORS.get(role, []):
		for d in DishDB.DISHES:
			if d.course == "appetizer" and d.flavor == f:
				out.append(d)
	return out


## Món đã nếm (đã chọn ít nhất một lần trong một ván): id -> cấp cao nhất đạt được (0 Simple .. 2 Exquisite)
static func tasted_level(id: String) -> int:
	return int(GameState.meta.get("tasted", {}).get(id, -1))


static func mark_tasted(id: String, level: int) -> void:
	var t: Dictionary = GameState.meta.get("tasted", {})
	if int(t.get(id, -1)) >= level:
		return
	if not t.has(id):
		GameState.say("New dish: +1% damage forever", Color(1, 0.85, 0.4))
	t[id] = level
	GameState.meta["tasted"] = t
	GameState.save_meta()
