class_name RunBuild
extends RefCounted
## Build của MỘT người chơi trong một ván: khay món, cấp món, cộng hưởng vị, chỉ số tổng.

signal changed

## Thưởng cộng hưởng (cộng vào chỉ số) cho mốc 2 / 4 / 6 món Khai Vị cùng vị
const SYNERGY_STATS := {
	"boom": [{"boom_chance": 10}, {"boom_power": 50}, {"boom_chance": 30}],
	"shock": [{"shock_chain": 1}, {"shock_power": 50}, {"shock_chain": 2, "shock_power": 100}],
	"spicy": [{"burn_dps": 4}, {"burn_dps": 8}, {"burn_dps": 15}],
	"sweet": [{"heal_every": -15}, {"heal_every": -15}, {"max_hp": 1}],
	"sour": [{"slow_on_hit": 15}, {"slow_on_hit": 15}, {"power": 20}],
	"umami": [{"crit": 15}, {"crit": 10}, {"power": 30}],
}
const SYNERGY_TEXT := {
	"boom": ["+10% blast chance", "+50% blast damage", "+30% blast chance"],
	"shock": ["+1 chain target", "+50% lightning damage", "+2 chains, +100% lightning"],
	"spicy": ["+4 burn dmg/s", "+8 burn dmg/s", "+15 burn dmg/s"],
	"sweet": ["Heal 15 kills sooner", "Heal 15 kills sooner", "+1 max heart"],
	"sour": ["+15% slow", "+15% slow", "+20% damage"],
	"umami": ["+15% crit", "+10% crit", "+30% damage"],
}

## id -> {"level": 0..2, "mult": hệ số đĩa cao nhất từng ăn}
var tray: Dictionary = {}
var order: Array[String] = []
var rerolls := 3
var _pity := 0
var stats: Dictionary = {}
## Trường phái của dụng cụ đang cầm (GameState.STYLES): cộng chỉ số + 1 vị
var style: Dictionary = {}


func set_style(s: Dictionary) -> void:
	if s == style:
		return
	style = s
	recompute()


func level_of(id: String) -> int:
	return tray[id].level if tray.has(id) else -1


func course_count(course: String) -> int:
	var n := 0
	for id in tray:
		if DishDB.get_dish(id).course == course:
			n += 1
	return n


func flavor_counts() -> Dictionary:
	var out := {}
	for id in tray:
		var d := DishDB.get_dish(id)
		if d.course == "appetizer" and d.flavor != "":
			out[d.flavor] = out.get(d.flavor, 0) + 1
	if style.has("flavor"):
		out[style.flavor] = out.get(style.flavor, 0) + 1
	return out


func synergy_tier(flavor: String) -> int:
	var n: int = flavor_counts().get(flavor, 0)
	return 3 if n >= 6 else (2 if n >= 4 else (1 if n >= 2 else 0))


## Có thể dọn món này lên không (chưa tối đa cấp, còn chỗ trên khay)
func can_offer(d: Dictionary) -> bool:
	var lv := level_of(d.id)
	if lv >= 2:
		return false
	if lv == -1 and course_count(d.course) >= DishDB.COURSE_SLOTS[d.course]:
		return false
	return true


## Dọn 3 đĩa. Món cùng vị với build hiện tại xuất hiện nhiều gấp đôi.
func roll_offer(luck_bonus := 0.0) -> Array:
	var pool: Array = []
	var weights: Array[float] = []
	var fc := flavor_counts()
	for d in DishDB.DISHES:
		if not can_offer(d):
			continue
		var w := 1.0
		if d.flavor != "" and fc.get(d.flavor, 0) >= 2:
			w = 2.0
		if tray.has(d.id):
			w *= 1.3  # nâng cấp món đang có hơi dễ ra hơn
		pool.append(d)
		weights.append(w)
	var picks: Array = []
	for n in 3:
		if pool.is_empty():
			break
		var i := _weighted(weights)
		picks.append({"dish": pool[i], "plate": _roll_plate(luck_bonus + float(stats.get("luck", 0)))})
		pool.remove_at(i)
		weights.remove_at(i)
	return picks


func _weighted(weights: Array[float]) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var r := randf() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return i
	return weights.size() - 1


## Tung hạng đĩa. Bảo đảm: 8 lần liền không ra đĩa bạc trở lên thì lần 9 chắc chắn ra.
func _roll_plate(luck: float) -> int:
	if _pity >= 8:
		_pity = 0
		return 2 if randf() > 0.15 else 3
	var ws: Array[float] = []
	for i in DishDB.PLATES.size():
		var w: float = DishDB.PLATES[i].weight
		if i > 0:
			w *= 1.0 + luck / 100.0
		ws.append(w)
	var g := _weighted(ws)
	if g >= 2:
		_pity = 0
	else:
		_pity += 1
	return g


func eat(dish: Dictionary, plate: int) -> void:
	var mult: float = DishDB.PLATES[plate].mult
	if tray.has(dish.id):
		tray[dish.id].level = mini(tray[dish.id].level + 1, 2)
		tray[dish.id].mult = maxf(tray[dish.id].mult, mult)
	else:
		tray[dish.id] = {"level": 0, "mult": mult}
		order.append(dish.id)
	recompute()


func value(dish: Dictionary) -> float:
	var e: Dictionary = tray[dish.id]
	var base: float = dish.lv[e.level]
	# món "hồi chiêu" và "mỗi N kill": đĩa quý làm số nhỏ đi; còn lại làm số to lên
	if dish.stat in ["fire_ring_cd", "storm_cd", "heal_every"]:
		return base / sqrt(e.mult)
	if dish.stat in ["shock_chain", "blades", "max_hp"]:
		return roundf(base * (1.0 + (e.mult - 1.0) * 0.5))
	return roundf(base * e.mult)


func recompute() -> void:
	stats = {}
	for id in tray:
		var d := DishDB.get_dish(id)
		var v := value(d)
		if d.stat in ["fire_ring_cd", "storm_cd", "heal_every"]:
			stats[d.stat] = minf(stats.get(d.stat, 999.0), v)
		else:
			stats[d.stat] = stats.get(d.stat, 0.0) + v
	for k in style.get("stats", {}):
		var v := float(style.stats[k])
		if k in ["fire_ring_cd", "storm_cd", "heal_every"]:
			stats[k] = minf(stats.get(k, 999.0), v)
		else:
			stats[k] = stats.get(k, 0.0) + v
	for f in SYNERGY_STATS:
		var tier := synergy_tier(f)
		for t in tier:
			for k in SYNERGY_STATS[f][t]:
				# vị Ngọt chỉ rút ngắn hồi máu khi đã có nguồn hồi máu (trước đây ép về 15 kill)
				if k == "heal_every" and not stats.has("heal_every"):
					continue
				stats[k] = stats.get(k, 0.0) + float(SYNERGY_STATS[f][t][k])
	if stats.has("heal_every"):
		stats["heal_every"] = maxf(stats["heal_every"], 15.0)
	changed.emit()


func stat(key: String, default := 0.0) -> float:
	return stats.get(key, default)


## Mô tả món ở cấp sắp tới (dùng cho đĩa đang dọn)
static func preview_text(dish: Dictionary, next_level: int, plate: int) -> String:
	var base: float = dish.lv[next_level]
	var mult: float = DishDB.PLATES[plate].mult
	var v := base
	if dish.stat in ["fire_ring_cd", "storm_cd", "heal_every"]:
		v = base / sqrt(mult)
	elif dish.stat in ["shock_chain", "blades", "max_hp"]:
		v = roundf(base * (1.0 + (mult - 1.0) * 0.5))
	else:
		v = roundf(base * mult)
	return dish.desc % int(roundf(v))
