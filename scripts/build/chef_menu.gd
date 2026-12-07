class_name ChefMenu
extends RefCounted
## Thực Đơn (GDD v3 mục 4): 5 món theo thứ tự, sắp ngoài trận, tự lên món trong trận.
## - Đánh quái đầy thanh Phục Vụ -> món kế tiếp lên (vòng 0..4 rồi quay lại): màn bùng theo vị + hiệu ứng nền
##   theo vị cho tới khi món sau lên.
## - Luật ghép (món trước đổi món sau, thực đơn xoay vòng nên món 1 đứng sau món 5):
##   Chua: món sau bùng 2 lần · Cay: món sau đánh thêm quái đang cháy · Đậm: hai món kề mạnh x1.5
##   Sét: màn bùng của món trước dội lên 3 con gần nhất · Nổ: to gấp đôi nếu món trước khác vị
##   Ngọt ở Tráng miệng: vòng sau thanh Phục Vụ đầy nhanh x1.5
## - Hên xui: nguyên liệu tươi cùng vị làm món mạnh hơn; ~1/30 lần lên món thành Món Vàng (x3).

signal changed
signal served(ev: Dictionary)

const SLOTS := 5
const COURSES := ["Starter", "Soup", "Main", "Side", "Dessert"]
const SERVE_NEED := 10.0
## Món cơ bản ở làng: mỗi vị một nguyên liệu đặc trưng
const STARTERS := ["dragon_chili", "blast_cherry", "lightning_corn", "hail_candy", "acid_lime", "abyss_salt"]
const RULE_TEXT := {
	"sour": "Next dish fires twice",
	"spicy": "Next dish hits burning foes harder",
	"umami": "Both neighbours x1.5",
	"shock": "Echoes the dish before it",
	"boom": "x2 blast after another flavor",
	"sweet": "As Dessert: next round serves faster",
}
## Hai món cùng vị đứng liền nhau: món sau thành Lốc Xoáy (hút quái, đánh liên tục rồi bung)
const WHIRL_TEXT := "Same flavor twice in a row: Tornado"
const BURST_TEXT := {"spicy": "Ring of fire", "boom": "Big blast", "shock": "Chain lightning",
		"sweet": "Heal", "sour": "Slowing wave", "umami": "Crit surge"}

var dishes: Array = []      # id nguyên liệu đặc trưng ("" = trống)
var cur := -1               # món đang trên bàn
var meter := 0.0
var fresh := {}             # vị -> số nguyên liệu tươi nhặt trong chuyến
var fast := false           # vòng này đầy nhanh (Ngọt ở Tráng miệng)


func _init(ids: Array = []) -> void:
	dishes.resize(SLOTS)
	for i in SLOTS:
		dishes[i] = String(ids[i]) if i < ids.size() else ""


func flavor(i: int) -> String:
	var id: String = dishes[posmod(i, SLOTS)]
	return LarderData.flavor(id) if id != "" else ""


func filled() -> int:
	var n := 0
	for d in dishes:
		if d != "":
			n += 1
	return n


## Sức mạnh món ở chỗ i: tươi cùng vị + Đậm kề bên
func power(i: int) -> float:
	var f := flavor(i)
	if f == "":
		return 0.0
	var p := 1.0 + minf(float(fresh.get(f, 0)) * 0.06, 0.6)
	if flavor(i - 1) == "umami" or flavor(i + 1) == "umami":
		p *= 1.5
	return p


func need() -> float:
	return SERVE_NEED / (1.5 if fast else 1.0)


func add_fresh(f: String) -> void:
	fresh[f] = int(fresh.get(f, 0)) + 1
	changed.emit()


## Cộng thanh Phục Vụ; đầy thì lên món. Trả về sự kiện lên món hoặc {}.
func gain(x: float) -> Dictionary:
	if filled() == 0:
		return {}
	meter += x
	if meter < need():
		return {}
	meter -= need()
	return serve()


func serve(force_gold := false) -> Dictionary:
	if filled() == 0:
		return {}
	var nxt := cur
	for k in SLOTS:
		nxt = posmod(nxt + 1, SLOTS)
		if dishes[nxt] != "":
			break
	if nxt <= cur or cur < 0:
		fast = flavor(SLOTS - 1) == "sweet" and cur >= 0
	cur = nxt
	var f := flavor(cur)
	var prev := ""
	for k in range(1, SLOTS):
		if dishes[posmod(cur - k, SLOTS)] != "":
			prev = flavor(cur - k)
			break
	var fresh_n := 0
	for v in fresh.values():
		fresh_n += int(v)
	var gold := force_gold or randf() < 1.0 / 30.0 + fresh_n * 0.003
	var ev := {
		"i": cur, "flavor": f, "power": power(cur) * (3.0 if gold else 1.0), "gold": gold,
		"twice": prev == "sour", "hot": prev == "spicy",
		"echo": flavor(cur + 1) == "shock",
		"big": f == "boom" and prev != "" and prev != "boom",
		"whirl": f != "" and prev == f,
	}
	changed.emit()
	served.emit(ev)
	return ev


## Hiệu ứng nền của món đang trên bàn (cùng tên chỉ số RunBuild)
func stats() -> Dictionary:
	var s := {}
	if cur < 0:
		return s
	var p := 3.0 * power(cur)
	match flavor(cur):
		"spicy": s["burn_dps"] = 2.0 * p
		"boom": s["boom_chance"] = 3.0 * p
		"shock": s["shock_chain"] = 0.4 * p
		"sour": s["slow_on_hit"] = 5.0 * p
		"umami": s["crit"] = 3.0 * p
		"sweet": s["heal_every"] = maxf(60.0 - 5.0 * p, 15.0)
	return s


func flavor_counts() -> Dictionary:
	var c := {}
	for i in SLOTS:
		var f := flavor(i)
		if f != "":
			c[f] = int(c.get(f, 0)) + 1
	return c


func swap(a: int, b: int) -> void:
	var t: String = dishes[a]
	dishes[a] = dishes[b]
	dishes[b] = t
	changed.emit()


func put(i: int, id: String) -> void:
	dishes[i] = id
	changed.emit()


## Lửa trại: 3 món mời ngẫu nhiên theo vùng (không trùng nhau)
static func roll_offer(region: int) -> Array:
	var pool: Array = []
	for id in LarderData.ING:
		var r := int(LarderData.ING[id].region)
		if (r == region or r == 0 or randf() < 0.25) and LarderData.flavor(id) != "":
			pool.append(id)
	pool.shuffle()
	return pool.slice(0, 3)
