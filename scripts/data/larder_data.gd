class_name LarderData
extends RefCounted
## Nguyên liệu có tên (GAME_DESIGN 7.1) và công thức bí mật của Nồi Làng (7.2).
## Quái rơi nguyên liệu của chính loài đó (KIND_DROP); boss và loài chưa có thì roll theo vùng 50/35/15%.
## Nguyên liệu thừa cuối ván vào Kho (meta.larder), đem nấu ở Nồi Làng để tìm công thức thất lạc.

const ING := {
	# Rừng Pháo Hoa
	"blast_cherry": {"name": "Blast Cherry", "flavor": "boom", "region": 0},
	"dragon_chili": {"name": "Dragon Chili", "flavor": "spicy", "region": 0},
	"lightning_corn": {"name": "Lightning Corn", "flavor": "shock", "region": 0},
	# Vực Sâu San Hô
	"abyss_salt": {"name": "Abyss Salt", "flavor": "umami", "region": 1},
	"acid_lime": {"name": "Acid Lime", "flavor": "sour", "region": 1},
	"volt_jelly": {"name": "Volt Jelly", "flavor": "shock", "region": 1},
	# Đồng Cỏ Giông Bão
	"thunder_apple": {"name": "Thunder Apple", "flavor": "shock", "region": 2},
	"stormcap": {"name": "Stormcap", "flavor": "umami", "region": 2},
	"hail_candy": {"name": "Hail Candy", "flavor": "sweet", "region": 2},
	# Núi Lò Rèn
	"magma_chili": {"name": "Magma Chili", "flavor": "spicy", "region": 3},
	"blast_coal": {"name": "Blast Coal", "flavor": "boom", "region": 3},
	"roast_marrow": {"name": "Roast Marrow", "flavor": "umami", "region": 3},
	# Lãnh Nguyên Trắng
	"frost_lime": {"name": "Frost Lime", "flavor": "sour", "region": 4},
	"snow_sugar": {"name": "Snow Sugar", "flavor": "sweet", "region": 4},
	"frostburst_berry": {"name": "Frostburst Berry", "flavor": "boom", "region": 4},
	# Quần Đảo Lơ Lửng
	"cloud_honey": {"name": "Cloud Honey", "flavor": "sweet", "region": 5},
	"sunset_pepper": {"name": "Sunset Pepper", "flavor": "spicy", "region": 5},
	"breeze_apricot": {"name": "Breeze Apricot", "flavor": "sour", "region": 5},
	# Rừng Pháo Hoa (thêm sau, để cuối cho khỏi lệch thứ tự): chỉ Nấm Bào Tử rơi
	"spore_cap": {"name": "Spore Cap", "flavor": "umami", "region": 0},
}

## Loài quái (HordeManager kind) -> nguyên liệu riêng của nó. Loài không có ở đây thì roll theo vùng.
const KIND_DROP := {0: "blast_cherry", 1: "lightning_corn", 2: "dragon_chili", 3: "spore_cap"}

## Vùng -> [chính 50%, phụ 35%, hiếm 15%]. Bàn Tiệc Cuối (6) rơi đủ 18 loại.
const REGION_DROPS := [
	["blast_cherry", "dragon_chili", "lightning_corn"],
	["abyss_salt", "acid_lime", "volt_jelly"],
	["thunder_apple", "stormcap", "hail_candy"],
	["magma_chili", "blast_coal", "roast_marrow"],
	["frost_lime", "snow_sugar", "frostburst_berry"],
	["cloud_honey", "sunset_pepper", "breeze_apricot"],
]
const DROP_WEIGHTS := [0.5, 0.35, 0.15]

## Số ô của Nồi Làng
const POT_SLOTS := 4

## Công thức bí mật (id trùng MenuBookData.CHAPTERS[*].recipes). Thứ tự không quan trọng, được lặp.
## Chương đầu dùng nguyên liệu của chính vùng đó; chương sau cần thêm nguyên liệu vùng khác.
const RECIPES := {
	"cherry_tart": {"ings": ["blast_cherry", "blast_cherry", "dragon_chili"],
		"riddle": "Two red bombs, one dragon's breath."},
	"thunder_popcorn": {"ings": ["lightning_corn", "lightning_corn", "blast_cherry"],
		"riddle": "Corn that crackles twice, one bang to pop it."},
	"storm_stew": {"ings": ["blast_cherry", "lightning_corn", "dragon_chili"],
		"riddle": "One of every Grove gift, stirred into a storm."},
	"deep_sea_soup": {"ings": ["abyss_salt", "abyss_salt", "acid_lime"],
		"riddle": "Brine of the deep, twice. A squeeze of sour."},
	"tentacle_kebab": {"ings": ["abyss_salt", "volt_jelly", "dragon_chili"],
		"riddle": "Salt and sting from the sea, fire from the Grove."},
	"lullaby_tea": {"ings": ["acid_lime", "volt_jelly", "volt_jelly"],
		"riddle": "Two soft glows and a sour sip. Sleep comes."},
	"thunder_bread": {"ings": ["thunder_apple", "stormcap", "stormcap"],
		"riddle": "One storm fruit under two caps of cloud."},
	"thunder_smoothie": {"ings": ["thunder_apple", "thunder_apple", "hail_candy"],
		"riddle": "Blend the storm twice, sweeten it with hail."},
	"magnet_mochi": {"ings": ["hail_candy", "volt_jelly", "lightning_corn"],
		"riddle": "Sweet hail pulls every spark: one from the sea, one from the field."},
	"volcano_roast": {"ings": ["magma_chili", "roast_marrow", "roast_marrow"],
		"riddle": "Mountain fire over two bones."},
	"ember_skewers": {"ings": ["magma_chili", "blast_coal", "dragon_chili"],
		"riddle": "Two fires, old and young, and a coal that bangs."},
	"blazing_ginger_tea": {"ings": ["magma_chili", "hail_candy", "acid_lime"],
		"riddle": "Fire, hail and the sea's sour fruit in one cup."},
	"everfrost_gelato": {"ings": ["snow_sugar", "snow_sugar", "frost_lime"],
		"riddle": "Snow twice, ice once."},
	"frost_brulee": {"ings": ["snow_sugar", "frostburst_berry", "magma_chili"],
		"riddle": "Sugar of snow, a burst of frost, torched by the mountain."},
	"brine_pickles": {"ings": ["frost_lime", "acid_lime", "abyss_salt"],
		"riddle": "Two limes, one cold and one deep, in sea salt."},
	"cloud_tea": {"ings": ["cloud_honey", "breeze_apricot", "breeze_apricot"],
		"riddle": "Honey of clouds and two fruits of the wind."},
	"breeze_gelato": {"ings": ["breeze_apricot", "snow_sugar", "cloud_honey"],
		"riddle": "Wind fruit, snow and cloud, chilled together."},
	"stinger_honey": {"ings": ["cloud_honey", "cloud_honey", "sunset_pepper"],
		"riddle": "Honey stings when the sunset burns."},
	"thousand_flavor_feast": {"ings": ["blast_cherry", "abyss_salt", "thunder_apple", "magma_chili"],
		"riddle": "The first fire of every land: grove, deep, storm and mountain."},
}


static func flavor(id: String) -> String:
	return String(ING[id].flavor) if ING.has(id) else id


static func ing_name(id: String) -> String:
	return String(ING[id].name) if ING.has(id) else id.capitalize()


## Icon pixel riêng (assets/icons/px/ing_<id>.png); chưa vẽ thì dùng icon vị.
static func icon(id: String) -> Texture2D:
	var p := "res://assets/icons/px/ing_%s.png" % id
	if ResourceLoader.exists(p):
		return load(p)
	return Icons.flavor(flavor(id))


## Hình đồ rơi dưới đất (16px, assets/icons/px/drop_<id>.png); chưa vẽ thì dùng icon thường (sẽ thu nhỏ).
static func drop_icon(id: String) -> Texture2D:
	var p := "res://assets/icons/px/drop_%s.png" % id
	if ResourceLoader.exists(p):
		return load(p)
	return Icons.ui("star") if id == "star" else icon(id)


## Nguyên liệu riêng của loài vừa giết (không có thì roll theo vùng)
static func kind_drop(kind: int, region: int) -> String:
	return KIND_DROP.get(kind, roll(region))


## Một nguyên liệu ngẫu nhiên của vùng (theo tỉ lệ chính/phụ/hiếm). rare = chắc chắn vị hiếm (tinh anh).
static func roll(region: int, rare := false) -> String:
	if region < 0 or region >= REGION_DROPS.size():
		var all := ING.keys()
		return all[randi() % all.size()]
	var row: Array = REGION_DROPS[region]
	if rare:
		return row[2]
	var r := randf()
	for i in row.size():
		r -= DROP_WEIGHTS[i]
		if r <= 0.0:
			return row[i]
	return row[0]


## Công thức khớp đúng bộ nguyên liệu (không xét thứ tự), "" nếu không có.
static func match_recipe(items: Array) -> String:
	var a := items.duplicate()
	a.sort()
	for id in RECIPES:
		var b: Array = (RECIPES[id].ings as Array).duplicate()
		b.sort()
		if a == b:
			return id
	return ""


## Chấm từng ô so với một công thức (kiểu đoán chữ):
## 2 = có trong công thức · 1 = đúng vị nhưng sai loại · 0 = không có.
static func judge(items: Array, recipe_id: String) -> Array[int]:
	var left: Array = (RECIPES[recipe_id].ings as Array).duplicate()
	var out: Array[int] = []
	out.resize(items.size())
	for i in items.size():
		var k := left.find(items[i])
		if k >= 0:
			out[i] = 2
			left.remove_at(k)
	for i in items.size():
		if out[i] == 2:
			continue
		out[i] = 0
		for j in left.size():
			if flavor(left[j]) == flavor(items[i]):
				out[i] = 1
				left.remove_at(j)
				break
	return out


## Công thức đang "đoán": công thức chưa tìm của chương sớm nhất đã mở, giống bộ nguyên liệu nhất.
static func closest_open(items: Array) -> String:
	var best := ""
	var best_s := -1
	for id in RECIPES:
		if GameState.discovered.has(StringName(id)) or GameState.discovered.has(id):
			continue
		var s := 0
		for v in judge(items, id):
			s += v
		if s > best_s:
			best_s = s
			best = id
	return best
