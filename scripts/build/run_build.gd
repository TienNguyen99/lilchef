class_name RunBuild
extends RefCounted
## Build của MỘT người chơi trong một ván: khay món, cấp món, Ghép Vị (Bánh Xe Vị), chỉ số tổng.

signal changed

## id -> {"level": 0..2, "mult": hệ số đĩa cao nhất từng ăn}
var tray: Dictionary = {}
var order: Array[String] = []
var rerolls := 3
var _pity := 0
var stats: Dictionary = {}
## Món cơ chế đang bật: stat -> [giá trị, cấp]
var mech: Dictionary = {}
## Trường phái của dụng cụ đang cầm (GameState.STYLES): cộng chỉ số + 1 vị
var style: Dictionary = {}
## Hệ sát thương của dụng cụ đang cầm (Player.ELEMENTS)
var element := ""
## Chảo Lửa (GDD v3 mục 4): nguồn build chính trong chuyến; null ngoài chuyến
var menu: ChefMenu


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


## Nguồn vị: món Khai Vị trên khay + trường phái dụng cụ.
func flavor_counts() -> Dictionary:
	var out := {}
	for id in tray:
		var d := DishDB.get_dish(id)
		if d.course == "appetizer" and d.flavor != "":
			out[d.flavor] = out.get(d.flavor, 0) + 1
	if style.has("flavor"):
		out[style.flavor] = out.get(style.flavor, 0) + 1
	if menu:
		var pc := menu.flavor_counts()
		for k in pc:
			out[k] = out.get(k, 0) + pc[k]
	return out


## Các fusion đang bật: id -> độ mạnh n (>=1)
func fusions() -> Dictionary:
	if menu:
		return {}   # trong chuyến: Thực Đơn ghép bằng thứ tự món, không ghép vị kiểu cũ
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
	# chỉ món trong menu mang theo (chọn ở Bếp Làng)
	if not (d.id in GameState.carry_menu()):
		return false
	if lv == -1 and course_count(d.course) >= DishDB.COURSE_SLOTS[d.course]:
		return false
	return true


## Dọn 3 đĩa. Món cùng vị với build hiện tại ra nhiều gấp đôi, vị có nhiều trong túi cũng ra nhiều hơn.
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
		# săn gì ăn nấy: vị nhặt nhiều trong túi ra nhiều hơn (tối đa x2.5)
		if d.flavor != "":
			w *= 1.0 + 0.3 * mini(int(GameState.pantry.get(d.flavor, 0)), 5)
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


## free = món dọn sẵn đầu ván: không tính điểm thành thạo
func eat(dish: Dictionary, plate: int, free := false) -> void:
	var mult: float = DishDB.PLATES[plate].mult
	if tray.has(dish.id):
		tray[dish.id].level = mini(tray[dish.id].level + 1, 2)
		tray[dish.id].mult = maxf(tray[dish.id].mult, mult)
	else:
		# thành thạo vĩnh viễn: món đã luyện thì nấu lần đầu đã ở cấp đó
		tray[dish.id] = {"level": GameState.mastery_level(dish.id), "mult": mult}
		order.append(dish.id)
		if paired(dish.id):
			GameState.say("Flavor pair: +15%", Color(1, 0.85, 0.4))
	if not free:
		GameState.add_mastery(dish.id, plate)
	MenuBookData.mark_tasted(dish.id, tray[dish.id].level)
	recompute()


func value(dish: Dictionary) -> float:
	var e: Dictionary = tray[dish.id]
	return scaled(dish, float(dish.lv[e.level]), e.mult * (PAIR_MULT if paired(dish.id) else 1.0) * route_mult(String(dish.get("flavor", ""))))


## Đường Ghép trên Đĩa Thế Giới (world_map_design): vị -> số bậc trong chuyến (PlateData.start_run xoá)
static var route_pairs: Dictionary = {}


static func route_pair(a: String, b: String) -> void:
	for f in [a, b]:
		route_pairs[f] = int(route_pairs.get(f, 0)) + 1


## Mỗi Đường Ghép có vị của món: +15%, cộng dồn với cặp trên khay
static func route_mult(f: String) -> float:
	return 1.0 + (PAIR_MULT - 1.0) * int(route_pairs.get(f, 0))


## Xếp khay: món kề nhau trên khay (theo thứ tự ăn) mà là cặp vị kề nhau trên Bánh Xe Vị -> cả hai mạnh thêm
const PAIR_MULT := 1.15


func paired(id: String) -> bool:
	var i := order.find(id)
	if i < 0:
		return false
	var f: String = DishDB.get_dish(id).flavor
	if f == "":
		return false
	for j in [i - 1, i + 1]:
		if j < 0 or j >= order.size():
			continue
		var g: String = DishDB.get_dish(order[j]).flavor
		if g != "" and g != f and _wheel_neighbors(f, g):
			return true
	return false


static func _wheel_neighbors(a: String, b: String) -> bool:
	var n := DishDB.WHEEL.size()
	var ia := DishDB.WHEEL.find(a)
	var ib := DishDB.WHEEL.find(b)
	return ia >= 0 and ib >= 0 and (absi(ia - ib) == 1 or absi(ia - ib) == n - 1)


## Áp hệ số đĩa: "cd" (hồi chiêu / mỗi N kill) nhỏ đi, "n" (số đếm) tăng một nửa, còn lại nhân thẳng
static func scaled(dish: Dictionary, base: float, mult: float) -> float:
	match String(dish.get("sc", "")):
		"cd": return base / sqrt(mult)
		"n": return roundf(base * (1.0 + (mult - 1.0) * 0.5))
	return roundf(base * mult)


func recompute() -> void:
	stats = {}
	mech = {}
	for id in tray:
		var d := DishDB.get_dish(id)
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
	if menu:
		var ps := menu.stats()
		for k in ps:
			if k == "heal_every":
				stats[k] = minf(stats.get(k, 999.0), ps[k])
			else:
				stats[k] = stats.get(k, 0.0) + ps[k]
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
	if key == "power":
		v += GameState.tasted_bonus()   # món từng nếm: +1% mỗi món, vĩnh viễn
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


## Chỉ số đến từ đâu: [[tên nguồn, giá trị], ...] (tooltip giữ Alt). Cùng thứ tự cộng với recompute + stat.
func stat_sources(key: String) -> Array:
	var out: Array = []
	for id in tray:
		var d := DishDB.get_dish(id)
		if d.stat == key:
			out.append([d.name, value(d)])
		if key == "power" and d.stat == "radius":
			out.append([d.name, -15.0])
		elif key == "power" and d.id == "magma_pie":
			out.append([d.name, -5.0 * value(d)])
		elif key == "speed" and d.id == "flan":
			out.append([d.name, -4.0 * value(d)])
	if menu and menu.stats().has(key):
		out.append(["Menu bar", float(menu.stats()[key])])
	if Player.ELEMENTS.has(element) and Player.ELEMENTS[element].stats.has(key):
		out.append([Player.ELEMENTS[element].name + " element", float(Player.ELEMENTS[element].stats[key])])
	if style.get("stats", {}).has(key):
		out.append([String(style.get("name", "Style")) + " style", float(style.stats[key])])
	if key == "power" and GameState.tasted_bonus() != 0.0:
		out.append(["Dishes tasted", GameState.tasted_bonus()])
	var role := GameState.menu_role()
	var lv := MenuBookData.menu_level(role)
	if key == "power" and role == "dps":
		out.append(["Menu branch", 15.0 + 5.0 * lv])
	elif key == "armor" and role == "tank":
		out.append(["Menu branch", 1.0 + floorf(lv / 2.0)])
	elif key == "speed" and role == "support":
		out.append(["Menu branch", 10.0 + 2.0 * lv])
	for r in MenuBookData.risky_active():
		var rs: Dictionary = MenuBookData.RISKY[r].stats
		if rs.has(key):
			out.append([MenuBookData.RISKY[r].name, float(rs[key])])
	return out


## Mô tả món ở cấp sắp tới (dùng cho đĩa đang dọn)
static func preview_text(dish: Dictionary, next_level: int, plate: int) -> String:
	return DishDB.text(dish, next_level, scaled(dish, float(dish.lv[next_level]), DishDB.PLATES[plate].mult))
