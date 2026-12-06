class_name FirePan
extends RefCounted
## Chảo Lửa (GDD v3 mục 4): lưới 4×4, hệ build duy nhất trong chuyến.
## - Nhiệt: góc 1, rìa 2, 4 ô giữa 3. Nắp Nồi làm ô kề nóng thêm 1 (tối đa 4).
## - Nguyên liệu cho hiệu ứng theo vị, mạnh theo nhiệt × hạng. Để ô nóng lâu thì chín dần rồi CHÁY KHÉT (mất tác dụng).
##   Muối Hột: nguyên liệu kề nó không bao giờ cháy. Góc (nhiệt 1) không chín, không cháy.
## - Thanh chín chạm vạch vàng: bấm E = Nấu Hoàn Hảo, thăng hạng (x1.5, x2), chín lại từ đầu.
## - Hai ô kề nhau khác vị ghép theo Bánh Xe Vị (DishDB.FUSIONS) -> RunBuild.fusions().
## - Hoàng Kim (trúng đậm ~1/30): chiếm 2 ô, không cháy, đổi đòn đánh (nhát thứ 3 nổ vàng theo vị).

signal changed

const N := 4
const BURN := 75.0          # chín tới mức này thì cháy khét
const GOLD_LO := 42.0       # vạch vàng: Nấu Hoàn Hảo trong khoảng này
const GOLD_HI := 52.0
const TIER_MULT := [1.0, 1.5, 2.0]
const TIER_NAME := ["", "Prime", "Perfect"]
## Đồ chảo hiếm: đổi luật, không phải nguyên liệu
const ITEMS := {
	"lid": {"name": "Pot Lid", "desc": "Cells next to it +1 heat"},
	"salt": {"name": "Coarse Salt", "desc": "Neighbours never burn"},
	"trivet": {"name": "Iron Trivet", "desc": "Neighbours fuse twice"},
}
## Hiệu ứng mỗi vị cho 1 điểm sức mạnh (nhiệt × hạng). Ngọt: hồi máu nhanh hơn (heal_every giảm)
const FLAVOR_TEXT := {"spicy": "Hits burn", "boom": "Hits may explode", "shock": "Hits chain",
		"sweet": "Kills heal", "sour": "Hits slow", "umami": "Crit chance"}

## 16 ô; {} = trống. Nguyên liệu: {id, flavor, tier, cook, burnt}. Đồ chảo: {item}. Hoàng Kim: {id, flavor, gold: ô kia}
var cells: Array = []
var taste_mult := 1.0


func _init() -> void:
	cells.resize(N * N)
	for i in cells.size():
		cells[i] = {}


static func make_ing(id: String, tier := 0) -> Dictionary:
	return {"id": id, "flavor": LarderData.flavor(id), "tier": tier, "cook": 0.0, "burnt": false}


static func make_item(item: String) -> Dictionary:
	return {"item": item}


static func make_gold(flavor: String) -> Dictionary:
	return {"id": "gold_" + flavor, "flavor": flavor, "tier": 2, "cook": 0.0, "burnt": false, "gold": -1}


static func base_heat(i: int) -> int:
	var x := i % N
	var y := i / N
	var edge_x := x == 0 or x == N - 1
	var edge_y := y == 0 or y == N - 1
	if edge_x and edge_y:
		return 1
	if edge_x or edge_y:
		return 2
	return 3


func neighbors(i: int) -> Array[int]:
	var out: Array[int] = []
	var x := i % N
	var y := i / N
	if x > 0: out.append(i - 1)
	if x < N - 1: out.append(i + 1)
	if y > 0: out.append(i - N)
	if y < N - 1: out.append(i + N)
	return out


func heat(i: int) -> int:
	var h := base_heat(i)
	for j in neighbors(i):
		if cells[j].get("item", "") == "lid":
			h += 1
	return mini(h, 4)


func salted(i: int) -> bool:
	for j in neighbors(i):
		if cells[j].get("item", "") == "salt":
			return true
	return false


static func is_ing(c: Dictionary) -> bool:
	return c.has("flavor")


func live(i: int) -> bool:
	return is_ing(cells[i]) and not cells[i].burnt


## Chảo nóng lên khi đang đánh (FloorRun.state == fighting). Trả về true nếu có ô vừa cháy.
func tick(delta: float) -> bool:
	var burnt_now := false
	for i in cells.size():
		var c: Dictionary = cells[i]
		if not is_ing(c) or c.burnt or c.has("gold"):
			continue
		var rate := float(heat(i) - 1)
		if rate <= 0.0:
			continue
		c.cook += delta * rate
		if salted(i):
			c.cook = minf(c.cook, BURN - 0.5)
		elif c.cook >= BURN:
			c.burnt = true
			burnt_now = true
	if burnt_now:
		changed.emit()
	return burnt_now


## Ô đang chạm vạch vàng (Nấu Hoàn Hảo được), -1 nếu không có
func ready_cell() -> int:
	for i in cells.size():
		var c: Dictionary = cells[i]
		if is_ing(c) and not c.burnt and not c.has("gold") and c.tier < 2 and c.cook >= GOLD_LO and c.cook <= GOLD_HI:
			return i
	return -1


func perfect(i: int) -> void:
	var c: Dictionary = cells[i]
	c.tier = mini(int(c.tier) + 1, 2)
	c.cook = 0.0
	changed.emit()


func strength(i: int) -> float:
	if not live(i):
		return 0.0
	return float(heat(i)) * TIER_MULT[int(cells[i].tier)] * taste_mult


## Số ô mỗi vị (Hoàng Kim tính 2): dùng cho VFX và Vị Át
func flavor_counts() -> Dictionary:
	var out := {}
	for i in cells.size():
		if live(i):
			var f: String = cells[i].flavor
			out[f] = out.get(f, 0) + 1
	return out


## Ghép Vị: mỗi cặp ô kề khác vị có trong Bánh Xe Vị cộng 1 (Kiềng Sắt kề: x2)
func fusions() -> Dictionary:
	var out := {}
	for i in cells.size():
		for j in neighbors(i):
			if j <= i or not live(i) or not live(j):
				continue
			var a: String = cells[i].flavor
			var b: String = cells[j].flavor
			if a == b:
				continue
			for f in DishDB.FUSIONS:
				if (f.a == a and f.b == b) or (f.a == b and f.b == a):
					var n := 2 if (_trivet(i) or _trivet(j)) else 1
					out[f.id] = int(out.get(f.id, 0)) + n
	return out


## Các cặp ô đang ghép (để vẽ dây nối trên chảo): [i, j, fusion_id]
func fused_pairs() -> Array:
	var out: Array = []
	for i in cells.size():
		for j in neighbors(i):
			if j <= i or not live(i) or not live(j) or cells[i].flavor == cells[j].flavor:
				continue
			for f in DishDB.FUSIONS:
				if (f.a == cells[i].flavor and f.b == cells[j].flavor) or (f.a == cells[j].flavor and f.b == cells[i].flavor):
					out.append([i, j, f.id])
	return out


func _trivet(i: int) -> bool:
	for j in neighbors(i):
		if cells[j].get("item", "") == "trivet":
			return true
	return false


## Chỉ số cộng vào RunBuild (cùng tên chỉ số với các nguồn cũ)
func stats() -> Dictionary:
	var s := {}
	var sweet := 0.0
	for i in cells.size():
		var p := strength(i)
		if p <= 0.0:
			continue
		match String(cells[i].flavor):
			"spicy": s["burn_dps"] = s.get("burn_dps", 0.0) + 2.0 * p
			"boom": s["boom_chance"] = s.get("boom_chance", 0.0) + 3.0 * p
			"shock": s["shock_chain"] = s.get("shock_chain", 0.0) + 0.4 * p
			"sour": s["slow_on_hit"] = s.get("slow_on_hit", 0.0) + 5.0 * p
			"umami": s["crit"] = s.get("crit", 0.0) + 3.0 * p
			"sweet": sweet += p
	if sweet > 0.0:
		s["heal_every"] = maxf(60.0 - 5.0 * sweet, 15.0)
	return s


## Vị của Hoàng Kim trên chảo ("" = không có): đổi đòn đánh
func gold_flavor() -> String:
	for c in cells:
		if c.has("gold"):
			return c.flavor
	return ""


func empty_cells() -> Array[int]:
	var out: Array[int] = []
	for i in cells.size():
		if cells[i].is_empty():
			out.append(i)
	out.sort_custom(func(a, b): return base_heat(a) > base_heat(b))
	return out


## Đặt vào ô trống nóng nhất. Hoàng Kim cần 2 ô ngang kề trống. Trả về ô đã đặt, -1 = hết chỗ.
func add(item: Dictionary) -> int:
	if item.has("gold"):
		for i in empty_cells():
			if i % N < N - 1 and cells[i + 1].is_empty():
				return place_gold(i, item)
		return -1
	var e := empty_cells()
	if e.is_empty():
		return -1
	place(e[0], item)
	return e[0]


## Đặt đè vào ô i (ô cũ bị bỏ; nửa Hoàng Kim thì bỏ cả đôi)
func place(i: int, item: Dictionary) -> void:
	remove(i)
	cells[i] = item
	changed.emit()


## Hoàng Kim tại ô i và i+1 (cùng hàng); đè lên thứ đang ở đó
func place_gold(i: int, item: Dictionary) -> int:
	if i % N == N - 1:
		i -= 1
	remove(i)
	remove(i + 1)
	var a := item.duplicate()
	var b := item.duplicate()
	a.gold = i + 1
	b.gold = i
	cells[i] = a
	cells[i + 1] = b
	changed.emit()
	return i


func remove(i: int) -> void:
	var c: Dictionary = cells[i]
	if c.has("gold") and int(c.gold) >= 0 and int(c.gold) < cells.size():
		cells[int(c.gold)] = {}
	cells[i] = {}


## Đổi chỗ hai ô (Hoàng Kim đứng yên)
func swap(a: int, b: int) -> bool:
	if a == b or cells[a].has("gold") or cells[b].has("gold"):
		return false
	var t: Dictionary = cells[a]
	cells[a] = cells[b]
	cells[b] = t
	changed.emit()
	return true


func count() -> int:
	var n := 0
	for c in cells:
		if not c.is_empty():
			n += 1
	return n


## Nắp Vung: 3 lựa chọn. luck (0..0.5, từ nguyên liệu tươi) nghiêng về hạng Prime và đồ chảo.
## force_gold: kiểm thử. Trả về mảng item (dạng make_ing / make_item / make_gold).
static func roll_lid(luck: float, region: int, force_gold := false) -> Array:
	var pool: Array = []
	for id in LarderData.ING:
		var r := int(LarderData.ING[id].region)
		if r == region or r == 0 or randf() < 0.2:
			pool.append(id)
	pool.shuffle()
	var out: Array = []
	var gold_slot := randi() % 3 if (force_gold or randf() < 1.0 / 30.0 + luck * 0.03) else -1
	for k in 3:
		if k == gold_slot:
			out.append(make_gold(DishDB.WHEEL[randi() % DishDB.WHEEL.size()]))
		elif randf() < 0.1 + luck * 0.3:
			out.append(make_item(ITEMS.keys()[randi() % ITEMS.size()]))
		else:
			out.append(make_ing(String(pool[k % pool.size()]), 1 if randf() < 0.15 + luck else 0))
	return out


static func item_name(c: Dictionary) -> String:
	if c.has("item"):
		return ITEMS[c.item].name
	if c.has("gold"):
		return "Golden " + DishDB.FLAVORS[c.flavor].name
	var t: String = TIER_NAME[int(c.tier)]
	return (t + " " if t != "" else "") + LarderData.ing_name(c.id)


static func item_desc(c: Dictionary) -> String:
	if c.has("item"):
		return ITEMS[c.item].desc
	if c.has("gold"):
		return "2 cells · 3rd hit: golden blast"
	return FLAVOR_TEXT.get(c.flavor, "")
