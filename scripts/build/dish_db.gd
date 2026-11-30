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
		"desc": "Blasts burn: +%d burn/s."},
	{"id": "caramel_chili", "a": "spicy", "b": "sweet", "name": "Caramel Chili", "icon": "🍬", "clash": false,
		"desc": "Burning hits glaze: %d%% slow."},
	{"id": "sweet_sour", "a": "sweet", "b": "sour", "name": "Sweet & Sour", "icon": "🥢", "clash": false,
		"desc": "Slowed kills fill sauce: heal every %d."},
	{"id": "ceviche", "a": "sour", "b": "umami", "name": "Ceviche", "icon": "🐟", "clash": false,
		"desc": "Crits on slowed enemies: %d%% damage."},
	{"id": "dashi_spark", "a": "umami", "b": "shock", "name": "Dashi Spark", "icon": "🍥", "clash": false,
		"desc": "Lightning can crit; crits jump %d more."},
	{"id": "popcorn_storm", "a": "shock", "b": "boom", "name": "Popcorn Storm", "icon": "🍿", "clash": false,
		"desc": "Blasts pop %d bolt(s)."},
	{"id": "pickle_bomb", "a": "boom", "b": "sour", "name": "Pickle Bomb", "icon": "🫙", "clash": true,
		"desc": "Clash! Slowed kills explode, +%d%% blast."},
	{"id": "maillard", "a": "spicy", "b": "umami", "name": "Maillard Crust", "icon": "🥩", "clash": true,
		"desc": "Clash! Crits burst fire: %d dmg + burn."},
	{"id": "sugar_rush", "a": "sweet", "b": "shock", "name": "Sugar Rush", "icon": "🍭", "clash": true,
		"desc": "Clash! Every %d kills: candy storm hits 8."},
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


## Mỗi món: MỘT cơ chế thật + một điều kiện / đánh đổi (cùng món, đông quái và một con chơi khác nhau).
## stat: khoá trong RunBuild.stats (món cơ chế dùng chính id). lv: giá trị chính (%d) theo cấp.
## x (tuỳ chọn): chuỗi phụ theo cấp (%s). g: số phụ theo cấp dùng trong code.
## sc: "cd" (hồi chiêu / mỗi N: đĩa quý làm nhỏ đi), "n" (số đếm: đĩa quý tăng một nửa), mặc định nhân thẳng.
const DISHES := [
	# ---------------- KHAI VỊ · NỔ
	{"id": "blast_cherry", "name": "Blast Cherry Bombs", "course": "appetizer", "flavor": "boom", "stat": "blast_cherry",
		"desc": "Kills explode: +%d%% blast per enemy nearby.", "con": "Lone kills fizzle (30% blast).",
		"lv": [25, 40, 60]},
	{"id": "fuse_salad", "name": "Sticky Fuse Salad", "course": "appetizer", "flavor": "boom", "stat": "fuse_salad",
		"desc": "Hits plant a fuse: %d blast after 2s.", "con": "Target dies first: half power.",
		"lv": [30, 50, 80]},
	{"id": "magma_meatball", "name": "Magma Beef Meatball", "course": "appetizer", "flavor": "boom", "stat": "magma_meatball",
		"desc": "Every 6s a meatball hits the biggest crowd: %d blast.", "con": "Waits for 3+ enemies.",
		"lv": [40, 65, 100]},
	# ---------------- KHAI VỊ · ĐIỆN
	{"id": "lightning_corn", "name": "Lightning Corn", "course": "appetizer", "flavor": "shock", "stat": "lightning_corn", "sc": "n",
		"desc": "Each step: a bolt jumps %d time(s), or hits one enemy %s.", "con": "-30% damage per jump.",
		"lv": [1, 2, 5], "x": ["x2.5", "x3", "x4 + 0.3s stun"], "g": [2.5, 3.0, 4.0]},
	{"id": "capacitor_rolls", "name": "Capacitor Spring Rolls", "course": "appetizer", "flavor": "shock", "stat": "capacitor_rolls", "sc": "n",
		"desc": "Hits store charge (max %d). Next kill zaps it all.",
		"lv": [10, 16, 24]},
	{"id": "static_popcorn", "name": "Static Popcorn", "course": "appetizer", "flavor": "shock", "stat": "static_popcorn", "sc": "n",
		"desc": "Walking builds static (max %d). Next step zaps 1 enemy per stack.", "con": "Standing still drains it.",
		"lv": [4, 6, 9]},
	# ---------------- KHAI VỊ · CAY
	{"id": "dragon_chili", "name": "Dragon Chili", "course": "appetizer", "flavor": "spicy", "stat": "dragon_chili",
		"desc": "Hits stack fire: %d burn/s each. 5 stacks flare.",
		"lv": [3, 5, 8]},
	{"id": "wok_chili", "name": "Wok-Fired Chili", "course": "appetizer", "flavor": "spicy", "stat": "wok_chili",
		"desc": "+%d%% damage on burning enemies.", "con": "No bonus on others.",
		"lv": [35, 60, 100]},
	{"id": "ember_skewers", "name": "Ember Skewers", "course": "appetizer", "flavor": "spicy", "stat": "ember_skewers",
		"desc": "Dodging leaves fire: %d dmg. x2 at half hearts.",
		"lv": [10, 16, 26]},
	# ---------------- KHAI VỊ · NGỌT
	{"id": "stinger_honey", "name": "Stinger Honey", "course": "appetizer", "flavor": "sweet", "stat": "heal_every", "sc": "cd",
		"desc": "Heal 1 heart every %d kills. Full hearts: shield (max %s).",
		"lv": [40, 30, 22], "x": ["1", "1", "2"], "g": [1.0, 1.0, 2.0]},
	{"id": "honey_glaze", "name": "Honey Glaze Wings", "course": "appetizer", "flavor": "sweet", "stat": "honey_glaze",
		"desc": "Healing bursts honey: %d dmg, 50%% slow.", "con": "No healing, no wave.",
		"lv": [25, 40, 65]},
	{"id": "rock_candy", "name": "Rock Candy Crust", "course": "appetizer", "flavor": "sweet", "stat": "rock_candy",
		"desc": "Full hearts: +%d%% damage.", "con": "Getting hit breaks it for 6s.",
		"lv": [25, 40, 60]},
	# ---------------- KHAI VỊ · CHUA
	{"id": "weeping_onion", "name": "Weeping Onion", "course": "appetizer", "flavor": "sour", "stat": "weeping_onion",
		"desc": "Hits slow 30%%. Slowed 3s+: +%d%% damage.",
		"lv": [30, 50, 80]},
	{"id": "brine_pickles", "name": "Brine Pickles", "course": "appetizer", "flavor": "sour", "stat": "brine_pickles",
		"desc": "Slowed kills splash brine: %d%% slow nearby.", "con": "Hits only slow 15%.",
		"lv": [35, 50, 65]},
	{"id": "tentacle_salad", "name": "Abyss Tentacle Salad", "course": "appetizer", "flavor": "sour", "stat": "tentacle_salad",
		"desc": "Every 3rd step yanks enemies in 4m, %d%% slow.", "con": "Other steps: nothing.",
		"lv": [30, 45, 60]},
	# ---------------- KHAI VỊ · UMAMI
	{"id": "lullaby_shroom", "name": "Lullaby Shroom", "course": "appetizer", "flavor": "umami", "stat": "lullaby_shroom",
		"desc": "First hit on a fresh enemy crits (+%d%%). Bosses: every %ss.",
		"lv": [20, 40, 70], "x": ["10", "8", "6"], "g": [10.0, 8.0, 6.0]},
	{"id": "savory_broth", "name": "Savory Broth", "course": "appetizer", "flavor": "umami", "stat": "savory_broth",
		"desc": "Crits stack +%d%% damage (max 5).", "con": "Non-crit steps lose a stack.",
		"lv": [6, 9, 14]},
	{"id": "swordfish_flakes", "name": "Swordfish Flakes", "course": "appetizer", "flavor": "umami", "stat": "swordfish_flakes",
		"desc": "Finish enemies under %d%% HP.", "con": "Bosses: a third of that.",
		"lv": [10, 15, 22]},
	# ---------------- MÓN CHÍNH (đổi đòn chém)
	{"id": "whirlwind_noodles", "name": "Whirlwind Noodles", "course": "main", "flavor": "", "stat": "radius",
		"desc": "Steps reach %d%% wider.", "con": "-15% damage.", "lv": [25, 45, 70]},
	{"id": "seared_swordfish", "name": "Seared Swordfish", "course": "main", "flavor": "", "stat": "blades", "sc": "n",
		"desc": "Every 3rd step fires %d blades (60%% dmg).", "con": "Steps 1-2 fire none.", "lv": [3, 5, 8]},
	{"id": "shaking_beef", "name": "Shaking Beef", "course": "main", "flavor": "", "stat": "shaking_beef",
		"desc": "+%d%% damage when hitting 1-2 enemies.", "con": "Crowds get nothing.", "lv": [40, 70, 110]},
	{"id": "tentacle_kebab", "name": "Tentacle Kebab", "course": "main", "flavor": "", "stat": "tentacle_kebab", "sc": "n",
		"desc": "Each step pulls the farthest enemy in %dm to you.", "con": "Nobody far: no pull.",
		"lv": [5, 6, 8]},
	# ---------------- ĐỒ UỐNG (chiêu theo nhịp)
	{"id": "blazing_ginger_tea", "name": "Blazing Ginger Tea", "course": "drink", "flavor": "", "stat": "fire_ring_cd", "sc": "cd",
		"desc": "Every %ds: ring of fire. Surrounded: x2.", "lv": [8, 6, 4]},
	{"id": "thunder_smoothie", "name": "Thunder Smoothie", "course": "drink", "flavor": "", "stat": "storm_cd", "sc": "cd",
		"desc": "Every %ds: 6 bolts (all on one if few enemies).", "lv": [7, 5, 3]},
	{"id": "lullaby_tea", "name": "Lullaby Shroom Tea", "course": "drink", "flavor": "", "stat": "sleep_cd", "sc": "cd",
		"desc": "Every %ds: enemies in 4m sleep 2s. First hit +50%%.", "lv": [12, 10, 7]},
	{"id": "magma_espresso", "name": "Magma Espresso", "course": "drink", "flavor": "", "stat": "espresso_cd", "sc": "cd",
		"desc": "Every %ds: next 3 steps +60%% damage.", "con": "-25% speed until used.", "lv": [10, 8, 6]},
	# ---------------- TRÁNG MIỆNG
	{"id": "flan", "name": "Caramel Flan", "course": "dessert", "flavor": "", "stat": "max_hp", "sc": "n",
		"desc": "+%d max heart(s), full heal.", "con": "-4% speed per extra heart.", "lv": [1, 1, 2]},
	{"id": "chili_jelly", "name": "Chili Jelly", "course": "dessert", "flavor": "", "stat": "chili_jelly",
		"desc": "+%d%% damage at 3 hearts or less.", "lv": [25, 40, 60]},
	{"id": "breeze_gelato", "name": "Breeze Gelato", "course": "dessert", "flavor": "", "stat": "speed",
		"desc": "+%d%% speed, x2 after a dodge.", "lv": [8, 12, 18]},
	{"id": "magnet_mochi", "name": "Lucky Mochi", "course": "dessert", "flavor": "", "stat": "luck",
		"desc": "+%d%% better plates, x2 with no rerolls.", "lv": [10, 15, 25]},
	{"id": "magma_pie", "name": "Magma Beef Pie", "course": "dessert", "flavor": "", "stat": "max_hp", "sc": "n",
		"desc": "+%d max heart(s), heal them.", "con": "-5% damage per heart.", "lv": [1, 2, 3]},
	{"id": "frost_brulee", "name": "Frost Brûlée", "course": "dessert", "flavor": "", "stat": "armor", "sc": "n",
		"desc": "+%d armor plate(s). Regrow after 8s unhit.",
		"lv": [1, 2, 3]},
	{"id": "corn_churros", "name": "Lightning Corn Churros", "course": "dessert", "flavor": "", "stat": "dash", "sc": "n",
		"desc": "+%d dash charge(s).", "con": "Dash recharges 10% slower per level.", "lv": [1, 1, 2]},
	{"id": "frost_cream", "name": "Frost Cream", "course": "dessert", "flavor": "", "stat": "frost_cream", "sc": "n",
		"desc": "Every 3rd hit freezes. Hit frozen: +50%%, %d shards.",
		"lv": [2, 3, 5]},
]


## Mô tả món với giá trị v ở cấp level
## con = cái giá (dòng riêng). Món nào cũng một dòng lợi + tối đa một dòng hại.
static func text(d: Dictionary, level: int, v: float) -> String:
	var t: String = d.desc % ([int(roundf(v)), d.x[level]] if d.has("x") else int(roundf(v)))
	if d.has("con"):
		t += "\n- " + String(d.con)
	return t


static func get_dish(id: String) -> Dictionary:
	for d in DISHES:
		if d.id == id:
			return d
	return {}
