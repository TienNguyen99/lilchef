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
	"cleaver": "Fast 3-hit chops. Builds Slice stacks on enemies.",
	"pan": "Heavy swings fill Heat; at full Heat the next step is a fiery slam.",
	"shaker": "Shake and throw bottles that burst where they land.",
	"spear": "Long thrusts that pierce a whole line of enemies.",
	"sushi": "Strike on the 0.5s beat for PERFECT x2.2 damage.",
	"ladle": "Scoop broth puddles: stand inside to run faster and heal.",
	"rolling_pin": "Hold to grow a dough wheel, release to roll it through enemies.",
	"whisk": "Hold to spin a whirlpool that pulls enemies in.",
	"blowtorch": "Hold to roast a cone; release on the beat for a perfect burst.",
	"pepper_mill": "Hold to grind: every 8 peppercorns fire a spicy volley.",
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
	var lines: Array[String] = []
	var sub: String = "%s · %s" % [info.name, RARITY[r].name] if title != info.name else RARITY[r].name
	lines.append("[color=#%s]%s[/color]%s" % [hex(rarity_color(r)), sub,
			"   [color=#ffffff][HELD][/color]" if held else ""])
	lines.append("[color=#c8bfb0][i]%s[/i][/color]" % WEAPON_DESC.get(w, ""))
	# sát thương mỗi bước nấu theo kỹ thuật sở trường (đã cộng % sức mạnh của build)
	var pw := build.stat("power") if build else 0.0
	var mult := 1.0 + pw / 100.0
	var natives: Array = []
	var hg := (Engine.get_main_loop() as SceneTree).get_first_node_in_group(&"horde_game")
	if hg and "NATIVES" in hg:
		natives = hg.NATIVES.get(w, [])
	lines.append("")
	for t in natives:
		var tech: Dictionary = ChainCook.TECH[t]
		var dmg: float = BASE_HIT * tech.dmg * mult * 1.25
		lines.append("%s %s  [b][color=#ffffff]%d[/color][/b] dmg  [color=#9a9080](native ★ +25%%)[/color]" % [
				tech.icon, tech.name, roundi(dmg)])
	var crit := 5.0 + (build.stat("crit") if build else 0.0)
	lines.append(colorize("Crit chance %d%%, crits deal x2 damage" % roundi(crit)))
	if not st.is_empty():
		var f: Dictionary = DishDB.FLAVORS[st.flavor]
		lines.append("")
		lines.append("[b][color=#%s]%s style[/color][/b]  %s %s" % [hex(f.color), st.name, f.icon, f.name])
		lines.append(colorize(st.desc))
		lines.append("[color=#ffd27a]★ %s[/color]" % st.sig_desc)
		if GameState.is_mastered(w, si):
			lines.append("[color=#ffd27a]★★ %s[/color]" % GameState.SIG3_DESC[st.sig])
		else:
			lines.append("[color=#8a8070]★★ Master at the Forge: %s[/color]" % GameState.SIG3_DESC[st.sig])
		lines.append("[color=#bbaa88]Counts as 1 %s flavor source while held[/color]" % f.name)
	else:
		lines.append("[color=#8a8070]No style yet: pick one in the Forge Tool Tree[/color]")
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
	lines.append("[color=#%s]%s · %s · %s[/color]" % [hex(rarity_color(r)), RARITY[r].name,
			DishDB.PLATES[r].name, DishDB.LEVEL_NAMES[e.level]])
	var head: String = d.course.capitalize()
	if d.get("flavor", "") != "":
		var f: Dictionary = DishDB.FLAVORS[d.flavor]
		head += "  [color=#%s]%s %s[/color]" % [hex(f.color), f.icon, f.name]
	lines.append(head)
	var v := build.value(d)
	lines.append(colorize(DishDB.text(d, e.level, v)))
	if e.level < 2:
		var nv := RunBuild.scaled(d, float(d.lv[e.level + 1]), e.mult)
		lines.append("[color=#8a8070]Next (%s): %s[/color]" % [DishDB.LEVEL_NAMES[e.level + 1],
				colorize(DishDB.text(d, e.level + 1, nv))])
	if d.course == "appetizer":
		lines.append("[color=#bbaa88]Garnish a Cooking step: x2 on that step only[/color]"
				if not d.stat in RunBuild.ALWAYS_ON else "[color=#bbaa88]Always on, even when garnished[/color]")
	return {"title": d.name, "icon": Icons.dish(id), "rarity": r, "body": "\n".join(lines)}


## Hiệu ứng thêm khi một bước nấu mang vị (khớp _tech_hit trong horde_test)
const FLAVOR_STEP := {
	"boom": "+35% blast chance on kills",
	"shock": "Zaps 2 extra enemies with lightning",
	"spicy": "Ignites enemies, +10 burn dmg/s",
	"sour": "Slows enemies by 40%",
	"umami": "+30% damage",
	"sweet": "Counts toward Sweet dish combos",
}
## Luật của từng nhóm kỹ thuật (khớp ChainCook.next_step)
const CAT_RULE := {
	"prep": "Prep first: the next Cook step deals x1.5",
	"cook": "Cook after Prep for x1.5, without Prep only x0.7",
	"season": "Season after Cook doubles all flavors so far, too early x0.7",
	"plate": "Plate last to serve the dish, anywhere else x0.7",
}
const CAT_COLOR := {"prep": Color(0.6, 0.85, 1.0), "cook": Color(1.0, 0.55, 0.3),
	"season": Color(0.9, 0.9, 0.5), "plate": Color(1.0, 0.82, 0.3)}


static func _build() -> RunBuild:
	var hg := (Engine.get_main_loop() as SceneTree).get_first_node_in_group(&"horde_game")
	return hg.get(&"build") if hg else null


## Tooltip một bước Chuỗi Nấu. perf = dụng cụ sẽ ra tay, native = đòn sở trường của nó.
static func chain_step_tip(i: int, step: Dictionary, perf: String, native: bool, total: int) -> Dictionary:
	var t: Dictionary = ChainCook.TECH[step.tech]
	var b := _build()
	var pw := b.stat("power") if b else 0.0
	var dmg: float = BASE_HIT * t.dmg * (1.0 + pw / 100.0) * (1.25 if native else 1.0)
	var cc: Color = CAT_COLOR[t.cat]
	var lines: Array[String] = []
	lines.append("[color=#%s]Step %d/%d · %s[/color]" % [hex(cc), i + 1, total, ChainCook.CAT_NAMES[t.cat]])
	lines.append("[color=#c8bfb0][i]%s[/i][/color]" % t.desc)
	lines.append("")
	lines.append("Base hit  [b][color=#ffffff]%d[/color][/b] dmg%s" % [roundi(dmg),
			"  [color=#ffd27a](native ★ +25%)[/color]" if native else ""])
	if perf != "":
		lines.append("Performed by [color=#ffffff]%s[/color]" % Player.WEAPON_INFO[perf].name)
	lines.append(colorize(CAT_RULE[t.cat]))
	if step.flavor != "":
		var f: Dictionary = DishDB.FLAVORS[step.flavor]
		lines.append("")
		lines.append("[b][color=#%s]%s %s ingredient[/color][/b]" % [hex(f.color), f.icon, f.name])
		lines.append(colorize(FLAVOR_STEP.get(step.flavor, "")))
	var g: Dictionary = b.garnish_at(i) if b else {}
	lines.append("")
	if g.is_empty():
		var want: Array[String] = []
		for fl in DishDB.AFFINITY:
			if DishDB.AFFINITY[fl] == t.cat:
				var ff: Dictionary = DishDB.FLAVORS[fl]
				want.append("[color=#%s]%s %s[/color]" % [hex(ff.color), ff.icon, ff.name])
		lines.append("[color=#8a8070]No dish attached. Affinity: %s[/color]" % ", ".join(want))
	else:
		var gd: Dictionary = g.dish
		var gf: Dictionary = DishDB.FLAVORS[gd.flavor]
		lines.append("[b]Attached: %s %s[/b]  [color=#%s]%s %s[/color]" % [Icons.bb(Icons.dish(gd.id), 16), gd.name, hex(gf.color), gf.icon, gf.name])
		lines.append(colorize(garnish_text(gd, g.v)) + "  [color=#8a8070](on this step)[/color]")
		lines.append("[color=#ffd27a]✦ Affinity with %s: x1.5[/color]" % ChainCook.CAT_NAMES[t.cat] if g.aff
				else "[color=#8a8070]No affinity (%s fits %s)[/color]" % [gf.name, ChainCook.CAT_NAMES[DishDB.AFFINITY[gd.flavor]]])
		if g.seasoned:
			lines.append("[color=#e6e680]🧂 Seasoned later: counts as 2 %s sources[/color]" % gf.name)
	lines.append("")
	lines.append("[color=#8a8070]Tab: edit chain · each step must land within the gap timer[/color]")
	return {"title": "%s %s" % [t.icon, t.name], "rarity": 1 if native else 0, "body": "\n".join(lines)}


## Hiệu ứng của món khi gắn vào bước (giá trị đã nhân x2 / ái lực)
static func garnish_text(d: Dictionary, v: float) -> String:
	match String(d.stat):
		"fire_trail": return "Leaves a fire patch (%d burn dmg/s)" % roundi(v)
		"heal_every": return "Each hit adds %d kills toward healing" % roundi(v)
		"shock_chain": return d.desc % roundi(v)
	return d.desc % roundi(v)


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
	lines.append("[color=#8a8070]Sources: tray appetizers, held tool style, attached dishes (x2 before Season)[/color]")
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
	return {"title": "👑 %s" % d.name, "rarity": 3, "body": body}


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
