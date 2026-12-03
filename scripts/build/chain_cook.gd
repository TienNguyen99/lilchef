class_name ChainCook
extends RefCounted
## Dữ liệu nấu dùng chung: kỹ thuật của dụng cụ (TECH, chiêu riêng mỗi dụng cụ), công thức thất lạc
## và kiểu món của Nồi Nấu. Chuỗi Nấu 5 bước đã bỏ (thay bằng CookPot), chỉ còn giữ phần dữ liệu này.

## cat: prep (sơ chế) · cook (nấu) · season (nêm) · plate (bày đĩa, chốt món)
const TECH := {
	"chop": {"name": "Chop", "icon": "🔪", "cat": "prep", "dmg": 1.4, "desc": "3 quick chops in front"},
	"slice": {"name": "Slice", "icon": "🗡", "cat": "prep", "dmg": 1.0, "desc": "Wide sweeping cut"},
	"skewer": {"name": "Skewer", "icon": "🍢", "cat": "prep", "dmg": 1.2, "desc": "Pierce a whole line"},
	"sear": {"name": "Sear", "icon": "🍳", "cat": "cook", "dmg": 1.6, "desc": "Pan slam, sets enemies on fire"},
	"simmer": {"name": "Simmer", "icon": "♨", "cat": "cook", "dmg": 1.0, "desc": "Boiling ring, slows enemies"},
	"flambe": {"name": "Flambé", "icon": "🔥", "cat": "cook", "dmg": 1.8, "desc": "Cone of fire"},
	"toss": {"name": "Toss", "icon": "🥘", "cat": "cook", "dmg": 1.0, "desc": "Pulls enemies together"},
	"season": {"name": "Season", "icon": "🧂", "cat": "season", "dmg": 0.5, "desc": "Doubles the flavors so far"},
	"plate": {"name": "Plate", "icon": "🍽", "cat": "plate", "dmg": 1.5, "desc": "Finish: serves the dish"},
}

## Công thức thất lạc: quy trình đúng (kỹ thuật:vị). "riddle" là lời gợi ý trong sổ.
const RECIPES := [
	{"id": "firework_tart", "name": "Firework Cherry Tart",
		"steps": ["chop:boom", "chop:boom", "sear:", "season:sweet", "plate:"],
		"riddle": "Twice the blade falls on the red fruit, once the flame licks, sweetness last of all."},
	{"id": "thunder_popcorn", "name": "Thunder Popcorn",
		"steps": ["slice:shock", "toss:shock", "season:", "plate:"],
		"riddle": "Cut the storm wide, toss it twice-charged, a pinch of salt, then serve."},
	{"id": "storm_hotpot", "name": "Storm Hotpot",
		"steps": ["chop:boom", "skewer:shock", "simmer:", "season:spicy", "plate:"],
		"riddle": "Fire fruit chopped, thunder pierced, let it bubble, burn the tongue, serve."},
]


## Kiểu món nổ ra theo tổ hợp vị (Nồi Nấu dùng)
static func _dish_kind(f: Dictionary) -> String:
	var boom: int = f.get("boom", 0)
	var shock: int = f.get("shock", 0)
	var spicy: int = f.get("spicy", 0)
	var sour: int = f.get("sour", 0)
	var sweet: int = f.get("sweet", 0)
	if boom > 0 and shock > 0:
		return "bomb_storm"
	if boom > 0 and boom >= spicy + sour + sweet:
		return "firework"
	if shock > 0:
		return "storm"
	if spicy + sour > 0:
		return "hotpot_pool"
	if sweet > 0:
		return "sweet_feast"
	return "shockwave"


const DISH_NAMES := {
	"bomb_storm": "Thunderbomb Platter", "firework": "Firework Feast", "storm": "Storm Bowl",
	"hotpot_pool": "Spicy-Sour Hotpot", "sweet_feast": "Sweet Feast", "shockwave": "Chef's Special",
}
