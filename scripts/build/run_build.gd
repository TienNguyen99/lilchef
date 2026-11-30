class_name RunBuild
extends RefCounted
## Build của MỘT người chơi trong một ván: khay món, cấp món, Ghép Vị (Bánh Xe Vị), chỉ số tổng.

signal changed

## Món gắn vào một bước Chuỗi Nấu: chỉ kích hoạt khi bước đó trúng, nhưng mạnh x2 (dồn vào 1 nhát)
const GARNISH_MULT := 2.0
const AFFINITY_MULT := 1.5
## Món "theo nhịp" không gắn được vào bước nấu (giữ hiệu ứng luôn bật)
const ALWAYS_ON := ["heal_every", "magma_meatball", "honey_glaze", "ember_skewers", "static_popcorn"]

## id -> {"level": 0..2, "mult": hệ số đĩa cao nhất từng ăn}
var tray: Dictionary = {}
var order: Array[String] = []
var rerolls := 3
var _pity := 0
var stats: Dictionary = {}
## Món cơ chế đang bật (không tính món đã gắn vào bước): stat -> [giá trị, cấp]
var mech: Dictionary = {}
## Trường phái của dụng cụ đang cầm (GameState.STYLES): cộng chỉ số + 1 vị
var style: Dictionary = {}
## Hệ sát thương của dụng cụ đang cầm (Player.ELEMENTS)
var element := ""
## Chuỗi Nấu của người chơi (để biết món nào đang gắn vào bước nào)
var chain: ChainCook


func set_style(s: Dictionary) -> void:
	if s == style:
		return
	style = s
	recompute()


func set_element(e: String) -> void:
	if e == element:
		return
	element = e
	recompute()


func level_of(id: String) -> int:
	return tray[id].level if tray.has(id) else -1


func course_count(course: String) -> int:
	var n := 0
	for id in tray:
		if DishDB.get_dish(id).course == course:
			n += 1
	return n


## Nguồn vị: món Khai Vị trên khay (gắn trước một bước Season đã qua Cook thì đếm x2) + trường phái dụng cụ.
func flavor_counts() -> Dictionary:
	var out := {}
	var att := attached()
	for id in tray:
		var d := DishDB.get_dish(id)
		if d.course == "appetizer" and d.flavor != "":
			var n := 1
			if att.has(id) and seasoned(att[id]):
				n = 2
			out[d.flavor] = out.get(d.flavor, 0) + n
	if style.has("flavor"):
		out[style.flavor] = out.get(style.flavor, 0) + 1
	return out


## id món -> chỉ số bước đang gắn (chỉ món có trên khay)
func attached() -> Dictionary:
	var out := {}
	if chain == null:
		return out
	for i in chain.steps.size():
		var g: String = chain.steps[i].get("garnish", "")
		if g != "" and tray.has(g):
			out[g] = i
	return out


## Bước i có một bước Season đứng sau, và Season đó có Cook đứng trước (khớp luật ChainCook.next_step)
func seasoned(i: int) -> bool:
	if chain == null:
		return false
	var cooked := false
	for j in chain.steps.size():
		var cat: String = ChainCook.TECH[chain.steps[j].tech].cat
		if cat == "cook":
			cooked = true
		elif cat == "season" and cooked and j > i:
			return true
	return false


## Món gắn ở bước i: {dish, v (giá trị đã nhân), aff (đúng ái lực), seasoned}. Rỗng nếu không có.
func garnish_at(i: int) -> Dictionary:
	if chain == null or i < 0 or i >= chain.steps.size():
		return {}
	var g: String = chain.steps[i].get("garnish", "")
	if g == "" or not tray.has(g):
		return {}
	var d := DishDB.get_dish(g)
	var aff: bool = DishDB.AFFINITY.get(d.flavor, "") == ChainCook.TECH[chain.steps[i].tech].cat
	var v := value(d) * GARNISH_MULT * (AFFINITY_MULT if aff else 1.0)
	if d.stat == "heal_every":
		v = 3.0 * (AFFINITY_MULT if aff else 1.0)  # mỗi lần trúng = +3 kill vào bộ đếm hồi máu
	return {"dish": d, "v": v, "aff": aff, "seasoned": seasoned(i), "lv": tray[g].level}


## Các fusion đang bật: id -> độ mạnh n (>=1)
func fusions() -> Dictionary:
	var fc := flavor_counts()
	var out := {}
	for f in DishDB.FUSIONS:
		var n: int = mini(fc.get(f.a, 0), fc.get(f.b, 0))
		if f.clash:
			n -= 1
		if n >= 1:
			out[f.id] = n
	return out


## Vị Át (>=3 nguồn và > 2 lần mọi vị khác), "" nếu không có
func dominant() -> String:
	var fc := flavor_counts()
	for f in fc:
		if fc[f] < 3:
			continue
		var ok := true
		for g in fc:
			if g != f and fc[f] <= 2 * int(fc[g]):
				ok = false
		if ok:
			return f
	return ""


static func fusion_value(id: String, n: int) -> int:
	match id:
		"firecracker": return 6 + 4 * n
		"caramel_chili": return mini(15 + 10 * n, 60)
		"sweet_sour": return maxi(34 - 6 * n, 12)
		"ceviche": return 250 + 50 * n
		"dashi_spark": return n + 1
		"popcorn_storm": return n
		"pickle_bomb": return 30 + 20 * n
		"maillard": return 20 + 15 * n
		"sugar_rush": return maxi(30 - 4 * n, 14)
	return 0


static func fusion_text(id: String, n: int) -> String:
	return DishDB.fusion(id).desc % fusion_value(id, n)


## Có thể dọn món này lên không (chưa tối đa cấp, còn chỗ trên khay)
func can_offer(d: Dictionary) -> bool:
	var lv := level_of(d.id)
	if lv >= 2:
		return false
	# mỗi nhân vật chỉ nấu khai vị thuộc 2 vị của mình
	if not MenuBookData.char_can_cook(GameState.menu_role(), d):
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
		var lk := float(stats.get("luck", 0)) * (2.0 if rerolls <= 0 else 1.0)  # Lucky Mochi: hết lượt đổi thì x2
		picks.append({"dish": pool[i], "plate": _roll_plate(luck_bonus + lk)})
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
	# hạng Sổ Menu càng cao, đĩa quý càng dễ ra
	luck += MenuBookData.RANKS[MenuBookData.rank_index(MenuBookData.found_count())].luck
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
	MenuBookData.mark_tasted(dish.id, tray[dish.id].level)
	recompute()


func value(dish: Dictionary) -> float:
	var e: Dictionary = tray[dish.id]
	return scaled(dish, float(dish.lv[e.level]), e.mult)


## Áp hệ số đĩa: "cd" (hồi chiêu / mỗi N kill) nhỏ đi, "n" (số đếm) tăng một nửa, còn lại nhân thẳng
static func scaled(dish: Dictionary, base: float, mult: float) -> float:
	match String(dish.get("sc", "")):
		"cd": return base / sqrt(mult)
		"n": return roundf(base * (1.0 + (mult - 1.0) * 0.5))
	return roundf(base * mult)


func recompute() -> void:
	stats = {}
	mech = {}
	var att := attached()
	for id in tray:
		var d := DishDB.get_dish(id)
		# món đã gắn vào Chuỗi Nấu chỉ kích hoạt khi bước đó trúng (horde_test._garnish)
		if att.has(id) and not d.stat in ALWAYS_ON:
			continue
		var v := value(d)
		if d.get("sc", "") == "cd":
			stats[d.stat] = minf(stats.get(d.stat, 999.0), v)
		else:
			stats[d.stat] = stats.get(d.stat, 0.0) + v
		mech[d.stat] = [v, int(tray[id].level)]
		# đánh đổi của món chính / tráng miệng chỉ số
		if d.stat == "radius":
			stats["power"] = stats.get("power", 0.0) - 15.0
		elif d.id == "flan":
			stats["speed"] = stats.get("speed", 0.0) - 4.0 * v
		elif d.id == "magma_pie":
			stats["power"] = stats.get("power", 0.0) - 5.0 * v
		elif d.id == "corn_churros":
			stats["dash_slow"] = stats.get("dash_slow", 0.0) + 10.0 * (int(tray[id].level) + 1)
	if Player.ELEMENTS.has(element):
		var es: Dictionary = Player.ELEMENTS[element].stats
		for k in es:
			stats[k] = stats.get(k, 0.0) + float(es[k])
	for k in style.get("stats", {}):
		var v := float(style.stats[k])
		if k in ["fire_ring_cd", "storm_cd", "heal_every"]:
			stats[k] = minf(stats.get(k, 999.0), v)
		else:
			stats[k] = stats.get(k, 0.0) + v
	var dom := dominant()
	if dom != "":
		var ds: Dictionary = DishDB.DOMINANT[dom].stats
		for k in ds:
			# Ngọt chỉ rút ngắn hồi máu khi đã có nguồn hồi máu
			if k == "heal_every" and not stats.has("heal_every"):
				continue
			stats[k] = stats.get(k, 0.0) + float(ds[k])
	if stats.has("heal_every"):
		stats["heal_every"] = maxf(stats["heal_every"], 15.0)
	changed.emit()


func stat(key: String, default := 0.0) -> float:
	var v: float = stats.get(key, default)
	# Nhánh menu (Sổ Menu), mạnh lên theo cấp nguyên liệu quý (MenuBookData.perk_text)
	var role := GameState.menu_role()
	var lv := MenuBookData.menu_level(role)
	match role:
		"dps":
			if key == "power":
				v += 15.0 + 5.0 * lv
		"tank":
			if key == "armor":
				v += 1.0 + floorf(lv / 2.0)
		"healer":
			# cả đội hồi 1 tim mỗi N kill; đã có nguồn hồi máu thì nhanh hơn 20%
			if key == "heal_every":
				var base := 45.0 - 4.0 * lv
				v = base if v <= 0.0 else maxf(minf(v * 0.8, base), 15.0)
		"support":
			if key == "speed":
				v += 10.0 + 2.0 * lv
	# Món hiểm đang bật
	for r in MenuBookData.risky_active():
		var rs: Dictionary = MenuBookData.RISKY[r].stats
		if rs.has(key):
			if key == "self_burn":
				v = float(rs[key]) if v <= 0.0 else minf(v, float(rs[key]))
			else:
				v += float(rs[key])
	return v


## Mô tả món ở cấp sắp tới (dùng cho đĩa đang dọn)
static func preview_text(dish: Dictionary, next_level: int, plate: int) -> String:
	return DishDB.text(dish, next_level, scaled(dish, float(dish.lv[next_level]), DishDB.PLATES[plate].mult))
