class_name DishDB
extends RefCounted
## Danh sách món ăn dùng để tạo build trong một ván (Cloche Reveal).
## Tên hiển thị tiếng Anh (chữ trong game), chú thích tiếng Việt.
##
## course: appetizer (hiệu ứng tự kích hoạt, mang vị) · main (đổi đòn chém) · drink (chiêu) ·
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

## Thưởng cộng hưởng vị: đủ 2 / 4 / 6 món Khai Vị cùng vị
const SYNERGY := {
	"boom": ["Kills have +10% blast chance", "Blasts chain", "Every corpse is a bomb"],
	"shock": ["Hits chain +1 target", "Dodging releases lightning", "Lightning damage x2"],
	"spicy": ["Burn +50% duration", "Burning enemies take +25% dmg", "Burn spreads on death"],
	"sweet": ["Heal 1 heart every 60 kills", "Heal nearby allies too", "+1 max heart"],
	"sour": ["Hits slow enemies", "Slow aura around you", "Slowed enemies take +30% dmg"],
	"umami": ["+15% crit", "Crits deal x2.5", "+30% damage to big enemies"],
}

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
