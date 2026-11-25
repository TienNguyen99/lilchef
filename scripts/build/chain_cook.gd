class_name ChainCook
extends RefCounted
## Chuỗi Nấu: mỗi nhát chém là một bước nấu. Logic chạy trên máy của người chơi;
## chủ phòng chỉ nhận "bước này là kỹ thuật gì, vị gì, hệ số bao nhiêu" để tính sát thương.

signal step_done(info: Dictionary)
signal chain_broken
signal changed

## Thời gian tối đa giữa hai nhát để chuỗi không bị ngắt
const GAP := 3.0  # đủ cho một combo vũ khí trọn vẹn (chiêu nấu ra ở nhát kết combo)
const MIN_LEN := 3
const MAX_LEN := 6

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
const TECH_ORDER := ["chop", "slice", "skewer", "sear", "simmer", "flambe", "toss", "season", "plate"]
const CAT_NAMES := {"prep": "Prep", "cook": "Cook", "season": "Season", "plate": "Plate"}
const INGREDIENTS := ["", "boom", "shock", "spicy", "sour", "sweet", "umami"]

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

var steps: Array = [
	{"tech": "slice", "flavor": "shock"},
	{"tech": "chop", "flavor": "boom"},
	{"tech": "flambe", "flavor": ""},
	{"tech": "season", "flavor": "boom"},
	{"tech": "plate", "flavor": ""},
]
var index := 0
## Hệ số thời gian giữa hai nhát (Át vị Điện làm ngắn lại)
var gap_mult := 1.0
var discovered: Dictionary = {}

var _gap := 0.0
var _prepped := false
var _cooked := false
var _flavors: Dictionary = {}
var _done: Array[String] = []


func tick(delta: float) -> void:
	if index == 0:
		return
	_gap += delta
	if _gap > GAP * gap_mult:
		break_chain()


func gap_ratio() -> float:
	return clampf(1.0 - _gap / (GAP * gap_mult), 0.0, 1.0) if index > 0 else 0.0


func break_chain() -> void:
	if index == 0:
		return
	_reset()
	chain_broken.emit()


func _reset() -> void:
	index = 0
	_gap = 0.0
	_prepped = false
	_cooked = false
	_flavors = {}
	_done.clear()


## Gọi mỗi nhát chém. Trả về thông tin bước để gửi lên chủ phòng.
func next_step() -> Dictionary:
	var s: Dictionary = steps[index]
	var t: Dictionary = TECH[s.tech]
	var mult := 1.0
	var note := ""
	match t.cat:
		"prep":
			_prepped = true
		"cook":
			if _prepped:
				mult = 1.5
				note = "Prepped x1.5"
			else:
				mult = 0.7
				note = "Undercooked!"
			_cooked = true
		"season":
			if _cooked:
				note = "Flavor x2"
			else:
				mult = 0.7
				note = "Too early!"
		"plate":
			if index != steps.size() - 1:
				note = "Plate goes last!"
				mult = 0.7
	if s.flavor != "":
		_flavors[s.flavor] = _flavors.get(s.flavor, 0) + 1
	if t.cat == "season" and _cooked:
		for k in _flavors:
			_flavors[k] *= 2
	_done.append("%s:%s" % [s.tech, s.flavor])
	var info := {"tech": s.tech, "flavor": s.flavor, "mult": mult, "note": note,
		"index": index, "first": index == 0, "complete": false}
	index += 1
	_gap = 0.0
	if index >= steps.size():
		if s.tech == "plate":
			info.complete = true
			info.flavors = _flavors.duplicate()
			info.dish = _dish_kind(_flavors)
			var r := _match_recipe()
			if not r.is_empty():
				info.recipe = r.id
				info.recipe_name = r.name
				info.first_time = not discovered.has(r.id)
				discovered[r.id] = true
		_reset()
	step_done.emit(info)
	return info


func _match_recipe() -> Dictionary:
	for r in RECIPES:
		if "|".join(PackedStringArray(r.steps)) == "|".join(PackedStringArray(_done)):
			return r
	return {}


## Loại Món Hoàn Thành theo tổ hợp vị trong chuỗi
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


# ------------------------------------------------------------------ sửa chuỗi
func cycle_tech(i: int, dir := 1) -> void:
	var k := TECH_ORDER.find(steps[i].tech)
	steps[i].tech = TECH_ORDER[(k + dir + TECH_ORDER.size()) % TECH_ORDER.size()]
	_reset()
	changed.emit()


func cycle_flavor(i: int, dir := 1) -> void:
	var k := INGREDIENTS.find(steps[i].flavor)
	steps[i].flavor = INGREDIENTS[(k + dir + INGREDIENTS.size()) % INGREDIENTS.size()]
	_reset()
	changed.emit()


## Gắn món Khai Vị vào bước i: xoay vòng qua pool (id món trên khay) + "" (bỏ gắn).
## Mỗi món chỉ gắn được 1 bước, mỗi bước tối đa 1 món.
func cycle_garnish(i: int, pool: Array, dir := 1) -> void:
	var opts: Array = [""]
	for id in pool:
		var used := false
		for j in steps.size():
			if j != i and steps[j].get("garnish", "") == id:
				used = true
		if not used:
			opts.append(id)
	var k := opts.find(steps[i].get("garnish", ""))
	steps[i].garnish = opts[(k + dir + opts.size()) % opts.size()]
	_reset()
	changed.emit()


func resize(n: int) -> void:
	n = clampi(n, MIN_LEN, MAX_LEN)
	while steps.size() < n:
		steps.insert(steps.size() - 1, {"tech": "chop", "flavor": ""})
	while steps.size() > n:
		steps.remove_at(steps.size() - 2)
	_reset()
	changed.emit()
