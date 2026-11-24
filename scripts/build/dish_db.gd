class_name DishDB
extends RefCounted
## Danh sách món ăn dùng để tạo build trong một ván (Cloche Reveal).
## Tên hiển thị tiếng Anh (chữ trong game), chú thích tiếng Việt.
##
## course: appetizer (hiệu ứng tự kích hoạt hoặc gắn vào một bước Chuỗi Nấu, mang vị) · main (đổi đòn chém) · drink (chiêu) ·
##         dessert (chỉ số)
## flavor: boom, shock, spicy, sweet, sour, umami ("" = không vị)
## lv: giá trị theo cấp Simple / Tasty / Exquisite

const COURSE_SLOTS := {"appetizer": 4, "main": 2, "drink": 1, "dessert": 99}
const LEVEL_NAMES := ["Simple", "Tasty", "Exquisite"]

## Hạng đĩa: tên, màu, tỉ lệ gốc, hệ số sức mạnh
const PLATES := [
	{"name": "Wooden Plate", "grade": "Common", "color": Color(0.72, 0.52, 0.32), "weight": 60.0, "mult": 1.0},
	{"name": "Porcelain Plate", "grade": "Specialty", "color": Color(0.35, 0.65, 1.0), "weight": 28.0, "mult": 1.5},
	{"name": "Silver Plate", "grade": "Fine Dining", "color": Color(0.75, 0.45, 1.0), "weight": 10.0, "mult": 2.2},
	{"name": "Golden Plate", "grade": "Legendary", "color": Color(1.0, 0.8, 0.25), "weight": 2.0, "mult": 3.0},
]

const FLAVORS := {
	"boom": {"name": "Boom", "color": Color(1.0, 0.45, 0.25), "icon": "💥"},
	"shock": {"name": "Shock", "color": Color(1.0, 0.88, 0.25), "icon": "⚡"},
	"spicy": {"name": "Spicy", "color": Color(1.0, 0.3, 0.15), "icon": "🌶"},
	"sweet": {"name": "Sweet", "color": Color(1.0, 0.6, 0.85), "icon": "🍯"},
	"sour": {"name": "Sour", "color": Color(0.7, 1.0, 0.35), "icon": "🍋"},
	"umami": {"name": "Umami", "color": Color(0.95, 0.8, 0.55), "icon": "🍄"},
}

## Bánh Xe Vị: 6 vị xếp vòng. Hai vị KỀ nhau ghép thành món fusion (cần >=1 nguồn mỗi vị);
## hai vị ĐỐI DIỆN là fusion Tương Phản (cần >=2 nguồn mỗi vị, mạnh hơn).
## Độ mạnh n = min(nguồn vị a, nguồn vị b) (Tương Phản: trừ 1). Giá trị %d tính ở RunBuild.fusion_value.
const WHEEL := ["boom", "spicy", "sweet", "sour", "umami", "shock"]
const FUSIONS := [
	{"id": "firecracker", "a": "boom", "b": "spicy", "name": "Firecracker", "icon": "🧨", "clash": false,
		"desc": "Explosions spray burning shrapnel: +%d burn dmg/s on blasted enemies."},
	{"id": "caramel_chili", "a": "spicy", "b": "sweet", "name": "Caramel Chili", "icon": "🍬", "clash": false,
		"desc": "Burning hits glaze enemies in caramel, slowing them %d%%."},
	{"id": "sweet_sour", "a": "sweet", "b": "sour", "name": "Sweet & Sour", "icon": "🥢", "clash": false,
		"desc": "Killing slowed enemies fills a sauce pot: heal 1 heart every %d such kills."},
	{"id": "ceviche", "a": "sour", "b": "umami", "name": "Ceviche", "icon": "🐟", "clash": false,
		"desc": "Crits on hits that slow deal %d%% damage instead of 200%%."},
	{"id": "dashi_spark", "a": "umami", "b": "shock", "name": "Dashi Spark", "icon": "🍥", "clash": false,
		"desc": "Lightning can crit (your crit chance); crit zaps jump to %d more enemies."},
	{"id": "popcorn_storm", "a": "shock", "b": "boom", "name": "Popcorn Storm", "icon": "🍿", "clash": false,
		"desc": "Every explosion pops %d lightning bolt(s) at nearby enemies."},
	{"id": "pickle_bomb", "a": "boom", "b": "sour", "name": "Pickle Bomb", "icon": "🫙", "clash": true,
		"desc": "Clash! Enemies killed by hits that slow always explode, blasts +%d%% damage."},
	{"id": "maillard", "a": "spicy", "b": "umami", "name": "Maillard Crust", "icon": "🥩", "clash": true,
		"desc": "Clash! Crits sear the ground under the target: a fire burst for %d damage + heavy burn."},
	{"id": "sugar_rush", "a": "sweet", "b": "shock", "name": "Sugar Rush", "icon": "🍭", "clash": true,
		"desc": "Clash! Every %d kills, a candy storm strikes 8 enemies for heavy lightning damage."},
]
## Át Vị: một vị có >=3 nguồn và nhiều hơn gấp đôi MỌI vị khác. Thưởng lớn kèm nhược điểm.
const DOMINANT := {
	"boom": {"name": "Big Bang", "stats": {"boom_chance": 25, "boom_power": 80, "max_hp": -1},
		"good": "+25% blast chance, +80% blast damage", "bad": "-1 max heart"},
	"spicy": {"name": "Ghost Pepper", "stats": {"burn_dps": 20, "power": 15, "self_burn": 40},
		"good": "+20 burn dmg/s, +15% damage", "bad": "Every 40s you scorch yourself for 1 heart (never lethal)"},
	"sweet": {"name": "Sugar High", "stats": {"max_hp": 2, "heal_every": -20, "power": -20},
		"good": "+2 max hearts, heal 20 kills sooner", "bad": "Sugar crash: -20% damage"},
	"sour": {"name": "Puckered", "stats": {"slow_on_hit": 30, "power": 15, "speed": -15},
		"good": "+30% slow, +15% damage", "bad": "-15% move speed"},
	"umami": {"name": "Kokumi", "stats": {"crit": 25, "noncrit_pen": 20},
		"good": "+25% crit", "bad": "Non-crit hits deal -20% damage"},
	"shock": {"name": "Overcharged", "stats": {"shock_chain": 3, "shock_power": 60, "gap_pen": 25},
		"good": "+3 chain targets, +60% lightning damage", "bad": "Cooking Chain gap timer -25%"},
}
## Ái lực vị – nhóm kỹ thuật: món gắn vào bước đúng nhóm thì hiệu ứng x1.5
const AFFINITY := {"spicy": "cook", "shock": "cook", "sour": "prep", "boom": "prep", "sweet": "season", "umami": "plate"}


static func fusion(id: String) -> Dictionary:
	for f in FUSIONS:
		if f.id == id:
			return f
	return {}


const DISHES := [
	# ---------------- KHAI VỊ (mang vị, hiệu ứng tự kích hoạt)
	{"id": "fuse_salad", "name": "Fuse Salad", "icon": "🥗", "course": "appetizer", "flavor": "boom",
		"desc": "Kills have a %d%% chance to explode.", "stat": "boom_chance", "lv": [15, 25, 40]},
	{"id": "cherry_bomb_bites", "name": "Cherry Bomb Bites", "icon": "🍒", "course": "appetizer", "flavor": "boom",
		"desc": "Explosions deal +%d%% damage.", "stat": "boom_power", "lv": [30, 60, 100]},
	{"id": "capacitor_rolls", "name": "Capacitor Spring Rolls", "icon": "🌯", "course": "appetizer", "flavor": "shock",
		"desc": "Every hit zaps %d extra enemies.", "stat": "shock_chain", "lv": [1, 2, 3]},
	{"id": "static_popcorn", "name": "Static Popcorn", "icon": "🍿", "course": "appetizer", "flavor": "shock",
		"desc": "Lightning deals +%d%% damage.", "stat": "shock_power", "lv": [30, 60, 100]},
	{"id": "wok_chili", "name": "Wok-Fired Chili", "icon": "🌶", "course": "appetizer", "flavor": "spicy",
		"desc": "Hits ignite enemies for %d damage/sec.", "stat": "burn_dps", "lv": [6, 10, 16]},
	{"id": "ember_skewers", "name": "Ember Skewers", "icon": "🍢", "course": "appetizer", "flavor": "spicy",
		"desc": "Dodging leaves a fire trail (%d dmg).", "stat": "fire_trail", "lv": [8, 14, 22]},
	{"id": "honey_glaze", "name": "Honey Glaze Wings", "icon": "🍗", "course": "appetizer", "flavor": "sweet",
		"desc": "Heal 1 heart every %d kills.", "stat": "heal_every", "lv": [80, 55, 35]},
	{"id": "sour_pickles", "name": "Weeping Pickles", "icon": "🥒", "course": "appetizer", "flavor": "sour",
		"desc": "Hits slow enemies by %d%%.", "stat": "slow_on_hit", "lv": [25, 40, 55]},
	{"id": "shroom_broth", "name": "Lullaby Shroom Broth", "icon": "🍄", "course": "appetizer", "flavor": "umami",
		"desc": "+%d%% crit chance.", "stat": "crit", "lv": [8, 14, 22]},
	# ---------------- MÓN CHÍNH (đổi đòn chém)
	{"id": "whirlwind_noodles", "name": "Whirlwind Noodles", "icon": "🍜", "course": "main", "flavor": "",
		"desc": "Slash radius +%d%%.", "stat": "radius", "lv": [25, 45, 70]},
	{"id": "seared_swordfish", "name": "Seared Swordfish", "icon": "🐟", "course": "main", "flavor": "",
		"desc": "3rd hit fires %d flying blades.", "stat": "blades", "lv": [3, 5, 8]},
	{"id": "shaking_beef", "name": "Shaking Beef", "icon": "🥩", "course": "main", "flavor": "",
		"desc": "Slash damage +%d%%.", "stat": "power", "lv": [20, 40, 65]},
	# ---------------- ĐỒ UỐNG (chiêu chủ động - tự kích hoạt theo nhịp ở bản thử)
	{"id": "blazing_ginger_tea", "name": "Blazing Ginger Tea", "icon": "🍵", "course": "drink", "flavor": "",
		"desc": "Every %ds: a ring of fire around you.", "stat": "fire_ring_cd", "lv": [8, 6, 4]},
	{"id": "thunder_smoothie", "name": "Thunder Smoothie", "icon": "🥤", "course": "drink", "flavor": "",
		"desc": "Every %ds: lightning strikes 6 enemies.", "stat": "storm_cd", "lv": [7, 5, 3]},
	# ---------------- TRÁNG MIỆNG (chỉ số)
	{"id": "flan", "name": "Caramel Flan", "icon": "🍮", "course": "dessert", "flavor": "",
		"desc": "+%d max heart(s), heal fully.", "stat": "max_hp", "lv": [1, 1, 2]},
	{"id": "chili_jelly", "name": "Chili Jelly", "icon": "🍧", "course": "dessert", "flavor": "",
		"desc": "+%d%% damage.", "stat": "power", "lv": [8, 12, 18]},
	{"id": "breeze_gelato", "name": "Breeze Gelato", "icon": "🍨", "course": "dessert", "flavor": "",
		"desc": "+%d%% move speed.", "stat": "speed", "lv": [8, 12, 18]},
	{"id": "magnet_mochi", "name": "Lucky Mochi", "icon": "🍡", "course": "dessert", "flavor": "",
		"desc": "+%d%% chance of better plates.", "stat": "luck", "lv": [10, 15, 25]},
]


static func get_dish(id: String) -> Dictionary:
	for d in DISHES:
		if d.id == id:
			return d
	return {}
