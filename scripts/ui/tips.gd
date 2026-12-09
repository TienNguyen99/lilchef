class_name Tips
extends RefCounted
## Nội dung tooltip dùng chung: phẩm chất (rarity), tô màu theo loại sát thương, mô tả vũ khí / món ăn.

## Phẩm chất: tên + màu (viền tooltip, tên item)
const RARITY := [
	{"name": "Common", "color": Color(0.82, 0.8, 0.76)},
	{"name": "Rare", "color": Color(0.35, 0.65, 1.0)},
	{"name": "Epic", "color": Color(0.75, 0.45, 1.0)},
	{"name": "Legendary", "color": Color(1.0, 0.78, 0.25)},
]

## Màu theo loại hiệu ứng. Mỗi vế câu lấy màu của từ khoá đầu tiên tìm thấy.
const DMG_COLORS := [
	[["lightning", "zap", "shock", "arc", "chain", "bolt", "static", "charge"], Color(1.0, 0.88, 0.25)],
	[["blast", "explo", "bomb", "detonat", "boom"], Color(1.0, 0.42, 0.32)],
	[["burn", "fire", "ignite", "flame", "ember", "flambé", "flare"], Color(1.0, 0.6, 0.2)],
	[["slow", "brine", "sour", "freez", "frozen", "ice", "sleep"], Color(0.72, 1.0, 0.35)],
	[["heal", "heart", "sweet", "sugar", "honey", "shield"], Color(1.0, 0.56, 0.82)],
	[["crit"], Color(1.0, 0.82, 0.48)],
	[["speed", "radius", "range", "wide"], Color(0.6, 0.92, 0.85)],
	[["damage", "dmg", "combo"], Color(1.0, 0.92, 0.85)],
]

## Mô tả ngắn từng dụng cụ (chữ trong game)
const WEAPON_DESC := {
	"cleaver": "Fast 3-hit cuts. Builds Slice stacks on enemies.",
	"pan": "Heavy swings fill Heat; at full Heat the next swing is a fiery slam.",
	"shaker": "Charge and throw axes that burst where they land.",
	"spear": "Long thrusts that pierce a whole line of enemies.",
	"sushi": "Strike on the 0.5s beat for PERFECT x2.2 damage.",
	"ladle": "Wide sweeps leave war-cry zones: stand inside to run faster and heal.",
	"rolling_pin": "Hold to charge a smash, release to crush everything in front.",
	"whisk": "Hold to spin the chain weight; it pulls enemies in.",
	"blowtorch": "Hold to burn a cone; release on the beat for a perfect burst.",
	"pepper_mill": "Hold to throw: every 8 darts fire a spread volley.",
}

const BASE_HIT := 12.0


static func rarity_color(r: int) -> Color:
	return RARITY[clampi(r, 0, 3)].color


static func hex(c: Color) -> String:
	return c.to_html(false)


## Tô màu một câu mô tả: tách vế theo dấu phẩy / hai chấm, vế nào có từ khoá thì cả vế mang màu đó,
## con số in đậm.
static func colorize(text: String) -> String:
	var out := ""
	var parts := text.split(",")
	for pi in parts.size():
		var part: String = parts[pi]
		var low := part.to_lower()
		var col := Color(0.88, 0.86, 0.82)
		for e in DMG_COLORS:
			if (e[0] as Array).any(func(k): return low.contains(k)):
				col = e[1]
				break
		var re := RegEx.create_from_string("[+x×-]?\\d+(\\.\\d+)?%?")
		var bolded := re.sub(part, "[b]$0[/b]", true)
		out += "[color=#%s]%s[/color]" % [hex(col), bolded]
		if pi < parts.size() - 1:
			out += ","
	return out


## Phẩm chất vũ khí: gốc Common, nhánh Rare, hợp nhất Epic; +1 khi có trường phái (T2), +2 khi tinh thông (T3)
static func weapon_rarity(w: String) -> int:
	var r := 0
	if GameState.WEAPON_TREE.has(w):
		r = 2 if GameState.WEAPON_TREE[w].branch == "Fusion" else 1
	var si := GameState.style_of(w)
	if si >= 0:
		r += 2 if GameState.is_mastered(w, si) else 1
	return mini(r, 3)


## {title, rarity, body} cho tooltip vũ khí. held = đang cầm; build để tính sát thương thật.
static func weapon_tip(w: String, held: bool, build: RunBuild) -> Dictionary:
	var info: Dictionary = Player.WEAPON_INFO[w]
	var r := weapon_rarity(w)
	var si := GameState.style_of(w)
	var title: String = info.name
	var st: Dictionary = {}
	if si >= 0:
		st = GameState.STYLES[w][si]
		title = st.gear3 if GameState.is_mastered(w, si) else st.gear
	# Trên: điều người chơi cần ngay (sát thương, chí mạng, lối đánh). Sau "---": chi tiết, giữ Alt mới hiện.
	var lines: Array[String] = []
	var pw := build.stat("power") if build else 0.0
	var mult := 1.0 + pw / 100.0
	var natives: Array = []
	var hg := (Engine.get_main_loop() as SceneTree).get_first_node_in_group(&"horde_game")
	if hg and "NATIVES" in hg:
		natives = hg.NATIVES.get(w, [])
	for t in natives:
		var tech: Dictionary = ChainCook.TECH[t]
		var dmg: float = BASE_HIT * tech.dmg * mult * 1.25
		lines.append("%s %s  [b]%d[/b] dmg" % [tech.icon, tech.name, roundi(dmg)])
	var crit_b := build.stat("crit") if build else 0.0
	lines.append("Crit [b]%d%%[/b]  ·  crit hits [b]x2[/b]" % roundi(5.0 + crit_b))
	if not st.is_empty():
		var f: Dictionary = DishDB.FLAVORS[st.flavor]
		lines.append("[color=#ffffff]%s[/color]  %s" % [st.name, f.icon])
		lines.append("★ " + st.sig_desc)
	else:
		lines.append("No style yet: Forge Tool Tree")
	lines.append("---")
	var sub: String = "%s · %s" % [info.name, RARITY[r].name] if title != info.name else RARITY[r].name
	lines.append(sub + ("  ·  held" if held else ""))
	lines.append("[i]%s[/i]" % WEAPON_DESC.get(w, ""))
	lines.append("Damage = base x [b]%d%%[/b] power, native move [b]+25%%[/b]" % roundi(100.0 + pw))
	if build:
		for s in build.stat_sources("power"):
			lines.append("   %s  [b]%+d%%[/b] power" % [s[0], roundi(float(s[1]))])
	lines.append("Crit: [b]5%%[/b] base" + ("" if crit_b == 0.0 else ""))
	if build:
		for s in build.stat_sources("crit"):
			lines.append("   %s  [b]%+d%%[/b] crit" % [s[0], roundi(float(s[1]))])
	if not st.is_empty():
		lines.append(colorize(st.desc))
		if GameState.is_mastered(w, si):
			lines.append("★★ " + GameState.SIG3_DESC[st.sig])
		else:
			lines.append("★★ (Forge mastery) " + GameState.SIG3_DESC[st.sig])
		lines.append("Counts as 1 %s flavor while held" % DishDB.FLAVORS[st.flavor].name)
	return {"title": title, "icon": Icons.weapon(w), "rarity": r, "body": "\n".join(lines)}


## Tooltip món ăn trên khay: phẩm chất = hạng đĩa tốt nhất từng ăn
static func dish_tip(build: RunBuild, id: String) -> Dictionary:
	var d := DishDB.get_dish(id)
	var e: Dictionary = build.tray[id]
	var r := 0
	for i in DishDB.PLATES.size():
		if e.mult >= DishDB.PLATES[i].mult:
			r = i
	var lines: Array[String] = []
	var v := build.value(d)
	lines.append(colorize(DishDB.text(d, e.level, v)))
	if e.level < 2:
		var nv := RunBuild.scaled(d, float(d.lv[e.level + 1]), e.mult)
		lines.append("Next ★: " + colorize(DishDB.text(d, e.level + 1, nv)))
	lines.append("---")
	var head: String = d.course.capitalize()
	if d.get("flavor", "") != "":
		var f: Dictionary = DishDB.FLAVORS[d.flavor]
		head += "  ·  %s %s" % [f.icon, f.name]
	lines.append(head)
	lines.append("%s · %s · %s" % [RARITY[r].name, DishDB.PLATES[r].name, DishDB.LEVEL_NAMES[e.level]])
	lines.append("Level up: [b]70%[/b] a tray dish gains ★, else a new dish")
	return {"title": d.name, "icon": Icons.dish(id), "rarity": r, "body": "\n".join(lines)}


## Tooltip một món fusion trên Bánh Xe Vị
static func fusion_tip(build: RunBuild, id: String) -> Dictionary:
	var f := DishDB.fusion(id)
	var fc := build.flavor_counts() if build else {}
	var n: int = build.fusions().get(id, 0) if build else 0
	var fa: Dictionary = DishDB.FLAVORS[f.a]
	var fb: Dictionary = DishDB.FLAVORS[f.b]
	var need := 2 if f.clash else 1
	var lines: Array[String] = []
	lines.append("[color=#%s]%s %s[/color] + [color=#%s]%s %s[/color]  %s" % [hex(fa.color), fa.icon, fa.name,
			hex(fb.color), fb.icon, fb.name, "[color=#ff8a6a]Clash pairing[/color]" if f.clash else "[color=#a0d0ff]Neighbor pairing[/color]"])
	lines.append("Sources: %d / %d  (need %d each)" % [fc.get(f.a, 0), fc.get(f.b, 0), need])
	lines.append("")
	if n > 0:
		lines.append("[b]Strength %d[/b]  %s" % [n, colorize(RunBuild.fusion_text(id, n))])
		lines.append("[color=#8a8070]Next: %s[/color]" % colorize(RunBuild.fusion_text(id, n + 1)))
	else:
		lines.append("[color=#777777]%s[/color]" % RunBuild.fusion_text(id, 1))
	lines.append("[color=#8a8070]Sources: tray appetizers + held tool style[/color]")
	return {"title": "%s %s" % [f.icon, f.name], "rarity": clampi(n + (1 if f.clash and n > 0 else 0), 0, 3), "body": "
".join(lines)}


## Tooltip Át Vị
static func dominant_tip(flavor: String) -> Dictionary:
	var d: Dictionary = DishDB.DOMINANT[flavor]
	var f: Dictionary = DishDB.FLAVORS[flavor]
	var body := "[color=#%s]%s %s overpowers every other flavor[/color]

%s
[color=#ff6a6a]Drawback: %s[/color]

[color=#8a8070]Needs 3+ sources and more than double any other flavor[/color]" % [
			hex(f.color), f.icon, f.name, colorize(d.good), d.bad]
	return {"title": "%s" % d.name, "rarity": 3, "body": body}


## Tooltip nguyên liệu trong túi: phẩm chất theo độ nguy hiểm khi sơ chế
static func ingredient_tip(data: IngredientData, count: int) -> Dictionary:
	var r := clampi(data.danger_level - 2, 0, 3)
	var lines: Array[String] = []
	lines.append("[color=#%s]%s ingredient · Danger %s[/color]" % [hex(rarity_color(r)), RARITY[r].name,
			"[color=#ff6a4a]%s[/color][color=#444444]%s[/color]" % ["●".repeat(data.danger_level), "●".repeat(5 - data.danger_level)]])
	lines.append("[color=#c8bfb0][i]%s[/i][/color]" % data.description)
	lines.append("")
	lines.append(colorize("Prep: %s, %d hit%s needed" % [data.prep_name, data.prep_hits, "s" if data.prep_hits > 1 else ""]))
	if data.prep_hint != "":
		lines.append("[color=#bbaa88]%s[/color]" % data.prep_hint)
	lines.append(colorize("Failing the prep: %s" % String(data.fail_effect).replace("_", " ")))
	lines.append("You carry [b][color=#ffffff]%d[/color][/b]" % count)
	return {"title": data.display_name, "icon": data.icon, "rarity": r, "body": "\n".join(lines)}
