class_name ChefMenu
extends RefCounted
## Thực Đơn (GDD v3 mục 4): 5 món theo thứ tự, sắp ngoài trận, tự lên món trong trận.
## - Đánh quái đầy thanh Phục Vụ -> món kế tiếp lên (vòng 0..4 rồi quay lại): màn bùng theo vị + hiệu ứng nền
##   theo vị cho tới khi món sau lên.
## - Món quyết định vai trò, vị quyết định hệ:
##   Khai vị: buff chef tới hết chuyến · Canh: vũng debuff đọng lại · Món chính: kỹ năng lớn nhất
##   Món phụ: dội lại Món chính lên đám quái gần · Tráng miệng: hồi máu, vòng sau nạp nhanh
## - Lốc Xoáy cộng dồn: món cùng vị liền nhau trong một vòng thành lốc, chuỗi càng dài lốc càng to
##   (món thứ 2 cấp 1 ... món thứ 5 cấp 4 = Đại Lốc).
## - Hên xui: nguyên liệu tươi cùng vị làm món mạnh hơn; ~1/30 lần lên món thành Món Vàng (x3).

signal changed
signal served(ev: Dictionary)

const SLOTS := 5
const COURSES := ["Starter", "Soup", "Main", "Side", "Dessert"]
const SERVE_NEED := 10.0
## Món cơ bản ở làng: mỗi vị một nguyên liệu đặc trưng
const STARTERS := ["dragon_chili", "blast_cherry", "lightning_corn", "hail_candy", "acid_lime", "abyss_salt"]
const ROLE := ["buff", "debuff", "main", "side", "dessert"]
const ROLE_TEXT := {
	"buff": {"spicy": "+15% damage", "umami": "+12% crit", "shock": "+10% speed, zaps",
			"boom": "Kills may explode", "sour": "Hits slow foes", "sweet": "Regen health"},
	"debuff": {"spicy": "Burning pool", "sweet": "Freezing pool", "sour": "Slowing pool",
			"shock": "Stunning pool", "boom": "Blast pool", "umami": "Foes take more dmg"},
}
const SIDE_TEXT := "Echoes the Main"
const DESSERT_TEXT := {"sweet": "Big heal, faster round", "": "Heal, faster round"}
## Món cùng vị liền nhau: món sau thành Lốc Xoáy, chuỗi dài hơn lốc to hơn
const WHIRL_TEXT := "Same flavor in a row: Tornado"
const BURST_TEXT := {"spicy": "Ring of fire", "boom": "Big blast", "shock": "Chain lightning",
		"sweet": "Heal", "sour": "Slowing wave", "umami": "Crit surge"}

var dishes: Array = []      # id nguyên liệu đặc trưng ("" = trống)
var cur := -1               # món đang trên bàn
var meter := 0.0
var fresh := {}             # vị -> số nguyên liệu tươi nhặt trong chuyến
var fast := 1.0             # hệ số nạp thanh vòng này (Tráng miệng vòng trước)
var fast_next := 1.0
var buff := ""              # vị Khai vị đã lên: buff chef tới hết chuyến
var buff_pw := 1.0
var last_main := ""         # vị Món chính vừa lên (Món phụ dội lại)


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


## Sức mạnh món ở chỗ i: nguyên liệu tươi cùng vị
func power(i: int) -> float:
	var f := flavor(i)
	if f == "":
		return 0.0
	return 1.0 + minf(float(fresh.get(f, 0)) * 0.06, 0.6)


static func role(i: int) -> String:
	return ROLE[posmod(i, SLOTS)]


## Độ dài chuỗi cùng vị kết thúc ở chỗ i, tính trong một vòng (không vòng qua món 5 -> món 1)
func streak(i: int) -> int:
	var f := flavor(i)
	if f == "":
		return 0
	var n := 1
	var k := i - 1
	while k >= 0 and flavor(k) == f:
		n += 1
		k -= 1
	return n


## Chữ ngắn mô tả món vị f đặt ở chỗ i
static func effect_text(i: int, f: String) -> String:
	match role(i):
		"buff", "debuff":
			return String(ROLE_TEXT[role(i)].get(f, ""))
		"main":
			return String(BURST_TEXT.get(f, ""))
		"side":
			return SIDE_TEXT
	return String(DESSERT_TEXT.get(f, DESSERT_TEXT[""]))


func need() -> float:
	return SERVE_NEED / fast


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
		fast = fast_next
		fast_next = 1.0
	cur = nxt
	var f := flavor(cur)
	var rl := role(cur)
	var st := streak(cur)
	var fresh_n := 0
	for v in fresh.values():
		fresh_n += int(v)
	var gold := force_gold or randf() < 1.0 / 30.0 + fresh_n * 0.003
	var ev := {
		"i": cur, "flavor": f, "power": power(cur) * (3.0 if gold else 1.0), "gold": gold,
		"role": rl, "whirl": st - 1 if st >= 2 else 0, "main": last_main,
	}
	match rl:
		"buff":
			buff = f
			buff_pw = float(ev.power)
		"main":
			last_main = f
		"dessert":
			fast_next = 1.5 if f == "sweet" else 1.25
	changed.emit()
	served.emit(ev)
	return ev


## Buff Khai vị (cùng tên chỉ số RunBuild), giữ tới hết chuyến
func stats() -> Dictionary:
	var s := {}
	var p := buff_pw
	match buff:
		"spicy": s["power"] = 15.0 * p
		"umami": s["crit"] = 12.0 * p
		"shock":
			s["speed"] = 10.0 * p
			s["shock_chain"] = 0.5 * p
		"boom": s["boom_chance"] = 8.0 * p
		"sour": s["slow_on_hit"] = 12.0 * p
		"sweet": s["heal_every"] = maxf(30.0 - 5.0 * p, 12.0)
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


## Lửa trại: 3 món mời ngẫu nhiên theo vùng (không trùng nhau), ưu tiên món chưa có trong kho
static func roll_offer(region: int, have: Array = []) -> Array:
	var pool: Array = []
	var old: Array = []
	for id in LarderData.ING:
		var r := int(LarderData.ING[id].region)
		if (r == region or r == 0 or randf() < 0.25) and LarderData.flavor(id) != "":
			(old if have.has(id) else pool).append(id)
	pool.shuffle()
	old.shuffle()
	return (pool + old).slice(0, 3)
