class_name StoryData
extends RefCounted
## Cốt truyện Đĩa Thế Giới (docs/story_design.md, docs/story_script.md). Lời tiếng Anh không dấu (font thiếu dấu Việt).
## Lưu ở GameState.meta.story = {step, seen[], fame, tickets{dân làng: số phiếu đã giao}, active, prog}.
## step: 0 mở đầu, 1 hồi 1. active = dân làng có phiếu đang nhận ("" = chưa nhận).

## Danh tiếng mở vòng 2 / vòng 3 của Đĩa Thế Giới
const FAME_RING := {2: 3, 3: 8}
const VILLAGERS := ["hearth", "plum", "copper", "rice", "pepper"]
## Danh tiếng để gặp dân làng (Cảnh 1.3)
const MEET := {"hearth": 0, "plum": 0, "copper": 1, "rice": 2, "pepper": 3}
const SPEAKERS := {
	"hearth": {"name": "Old Hearth", "color": Color(0.95, 0.55, 0.25)},
	"plum": {"name": "Granny Plum", "color": Color(0.75, 0.45, 0.7)},
	"copper": {"name": "Smith Copper", "color": Color(0.8, 0.5, 0.3)},
	"rice": {"name": "Miss Rice", "color": Color(0.55, 0.8, 0.4)},
	"pepper": {"name": "Little Pepper", "color": Color(0.9, 0.3, 0.3)},
	"memory": {"name": "Memory", "color": Color(0.85, 0.88, 0.95)},
}

## 15 phiếu (phụ lục kịch bản). need: nguyên liệu trong Kho; "cook": số lần nấu ở Nồi Làng sau khi nhận;
## "recipes": số trang công thức đã tìm. ask = lời khi nhận, done = lời khi giao.
const TICKETS := {
	"hearth": [
		{"title": "Dry Firewood", "need": {"blast_cherry": 3}, "ask": "Bring me dry wood. Cherry Hill has plenty.",
			"done": "Good wood. This fire must burn a long time."},
		{"title": "Red Coals", "need": {"magma_chili": 2}, "ask": "Coals, red hot. Try the Chili Ridge.",
			"done": "Hotter. Still not hot enough."},
		{"title": "A Taste I Never Had", "need": {"recipes": 3}, "ask": "Cook me something new. Find three lost recipes.",
			"done": "...I cannot taste. Never could. Tell no one."},
	],
	"plum": [
		{"title": "Wild Limes", "need": {"acid_lime": 3}, "ask": "Three wild limes, from the brook down south.",
			"done": "My inn smells of lime again. Thank you."},
		{"title": "Mushroom + Kelp", "need": {"spore_cap": 2, "abyss_salt": 1}, "ask": "Mushrooms and kelp, for a soup.",
			"done": "This soup... a guest used to love it. Long ago."},
		{"title": "Honey Lime Tea", "need": {"hail_candy": 2, "frost_lime": 1}, "ask": "Honey and lime. Let us brew tea.",
			"done": "That night I saw two by the pot. The one holding it had no face. Like you."},
	],
	"copper": [
		{"title": "Storm Corn", "need": {"lightning_corn": 3}, "ask": "Corn struck by lightning. For my forge.",
			"done": "The forge lives again!"},
		{"title": "Blast Powder", "need": {"blast_coal": 2}, "ask": "Blast coal, from deeper in the Boom lands.",
			"done": "I forged seven knives. Six got names. The seventh... no one named it."},
		{"title": "Storm Steel", "need": {"volt_jelly": 2}, "ask": "Volt jelly. It tempers steel.",
			"done": "This knife was their master's. It fits your hand."},
	],
	"rice": [
		{"title": "Flower Honey", "need": {"hail_candy": 3}, "ask": "Sweet candy from Honey Field. For the bees.",
			"done": "The bees are back!"},
		{"title": "Seeds of Three Lands", "need": {"hail_candy": 1, "acid_lime": 1, "spore_cap": 1}, "ask": "One seed each: sweet, sour, umami.",
			"done": "The field grows again. Soil remembers. Only people forget."},
		{"title": "Deep Roots", "need": {"roast_marrow": 2}, "ask": "Deep roots, from the outer ring.",
			"done": "Roots never forget. Neither do you."},
	],
	"pepper": [
		{"title": "Chili!", "need": {"dragon_chili": 3}, "ask": "Chili! The spicy ones from Ember Patch!",
			"done": "So hot! I want to cook hotter than you!"},
		{"title": "Your Own Dish", "need": {"cook": 1}, "ask": "Cook anything at the pot. I want to watch!",
			"done": "Old Hearth says I only cook well with my own taste..."},
		{"title": "Cook Together", "need": {"cook": 2}, "ask": "Cook with me! Two dishes, together!",
			"done": "Cooking with you beats cooking alone. Funny."},
	],
}

## Cảnh truyện: [người nói, câu]. Mỗi câu tối đa 2 dòng.
const SCENES := {
	"0.1": [["hearth", "The fire still burns. So there is still hope."],
		["hearth", "You remember nothing? No matter. No one here remembers taste."],
		["hearth", "Cook something at the pot. One dish, so the village knows it lives."]],
	"0.2": [["hearth", "See? Taste pushes back the mist."]],
	"0.3": [["plum", "A stranger? My inn ran out of limes long ago."],
		["plum", "The south brook still has wild limes. If you dare."]],
	"0.4": [["memory", "A hand sets a pot in the middle of a great plate."]],
	"0.4b": [["hearth", "You saw something? ...The mist makes people dream."],
		["hearth", "Do not trust it."]],
	"1.1": [["hearth", "This world is a plate. The Flavor Wheel once sat on it."],
		["hearth", "One night it cracked in six. Six greedy chefs split the pieces."]],
	"1.3a": [["copper", "Nice knife. I once forged knives for... never mind. Old story."]],
	"1.3b": [["rice", "The fields are dead. But seeds remain, if someone pushes the mist back."]],
	"1.3c": [["pepper", "Do you cook well? Teach me! I want a taste of my own!"]],
	"1.4": [["hearth", "South, Madam Brine guards a shard. She pickles the living in jars."],
		["hearth", "Bring the shard here. The village fire will keep it safe."]],
}
## Trà Lửa (story_design mục 3): mỗi lần về làng sau chuyến, Gác Lửa rót một chén. Uống = +TEA_HP máu tối đa
## chuyến sau. Mỗi chén gắn lưỡi vào nồi Vị Thứ Bảy thêm một sợi (đếm tea_drunk). Từ chối >= TEA_REFUSE_END lần mở Kết 5.
const TEA_HP := 2
const TEA_REFUSE_END := 5
const TEA_CHOICES := ["Drink", "Set it down"]
const TEA_FIRST := [["pepper", "Tea! I brewed it myself. For you."],
	["hearth", "Drink up. It warms the tongue."],
	["hearth", "You have a fine tongue. I can tell."]]
const TEA_AGAIN := [["hearth", "Back safe. Tea, as always."], ["hearth", "Drink. It warms the tongue."],
	["hearth", "Your tongue grows sharper. Good."], ["pepper", "I made it hotter this time!"]]
const TEA_REFUSED := [["hearth", "You turn down my tea? ...Next time, then."]]
const TEA_REFUSED_AGAIN := [["hearth", "Again? Hm."], ["hearth", "The tea goes cold, child."],
	["hearth", "...As you like."]]

## Món mở đầu: Ông Gác Lửa cho chút nguyên liệu để nấu món đầu tiên (Cảnh 0.1)
const STARTER := {"blast_cherry": 2, "acid_lime": 2}
## Suối Chanh = vùng Chua vòng 1 (khu hướng dẫn, Cảnh 0.4)
const LIME_BROOK := 3


static func s() -> Dictionary:
	var d: Dictionary = GameState.meta.get("story", {})
	if d.is_empty():
		d = {"step": 0, "seen": [], "fame": 0, "tickets": {}, "active": "", "prog": 0}
		GameState.meta["story"] = d
	return d


static func seen(id: String) -> bool:
	return id in s().seen


static func mark(id: String) -> void:
	if not seen(id):
		s().seen.append(id)
		GameState.save_meta()


static func fame() -> int:
	return int(s().fame)


static func ring_open(r: int) -> bool:
	return fame() >= int(FAME_RING.get(r, 0)) or "--god" in OS.get_cmdline_user_args()


static func done_count(v: String) -> int:
	return int(s().tickets.get(v, 0))


static func met(v: String) -> bool:
	return fame() >= int(MEET[v])


## Phiếu đang nhận ({} = không có)
static func active() -> Dictionary:
	var v: String = s().active
	if v == "" or done_count(v) >= 3:
		return {}
	return TICKETS[v][done_count(v)]


## Nhận phiếu kế tiếp: dân làng đã gặp, còn phiếu, xoay vòng sau người vừa giao.
static func take_next(after := "") -> String:
	var start := (VILLAGERS.find(after) + 1) % VILLAGERS.size()
	for i in VILLAGERS.size():
		var v: String = VILLAGERS[(start + i) % VILLAGERS.size()]
		if met(v) and done_count(v) < 3:
			s().active = v
			s().prog = 0
			GameState.save_meta()
			return v
	return ""


## Đã có / cần cho từng dòng của phiếu: [[tên, có, cần], ...]
static func progress(t: Dictionary) -> Array:
	var out := []
	for k in t.need:
		var n := int(t.need[k])
		match k:
			"cook":
				out.append(["Cook", mini(int(s().prog), n), n])
			"recipes":
				out.append(["Recipes", mini(MenuBookData.found_count(), n), n])
			_:
				# trong chuyến: tính cả túi đang mang (về làng mới vào Kho)
				var have := int(GameState.larder().get(k, 0)) + int(GameState.run_bag.get(k, 0))
				out.append([LarderData.ing_name(k), mini(have, n), n])
	return out


static func ready_to_give(t: Dictionary) -> bool:
	for row in progress(t):
		if row[1] < row[2]:
			return false
	return not t.is_empty()


## Giao phiếu: trừ nguyên liệu, +1 danh tiếng. Trả về dân làng vừa giao.
static func give() -> String:
	var t := active()
	if not ready_to_give(t):
		return ""
	var v: String = s().active
	for k in t.need:
		if LarderData.ING.has(k):
			GameState.larder_add(k, -int(t.need[k]))
	s().tickets[v] = done_count(v) + 1
	s().fame = fame() + 1
	s().active = ""
	s().prog = 0
	GameState.save_meta()
	return v


## Nấu ở Nồi Làng (được hay hỏng đều tính)
static func on_cook() -> void:
	s()["cooks"] = int(s().get("cooks", 0)) + 1
	GameState.save_meta()
	var t := active()
	if not t.is_empty() and t.need.has("cook"):
		s().prog = int(s().prog) + 1
		GameState.save_meta()


## Dòng ngắn cho phiếu ORDER trên HUD: "Wild Limes  1/3"
static func ticket_line() -> String:
	var t := active()
	if t.is_empty():
		return ""
	var have := 0
	var need := 0
	for row in progress(t):
		have += row[1]
		need += row[2]
	return "%s  %d/%d" % [t.title, have, need]


## Có chén trà đang chờ: đã nấu món đầu tiên và có chuyến mới chưa uống / từ chối
static func tea_due() -> bool:
	return seen("0.2") and int(GameState.meta.get("runs", 0)) > int(s().get("tea_run", 0))


static func tea_lines() -> Array:
	var n := int(s().get("tea_drunk", 0)) + int(s().get("tea_refused", 0))
	if n == 0:
		return TEA_FIRST
	return [TEA_AGAIN[(n - 1) % TEA_AGAIN.size()]] + ([TEA_AGAIN[1]] if n % 2 == 1 else [])


## idx 0 uống, 1 đặt xuống. Trả về câu đáp (rỗng khi uống).
static func tea_answer(idx: int) -> Array:
	s()["tea_run"] = int(GameState.meta.get("runs", 0))
	if idx == 0:
		s()["tea_drunk"] = int(s().get("tea_drunk", 0)) + 1
		s()["tea_buff"] = true
		GameState.save_meta()
		return []
	var r := int(s().get("tea_refused", 0))
	s()["tea_refused"] = r + 1
	s()["tea_buff"] = false
	GameState.save_meta()
	return TEA_REFUSED if r == 0 else [TEA_REFUSED_AGAIN[(r - 1) % TEA_REFUSED_AGAIN.size()]]


## Máu tối đa thêm cho chuyến này (đã uống trà trước khi đi)
static func tea_hp() -> int:
	return TEA_HP if bool(GameState.meta.get("story", {}).get("tea_buff", false)) else 0


static func lines(id: String) -> Array:
	return SCENES.get(id, [])


## Cảnh làng đang chờ phát (theo thứ tự). "" = không có.
static func village_pending() -> String:
	if not seen("0.1"):
		return "0.1"
	if seen("0.4") and not seen("0.4b"):
		return "0.4b"
	for pair in [["1.3a", 1], ["1.3b", 2], ["1.3c", 3]]:
		if fame() >= pair[1] and not seen(pair[0]):
			return pair[0]
	if not seen("1.4") and fame() >= 3 and _sour_cleared() >= 3:
		return "1.4"
	return ""


static func _sour_cleared() -> int:
	var n := 0
	for r in PlateData.RINGS:
		if PlateData.cleared(PlateData.zone(LIME_BROOK, r + 1)):
			n += 1
	return n
