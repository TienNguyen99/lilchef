extends Node
## Trạng thái toàn cục: máu, túi nguyên liệu, thực đơn đã tìm, buff món ăn, phím điều khiển.

signal inventory_changed
signal hp_changed(hp: int, max_hp: int)
signal recipe_discovered(recipe: RecipeData)
signal buffs_changed
signal toast(text: String, color: Color)
## Thông báo gọn: vài icon pixel + vài ký tự (★, +3...) thay cho cả câu chữ
signal icon_toast(icons: Array, text: String, color: Color)
signal loot_got(icon: Texture2D, name: String, n: int, color: Color)
signal player_hurt
## Hoàn thành nhiệm vụ (thưởng đã cộng): QuestToast chạy animation nhận thưởng
signal quest_done(quest: Dictionary)

const INGREDIENT_PATHS := [
	"res://data/ingredients/blast_cherry.tres",
	"res://data/ingredients/lightning_corn.tres",
	"res://data/ingredients/stone_frog.tres",
	"res://data/ingredients/thunder_wing.tres",
	"res://data/ingredients/ember_feather.tres",
]
const RECIPE_PATHS := [
	"res://data/recipes/cherry_tart.tres",
	"res://data/recipes/thunder_popcorn.tres",
	"res://data/recipes/storm_stew.tres",
]
## Thực đơn của những vùng đất chưa mở — để sổ thực đơn có cảm giác "cả thế giới".
const LOCKED_MENUS := [
	["Singing Cloud Soup", "Floating Isles"],
	["Forgefire Roast", "Forge Mountain"],
	["Everfrost Gelato", "White Tundra"],
	["Deep Sea Dragon Noodles", "Coral Abyss"],
]

var ingredients: Dictionary = {}   # id -> IngredientData
var recipes: Array[RecipeData] = []
var inventory: Dictionary = {}     # id -> số lượng
var discovered: Dictionary = {}    # recipe id -> true
var buffs: Dictionary = {}         # buff id -> giây còn lại
var max_hp := 8
var hp := 8
var wave := 0
## Đang chơi qua mạng (scene thử nghiệm đàn quái)
var net_mode := false

## --- Tiến trình vĩnh viễn (Làng Đầu Bếp), lưu vào máy
const SAVE_PATH := "user://lilchef_save.json"
## --test-save: kiểm thử dùng file riêng, không đụng save thật (bắt đầu từ save trống)
var save_path := "user://lilchef_test_save.json" if "--test-save" in OS.get_cmdline_user_args() else SAVE_PATH
## Mỗi nhân vật (cuốn menu) có bộ dụng cụ sở trường riêng (MenuBookData.CHAR_WEAPONS); dụng cụ đầu tiên
## của mỗi người có sẵn, còn lại rèn ở Lò Rèn.
const BASE_WEAPONS := ["cleaver", "pan", "whisk", "shaker"]
## Cây Lò Rèn: mỗi cấp Lò Rèn = 1 điểm rèn. Dụng cụ con cần dụng cụ cha (cùng nhân vật).
## requires: mỗi nhóm cần có ít nhất 1 dụng cụ trong nhóm · sibling: nhánh anh em (mở sau tốn x2)
## kế thừa 1 kỹ thuật nấu của cha. Vị trí ô trên cây nằm trong scenes/ui/forge_tree.tscn.
const WEAPON_TREE := {
	"spear": {"requires": [["cleaver"]], "sibling": "sushi", "branch": "Pierce", "cost": 1},
	"sushi": {"requires": [["cleaver"]], "sibling": "spear", "branch": "Precision", "cost": 1},
	"ladle": {"requires": [["pan"]], "sibling": "", "branch": "Stew", "cost": 1},
	"rolling_pin": {"requires": [["whisk"]], "sibling": "blowtorch", "branch": "Dough", "cost": 1},
	"blowtorch": {"requires": [["whisk"]], "sibling": "rolling_pin", "branch": "Brûlée", "cost": 1},
	"pepper_mill": {"requires": [["shaker"]], "sibling": "", "branch": "Spice", "cost": 1},
}
## Trường phái của từng dụng cụ (chọn ở Cây Lò Rèn, tốn 1 điểm rèn, đổi lại miễn phí).
## Khi đang cầm dụng cụ: cộng chỉ số + tính như 1 món Khai Vị mang vị đó (góp vào cộng hưởng vị).
const STYLES := {
	"cleaver": [
		{"name": "Butcher", "flavor": "boom", "desc": "Heavy chops: +20% blast chance, +30% blast damage",
			"gear": "Ember Dao", "gear3": "Volcano Dao", "sig": "crit_blast", "sig_desc": "Crits detonate a blast in front",
			"stats": {"boom_chance": 20, "boom_power": 30}},
		{"name": "Julienne", "flavor": "shock", "desc": "Wide cuts: hits zap +1 enemy, +15% slash radius",
			"gear": "Thunder Cleaver", "gear3": "Storm Dao", "sig": "kill_zap", "sig_desc": "Kills arc lightning to a nearby enemy",
			"stats": {"shock_chain": 1, "radius": 15}}],
	"pan": [
		{"name": "Iron Wall", "flavor": "umami", "desc": "+12% crit, +10% damage",
			"gear": "Iron Greatsword", "gear3": "Gravity Greatsword", "sig": "umami_stack", "sig_desc": "Nonstop swings stack +3% dmg (max +30%)",
			"stats": {"crit": 12, "power": 10}},
		{"name": "Wok Hei", "flavor": "spicy", "desc": "Hits ignite for +8 dmg/s",
			"gear": "Firework Greatsword", "gear3": "Supernova Greatsword", "sig": "kill_burn", "sig_desc": "Kills spread fire to nearby enemies",
			"stats": {"burn_dps": 8}}],
	"shaker": [
		{"name": "Salt Storm", "flavor": "sour", "desc": "Hits slow enemies by 25%",
			"gear": "Frost Axe", "gear3": "Glacier Axe", "sig": "kill_brine", "sig_desc": "Kills splash brine that slows the crowd",
			"stats": {"slow_on_hit": 25}},
		{"name": "Sugar Rush", "flavor": "sweet", "desc": "Heal 1 heart every 60 kills, +10% move speed",
			"gear": "Sugar Axe", "gear3": "Comet Axe", "sig": "sweet_wave", "sig_desc": "Each heal tick bursts a sugar shockwave",
			"stats": {"heal_every": 60, "speed": 10}}],
	"spear": [
		{"name": "Kebab", "flavor": "umami", "desc": "+15% crit, +5% damage",
			"gear": "Harpoon Spear", "gear3": "Leviathan Spear", "sig": "umami_stack", "sig_desc": "Nonstop swings stack +3% dmg (max +30%)",
			"stats": {"crit": 15, "power": 5}},
		{"name": "Torch Skewer", "flavor": "spicy", "desc": "+6 burn dmg/s, dodging leaves fire (10 dmg)",
			"gear": "Dragon Spear", "gear3": "Phoenix Spear", "sig": "kill_burn", "sig_desc": "Kills spread fire to nearby enemies",
			"stats": {"burn_dps": 6, "fire_trail": 10}}],
	"sushi": [
		{"name": "Omakase", "flavor": "umami", "desc": "+20% damage",
			"gear": "Abyss Katana", "gear3": "Masamune", "sig": "umami_stack", "sig_desc": "Nonstop swings stack +3% dmg (max +30%)",
			"stats": {"power": 20}},
		{"name": "Flash Cut", "flavor": "shock", "desc": "Hits zap +1 enemy, +40% lightning damage",
			"gear": "Moonlight Katana", "gear3": "Eclipse Katana", "sig": "kill_zap", "sig_desc": "Kills arc lightning to a nearby enemy",
			"stats": {"shock_chain": 1, "shock_power": 40}}],
	"blowtorch": [
		{"name": "Crème Brûlée", "flavor": "sweet", "desc": "Hits slow 20%, heal 1 heart every 70 kills",
			"gear": "Amber Lance", "gear3": "Sun Lance", "sig": "sweet_wave", "sig_desc": "Each heal tick bursts a sugar shockwave",
			"stats": {"slow_on_hit": 20, "heal_every": 70}},
		{"name": "Inferno", "flavor": "boom", "desc": "+15% blast chance, +5 burn dmg/s",
			"gear": "Napalm Lance", "gear3": "Sunfire Lance", "sig": "crit_blast", "sig_desc": "Crits detonate a blast in front",
			"stats": {"boom_chance": 15, "burn_dps": 5}}],
	"ladle": [
		{"name": "Bone Broth", "flavor": "sweet", "desc": "Heal 1 heart every 50 kills",
			"gear": "Honey Guan Dao", "gear3": "Royal Guan Dao", "sig": "sweet_wave", "sig_desc": "Each heal tick bursts a sugar shockwave",
			"stats": {"heal_every": 50}},
		{"name": "Acid Stock", "flavor": "sour", "desc": "Hits slow 30%, +5% damage",
			"gear": "Dream Guan Dao", "gear3": "Nightmare Guan Dao", "sig": "kill_brine", "sig_desc": "Kills splash brine that slows the crowd",
			"stats": {"slow_on_hit": 30, "power": 5}}],
	"pepper_mill": [
		{"name": "Ghost Pepper", "flavor": "spicy", "desc": "Hits ignite for +10 dmg/s",
			"gear": "Reaper Darts", "gear3": "Inferno Darts", "sig": "kill_burn", "sig_desc": "Kills spread fire to nearby enemies",
			"stats": {"burn_dps": 10}},
		{"name": "Lemon Pepper", "flavor": "sour", "desc": "Hits slow 20%, +10% radius",
			"gear": "Citrus Darts", "gear3": "Cyclone Darts", "sig": "kill_brine", "sig_desc": "Kills splash brine that slows the crowd",
			"stats": {"slow_on_hit": 20, "radius": 10}}],
	"whisk": [
		{"name": "Meringue", "flavor": "sweet", "desc": "Heal 1 heart every 60 kills, +15% radius",
			"gear": "Cloud Meteor", "gear3": "Frost Meteor", "sig": "sweet_wave", "sig_desc": "Each heal tick bursts a sugar shockwave",
			"stats": {"heal_every": 60, "radius": 15}}, 
		{"name": "Charged Whip", "flavor": "shock", "desc": "Hits zap +2 enemies",
			"gear": "Volt Meteor", "gear3": "Tesla Meteor", "sig": "kill_zap", "sig_desc": "Kills arc lightning to a nearby enemy",
			"stats": {"shock_chain": 2}}],
	"rolling_pin": [
		{"name": "Bowling", "flavor": "boom", "desc": "+20% blast chance, +40% blast damage",
			"gear": "Strike Hammer", "gear3": "Titan Hammer", "sig": "crit_blast", "sig_desc": "Crits detonate a blast in front",
			"stats": {"boom_chance": 20, "boom_power": 40}},
		{"name": "Dough Wall", "flavor": "umami", "desc": "+10% crit, +15% damage",
			"gear": "Marble Hammer", "gear3": "Fortress Hammer", "sig": "umami_stack", "sig_desc": "Nonstop swings stack +3% dmg (max +30%)",
			"stats": {"crit": 10, "power": 15}}],
}
var meta := {"coins": 150, "buildings": {}, "loadout": ["cleaver", "pan"], "runs": 0, "best_rooms": 0,
		"forged": [], "styles": {}, "seeds": {}, "produce": {}, "garden": [], "bento": [], "qstat": {}, "quests_done": [],
		"larder": {}, "pot_log": [], "hints": {}}
## Đang trong một lượt thám hiểm (tầng nhiều phòng)
var run_active := false
## Thực Đơn đầu chuyến: 5 món sắp ở làng (MenuUI.open_edit)
var menu_start: Array = []


## Kho món sắp được ở làng: 6 món cơ bản + món nhặt ở lửa trại (meta "menu_dishes", lưu lâu dài)
func menu_pantry() -> Array:
	var out: Array = ChefMenu.STARTERS.duplicate()
	for id in meta.get("menu_dishes", []):
		if not out.has(id):
			out.append(id)
	return out


func add_menu_dish(id: String) -> void:
	if not meta.has("menu_dishes"):
		meta["menu_dishes"] = []
	if not menu_pantry().has(id):
		meta["menu_dishes"].append(id)
		save_meta()
var run_coins := 0


const SEASONS := ["spring", "summer", "autumn", "winter"]


## Mùa của làng (lều, cây, đom đóm...): sang mùa mới sau mỗi chuyến săn
func season() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--season="):
			return a.substr(9)
	if str(meta.get("season", "")) in SEASONS:
		return str(meta.season)   # chỉnh tay trong Settings (World)
	if "--test-save" in OS.get_cmdline_user_args():
		return "summer"   # save thử: mùa hè (rừng xanh); --season=... để xem mùa khác
	return SEASONS[int(meta.get("runs", 0)) % SEASONS.size()]


func set_season(s: String) -> void:
	meta.season = s
	save_meta()


# ------------------------------------------------------------------ Thời tiết (mùa + giờ)
## Nhiệt độ theo mùa, ấm nhất 14h, lạnh nhất 4h. Cây và thú cần đúng điều kiện mới lớn / sống khoẻ.
const SEASON_TEMP := {"spring": 17.0, "summer": 29.0, "autumn": 14.0, "winter": -2.0}


func hour() -> float:
	return (DayNight.clock if DayNight.clock >= 0.0 else 0.38) * 24.0


func is_day() -> bool:
	var t := hour() / 24.0
	return t > DayNight.SUNRISE and t < DayNight.SUNSET


func temperature() -> float:
	return float(SEASON_TEMP.get(season(), 17.0)) + 6.0 * cos((hour() - 14.0) / 24.0 * TAU)


## "cold" < 8°C ≤ "mild" < 26°C ≤ "hot"
func climate() -> String:
	var c := temperature()
	return "cold" if c < 8.0 else ("hot" if c >= 26.0 else "mild")


## Điều kiện mọc theo vị hạt: mùa, giờ (day/night), khí hậu. Thiếu khoá = không đòi.
const GROW := {
	"boom": {"seasons": ["spring", "summer"]},
	"spicy": {"climate": ["hot"]},
	"shock": {"seasons": ["summer"], "time": "day"},
	"sweet": {"climate": ["mild", "hot"]},
	"umami": {"time": "night", "climate": ["cold", "mild"]},
}


## "" nếu cây vị f lớn được lúc này, không thì lý do ngắn ("Needs Summer")
func grow_block(f: String) -> String:
	var r: Dictionary = GROW.get(f, {})
	if r.has("seasons") and not season() in r.seasons:
		return "Needs " + " / ".join((r.seasons as Array).map(func(x): return str(x).capitalize()))
	if r.has("time") and (r.time == "day") != is_day():
		return "Needs " + str(r.time).capitalize()
	if r.has("climate") and not climate() in r.climate:
		return "Too " + climate().capitalize()
	return ""


func _ready() -> void:
	_setup_input()
	load_meta()
	for p in INGREDIENT_PATHS:
		var d: IngredientData = load(p)
		ingredients[d.id] = d
	for p in RECIPE_PATHS:
		recipes.append(load(p))
	_maybe_capture()
	add_child(QuestToast.new())
	# bảng Chỉ Số nhân vật (phím I) dùng chung mọi màn
	add_child(load("res://scenes/ui/stats_panel.tscn").instantiate())


## Kiểm thử chơi dài: --shots=D:/s_%03d.png,15,20 chụp mỗi 15 giây, 20 tấm rồi thoát (in cảnh đang chạy)
func _shots(spec: String) -> void:
	var parts := spec.split(",")
	var path := parts[0]
	var every := float(parts[1]) if parts.size() > 1 else 15.0
	var count := int(parts[2]) if parts.size() > 2 else 20
	if parts.size() > 3:   # phần 4: chờ bao lâu rồi mới bắt đầu chụp
		await get_tree().create_timer(float(parts[3]), true, false, true).timeout
	for k in count:
		await get_tree().create_timer(every, true, false, true).timeout
		var sc := get_tree().current_scene
		print("SHOT %d t=%ds scene=%s" % [k, int((k + 1) * every), sc.scene_file_path if sc else "?"])
		get_viewport().get_texture().get_image().save_png(path % k)
	get_tree().quit()


## Kiểm thử: chạy với  -- --capture=D:/shot.png --capture-delay=5 [--demo]
## để tự chụp màn hình rồi thoát. --demo cho người chơi tự đi + chém.
func _maybe_capture() -> void:
	var path := ""
	var delay := 5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			path = a.trim_prefix("--capture=")
		elif a.begins_with("--capture-delay="):
			delay = a.trim_prefix("--capture-delay=").to_float()
		elif a == "--demo":
			_demo()
		elif a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))
		elif a.begins_with("--open-book="):
			_test_book(int(a.get_slice("=", 1)))
		elif a.begins_with("--book-found="):
			# kiểm thử: coi như đã tìm N trang đầu (chỉ trong bộ nhớ, không lưu)
			var n := int(a.get_slice("=", 1))
			for c in MenuBookData.CHAPTERS:
				for r in c.recipes:
					if n > 0:
						discovered[StringName(r.id)] = true
						n -= 1
		elif a.begins_with("--menu-role="):
			meta["menu_role"] = a.get_slice("=", 1)
		elif a.begins_with("--risky-on="):
			meta["risky_on"] = Array(a.get_slice("=", 1).split(","))
		elif a.begins_with("--demo-walk="):
			_demo_walk(a.get_slice("=", 1))
		elif a == "--demo-chain":
			_demo_chain()
		elif a == "--demo-hold":
			_demo_hold()
		elif a == "--demo-weapons":
			_demo_weapons()
		elif a == "--demo-alt":
			_demo_alt()
		elif a == "--quit-after":
			pass
		elif a == "--press-tab":
			# thử phím Tab (sổ công thức / sửa chuỗi) sau 3 giây
			get_tree().create_timer(3.0).timeout.connect(func():
				var ev := InputEventAction.new()
				ev.action = &"recipe_book"
				ev.pressed = true
				Input.parse_input_event(ev)
				await get_tree().process_frame
				await get_tree().process_frame
				ev = ev.duplicate()
				ev.pressed = false
				Input.parse_input_event(ev))
		elif a.begins_with("--style="):
			# thử trường phái không cần mở ở Lò Rèn (không lưu): --style=cleaver:0
			var sp := a.trim_prefix("--style=").split(":")
			meta.styles[sp[0]] = int(sp[1])
			if sp.size() > 2:   # --style=pan:1:m  = đã tinh thông
				meta["mastery"] = {"%s:%s" % [sp[0], sp[1]]: true}
		elif a == "--give":
			add_item(&"blast_cherry", 2)
			add_item(&"lightning_corn", 2)
		elif a == "--cook":
			get_tree().create_timer(2.0).timeout.connect(func():
				get_tree().call_group(&"cooking_ui", &"open", true))
	if path == "":
		return
	# --capture-times=10,14,18 : chụp nhiều ảnh trong một lần chạy (path_10.png, path_14.png...)
	var times: Array[float] = [delay]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture-times="):
			times.clear()
			for t in a.trim_prefix("--capture-times=").split(","):
				times.append(t.to_float())
	# đếm bằng đồng hồ thật theo từng khung hình (timer có lúc không chạy khi đổi cảnh vào sân boss)
	var t0 := Time.get_ticks_msec()
	for t in times:
		while Time.get_ticks_msec() - t0 < int(t * 1000.0):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var out := path if times.size() == 1 else path.get_basename() + "_%d.%s" % [int(t), path.get_extension()]
		get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()


## Thử Chuỗi Nấu: chém đều tay, thỉnh thoảng bước một chút để xoay hướng.
func _demo_chain() -> void:
	await get_tree().create_timer(2.0).timeout
	var dirs := [&"move_right", &"move_down", &"move_left", &"move_up"]
	var n := 0
	while _in_dungeon():
		Input.action_press(&"attack")
		await get_tree().create_timer(0.08).timeout
		Input.action_release(&"attack")
		await get_tree().create_timer(0.3).timeout
		n += 1
		if n % 6 == 0:
			var d: StringName = dirs[(n / 6) % 4]
			Input.action_press(d)
			await get_tree().create_timer(0.25).timeout
			Input.action_release(d)


## Thử giữ nút chém: giữ "attack" suốt, thỉnh thoảng đổi hướng đi.
func _demo_hold() -> void:
	await get_tree().create_timer(1.5).timeout
	Input.action_press(&"attack")
	var dirs := [&"move_right", &"move_down", &"move_left", &"move_up"]
	var n := 0
	while _in_dungeon():
		var d: StringName = dirs[n % 4]
		Input.action_press(d)
		await get_tree().create_timer(0.7).timeout
		Input.action_release(d)
		await get_tree().create_timer(0.8).timeout
		n += 1


## Thử Bình Lắc + Chảo Gang: lắc mức 3, ném, đổi sang chảo, lao vào vũng rượu đập chảo, đổi lại.
func _demo_weapons() -> void:
	await get_tree().create_timer(1.5).timeout
	var dirs := [&"move_right", &"move_left", &"move_down", &"move_up"]
	var n := 0
	while _in_dungeon():
		var d: StringName = dirs[n % 4]
		Input.action_press(d)
		await get_tree().create_timer(0.12).timeout
		Input.action_release(d)
		Input.action_press(&"attack")            # lắc bình
		await get_tree().create_timer(0.9).timeout
		Input.action_release(&"attack")          # ném chai mức 3
		await get_tree().create_timer(0.7).timeout
		Input.action_press(&"swap_weapon")       # đổi sang Chảo Gang
		await get_tree().create_timer(0.05).timeout
		Input.action_release(&"swap_weapon")
		Input.action_press(d)                    # lao về phía vũng rượu
		await get_tree().create_timer(0.75).timeout
		Input.action_release(d)
		Input.action_press(&"attack")            # đập chảo
		await get_tree().create_timer(1.2).timeout
		Input.action_release(&"attack")
		Input.action_press(&"swap_weapon")       # đổi lại Bình Lắc
		await get_tree().create_timer(0.05).timeout
		Input.action_release(&"swap_weapon")
		await get_tree().create_timer(0.3).timeout
		n += 1


## Thử 4 dụng cụ mới: giữ chém, cứ 1.2 giây bấm nút phụ (Shift), đổi hướng; 5 vòng thì đổi tay (Q).
func _demo_alt() -> void:
	await get_tree().create_timer(1.5).timeout
	var dirs := [&"move_right", &"move_down", &"move_left", &"move_up"]
	var n := 0
	while _in_dungeon():
		Input.action_press(&"attack")
		var d: StringName = dirs[n % 4]
		Input.action_press(d)
		await get_tree().create_timer(0.3).timeout
		Input.action_release(d)
		await get_tree().create_timer(0.9).timeout
		Input.action_release(&"attack")
		await get_tree().create_timer(0.1).timeout
		Input.action_press(&"attack")             # Dao Phay: thả rồi bấm lại = Băm Nát
		await get_tree().create_timer(0.05).timeout
		Input.action_press(&"guard")
		await get_tree().create_timer(0.05).timeout
		Input.action_release(&"guard")
		n += 1
		if n % 5 == 0:
			Input.action_press(&"swap_weapon")
			await get_tree().create_timer(0.05).timeout
			Input.action_release(&"swap_weapon")


## Bot thử nghiệm chỉ chạy trong hầm; rời hầm (về làng) thì nhả hết phím và dừng.
func _in_dungeon() -> bool:
	var ok := get_tree().get_first_node_in_group(&"horde_game") != null or get_tree().get_first_node_in_group(&"arena") != null
	if not ok:
		for a in [&"attack", &"guard", &"swap_weapon", &"dodge", &"move_left", &"move_right", &"move_up", &"move_down"]:
			Input.action_release(a)
	return ok


func _demo() -> void:
	await get_tree().create_timer(2.0).timeout
	var seq := [[&"move_right", 0.6], [&"move_up", 0.5], [&"attack", 0.1], [&"attack", 0.1],
			[&"attack", 0.3], [&"move_left", 0.8], [&"dodge", 0.1], [&"attack", 0.1], [&"attack", 0.4]]
	while _in_dungeon():
		for s in seq:
			Input.action_press(s[0])
			await get_tree().create_timer(s[1]).timeout
			Input.action_release(s[0])
			await get_tree().create_timer(0.05).timeout


## --open-book=N : mở Sổ Menu rồi lật tới trang đôi N (kiểm thử chụp màn hình)
func _test_book(n: int) -> void:
	await get_tree().create_timer(1.2).timeout
	var b := get_tree().get_first_node_in_group(&"menu_book")
	if b:
		b.open()
		await get_tree().create_timer(0.8).timeout
		for i in n:
			b.flip_to(i + 1)
			await get_tree().create_timer(0.5).timeout


## --demo-walk=move_left : giữ một hướng đi liên tục (kiểm thử áo choàng bay / sprite 8 hướng).
func _demo_walk(action: String) -> void:
	await get_tree().create_timer(1.5).timeout
	for act in action.split("+"):
		Input.action_press(StringName(act))


func _process(delta: float) -> void:
	if buffs.is_empty():
		return
	var ended := []
	for k in buffs:
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			ended.append(k)
	for k in ended:
		buffs.erase(k)
	buffs_changed.emit()


# ------------------------------------------------------------------ tiến trình vĩnh viễn
func load_meta() -> void:
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				meta[k] = d[k]
	for id in meta.get("found_recipes", []):
		discovered[StringName(String(id))] = true
	fix_loadout()


## Tìm được một trang công thức thất lạc: nhớ vĩnh viễn (lưu trong save)
func find_recipe(id: String) -> void:
	discovered[StringName(id)] = true
	var l: Array = meta.get("found_recipes", [])
	if not id in l:
		l.append(id)
	meta["found_recipes"] = l
	save_meta()


func save_meta() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  "))


## Nhánh Sổ Menu đang dùng: tank / dps / healer / support (MenuBookData.ROLES)
func menu_role() -> String:
	return String(meta.get("menu_role", "dps"))


func set_menu_role(r: String) -> void:
	# mỗi nhân vật giữ loadout riêng: cất bộ của người cũ, lấy bộ của người mới
	var los: Dictionary = meta.get("loadouts", {})
	los[menu_role()] = meta.loadout.duplicate()
	meta["loadouts"] = los
	meta["menu_role"] = r
	meta.loadout = los.get(r, [])
	fix_loadout()
	save_meta()


## Dụng cụ nhân vật đang chọn được cầm: sở trường của họ và đã có
func char_weapons() -> Array[String]:
	var out: Array[String] = []
	for w in MenuBookData.CHAR_WEAPONS.get(menu_role(), []):
		if has_weapon(w):
			out.append(w)
	return out


## Sửa loadout không hợp lệ (dụng cụ của nhân vật khác / chưa có): 2 ô, chỉ có 1 dụng cụ thì cầm cả hai tay
func fix_loadout() -> void:
	var own := char_weapons()
	if own.is_empty():
		return
	var lo: Array = []
	for w in meta.get("loadout", []):
		if String(w) in own and lo.size() < 2:
			lo.append(String(w))
	for w in own:
		if lo.size() >= 2:
			break
		if not (w in lo):
			lo.append(w)
	while lo.size() < 2:
		lo.append(lo[0] if lo.size() > 0 else own[0])
	meta.loadout = lo


# ============================================================ MENU MANG THEO + THÀNH THẠO MÓN
## Làng chọn bộ bài, ván rút bài (docs/menu_build_design.md). Mỗi nhân vật mang CARRY_SLOTS món vào ván;
## Camp Stove và Cloche chỉ dùng các món đó. Nấu món trong ván cho điểm thành thạo vĩnh viễn.
const CARRY_SLOTS := 6
const RUN_MIN_PRIMES := 2
const TASTED_CAP := 15   # +1% / món đã nếm, tối đa +15%
var _run_primes0 := 0


func _prime_total() -> int:
	var n := 0
	for r in MenuBookData.ROLE_ORDER:
		n += MenuBookData.prime_count(r)
	return n


## Chỉ số "lần ăn đầu": mỗi món từng nếm cho +1% sát thương vĩnh viễn
func tasted_bonus() -> int:
	return mini((meta.get("tasted", {}) as Dictionary).size(), TASTED_CAP)
const MASTERY_NEED := [0, 6, 20]   # điểm cần cho cấp vĩnh viễn 0 / 1 / 2


## Món nhân vật được mang: thuộc 2 vị của họ, hoặc món không vị
func carry_pool(role := "") -> Array:
	var r := role if role != "" else menu_role()
	var out: Array = []
	for d in DishDB.DISHES:
		if d.flavor == "" or d.flavor in MenuBookData.CHAR_FLAVORS.get(r, []):
			out.append(d)
	return out


## Menu mang theo của nhân vật (id món). Chưa chọn thì lấy sẵn món đầu bảng (khai vị trước).
func carry_menu(role := "") -> Array:
	var r := role if role != "" else menu_role()
	var cm: Dictionary = meta.get("carry", {})
	if cm.has(r):
		return cm[r]
	var out: Array = []
	for course in ["appetizer", "main", "drink", "dessert"]:
		for d in carry_pool(r):
			if d.course == course and out.size() < CARRY_SLOTS and not (d.id in out):
				out.append(d.id)
				break
	for d in carry_pool(r):
		if out.size() >= CARRY_SLOTS:
			break
		if not (d.id in out):
			out.append(d.id)
	return out


## Bật / tắt một món trong menu mang theo. false nếu đầy.
func toggle_carry(id: String) -> bool:
	var cur: Array = carry_menu().duplicate()
	if id in cur:
		cur.erase(id)
	elif cur.size() >= CARRY_SLOTS:
		return false
	else:
		cur.append(id)
	var cm: Dictionary = meta.get("carry", {})
	cm[menu_role()] = cur
	meta["carry"] = cm
	save_meta()
	return true


func mastery_points(id: String) -> int:
	return int(meta.get("mastery", {}).get(id, 0))


## Cấp vĩnh viễn của món (0..2): ván sau nấu lần đầu đã ở cấp này
func mastery_level(id: String) -> int:
	var p := mastery_points(id)
	var lv := 0
	for i in MASTERY_NEED.size():
		if p >= MASTERY_NEED[i]:
			lv = i
	return lv


## Nấu món trong ván: +1 điểm, đĩa hạng cao cộng thêm (plate 0..3). Lên cấp thì báo.
func add_mastery(id: String, plate: int) -> void:
	var m: Dictionary = meta.get("mastery", {})
	var before := mastery_level(id)
	m[id] = int(m.get(id, 0)) + 1 + plate
	meta["mastery"] = m
	if mastery_level(id) > before:
		say("%s mastered: Lv %d" % [DishDB.get_dish(id).name, mastery_level(id) + 1], Color(1, 0.85, 0.4))
	save_meta()


# ============================================================ NHIỆM VỤ
## Ghi một sự kiện nhiệm vụ (rooms, dishes, boss, kills, trees, runs, snow_m, clean_room) rồi xét hoàn thành.
func quest_event(stat: String, n: float = 1.0) -> void:
	var qs: Dictionary = meta.qstat
	qs[stat] = float(qs.get(stat, 0.0)) + n
	check_quests()


## Tiến độ hiện tại của một nhiệm vụ (đếm dồn, hoặc đọc trực tiếp xu / cấp nhà)
func quest_progress(q: Dictionary) -> float:
	var st: String = q.stat
	if st == "coins":
		return float(meta.coins)
	if st in ["kitchen", "forge", "pantry", "market"]:
		return float(building_level(st))
	return float(meta.qstat.get(st, 0.0))


func quest_is_done(id: String) -> bool:
	return id in meta.quests_done


## Nhiệm vụ cốt truyện đang mở: cái đầu tiên chưa xong (làm lần lượt)
func story_current() -> Dictionary:
	for q in QuestData.QUESTS:
		if q.kind == "story" and not quest_is_done(q.id):
			return q
	return {}


## Xét mọi nhiệm vụ: đủ chỉ tiêu thì thưởng MỘT LẦN, lưu, báo cho thẻ thưởng.
func check_quests() -> void:
	var cur := story_current()
	var changed := false
	for q in QuestData.QUESTS:
		if quest_is_done(q.id):
			continue
		if q.kind == "story" and q.id != cur.get("id", ""):
			continue
		if quest_progress(q) >= float(q.goal):
			meta.quests_done.append(q.id)
			meta.coins = int(meta.coins) + int(q.coins)
			changed = true
			quest_done.emit(q)
			if q.kind == "story":
				cur = story_current()
	if changed:
		save_meta()


func building_level(id: String) -> int:
	return int(meta.buildings.get(id, 0))


func unlocked_weapons() -> Array[String]:
	var out: Array[String] = []
	out.assign(BASE_WEAPONS)
	for w in meta.forged:
		out.append(String(w))
	return out


func has_weapon(id: String) -> bool:
	return id in BASE_WEAPONS or id in meta.forged


## Điểm rèn còn lại = cấp Lò Rèn - điểm đã tiêu
func forge_points() -> int:
	var spent := 0
	for w in meta.forged:
		spent += int(meta.get("forge_paid", {}).get(w, 1))
	spent += meta.get("styles", {}).size()     # mỗi dụng cụ đã chọn trường phái: 1 điểm
	spent += meta.get("mastery", {}).size() * MASTERY_COST
	return building_level("forge") - spent


## -1 = chưa chọn
## Tẩm (Infuse): mỗi dụng cụ cận chiến có 1 khe tẩm vị, chọn ở Cây Lò Rèn. Cùng một vị, mỗi kiểu dụng cụ
## ra hành vi khác: blade (dao) / heavy (chảo, muôi, cán bột) / pierce (xiên). every = mỗi N nhát trúng.
## Vị mở khi tìm được trang đầu của chương vị đó (boom có sẵn). Tương tác: dầu bắt lửa, nước dẫn điện.
const INFUSE := {
	"boom": {"name": "Cherry Powder", "chapter": 0,
		"blade": {"every": 4, "desc": "Every 4th hit blasts the target"},
		"heavy": {"every": 3, "desc": "Every 3rd slam blasts up to 3 foes hit"},
		"pierce": {"every": 2, "desc": "Every 2nd thrust plants a bomb (1s)"}},
	"spicy": {"name": "Chili Oil", "chapter": 3,
		"blade": {"every": 4, "desc": "Every 4th hit spills oil. Fire ignites it"},
		"heavy": {"every": 3, "desc": "Every 3rd slam splashes 3 oil pools"},
		"pierce": {"every": 3, "desc": "Every 3rd thrust leaves oil at the tip"}},
	"sour": {"name": "Lemon Brine", "chapter": 4,
		"blade": {"every": 4, "desc": "Every 4th hit spills brine. Slows, conducts shock"},
		"heavy": {"every": 3, "desc": "Every 3rd slam splashes a big brine pool"},
		"pierce": {"every": 3, "desc": "Every 3rd thrust leaves brine at the tip"}},
	"shock": {"name": "Static Salt", "chapter": 2,
		"blade": {"every": 3, "desc": "Every 3rd hit zaps 2 foes"},
		"heavy": {"every": 3, "desc": "Every 3rd slam zaps 4 foes"},
		"pierce": {"every": 2, "desc": "Every 2nd thrust zaps 3 foes ahead"}},
}
const INFUSE_KIND := {"pan": "heavy", "ladle": "heavy", "rolling_pin": "heavy", "spear": "pierce"}


static func infuse_kind(w: String) -> String:
	return INFUSE_KIND.get(w, "blade")


func infuse_unlocked(flavor: String) -> bool:
	var ch: int = INFUSE[flavor].chapter
	if ch == 0 or "--infuse-all" in OS.get_cmdline_user_args():
		return true
	for r in MenuBookData.CHAPTERS[ch].recipes:
		if discovered.has(StringName(r.id)) or discovered.has(String(r.id)):
			return true
	return false


func infuse_of(w: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--infuse="):
			return a.trim_prefix("--infuse=")
	return String(meta.get("infuse", {}).get(w, ""))


func set_infuse(w: String, flavor: String) -> void:
	if not meta.has("infuse"):
		meta.infuse = {}
	if flavor == "" or meta.infuse.get(w, "") == flavor:
		meta.infuse.erase(w)
	else:
		meta.infuse[w] = flavor
	save_meta()


func style_of(w: String) -> int:
	return int(meta.get("styles", {}).get(w, -1))


## Chọn lần đầu tốn 1 điểm, đổi sang trường phái kia miễn phí
func can_choose_style(w: String, i: int) -> bool:
	if not has_weapon(w) or style_of(w) == i:
		return false
	return style_of(w) >= 0 or forge_points() >= 1


func choose_style(w: String, i: int) -> bool:
	if not can_choose_style(w, i):
		return false
	var st: Dictionary = meta.get("styles", {})
	st[w] = i
	meta.styles = st
	save_meta()
	return true


## Bậc T3: tinh thông trường phái đang chọn (rèn lên đồ T3), mạnh cơ chế ★
const MASTERY_COST := 2
## Lời tả bản tinh thông của từng cơ chế ★
const SIG3_DESC := {
	"crit_blast": "Bigger blast (+40% radius, x1.8 damage)",
	"kill_zap": "Each kill arcs to 2 enemies, up to 6 kills per hit",
	"kill_burn": "Fire spreads from up to 4 kills, wider and +50% burn",
	"kill_brine": "Brine from up to 4 kills, wider, slows 70%",
	"sweet_wave": "Huge shockwave (radius 5, +75% damage)",
	"umami_stack": "Combo stacks up to +48%",
}


func is_mastered(w: String, i: int) -> bool:
	return meta.get("mastery", {}).has("%s:%d" % [w, i])


func can_master(w: String, i: int) -> bool:
	return has_weapon(w) and style_of(w) == i and not is_mastered(w, i) and forge_points() >= MASTERY_COST


func master_style(w: String, i: int) -> bool:
	if not can_master(w, i):
		return false
	var m: Dictionary = meta.get("mastery", {})
	m["%s:%d" % [w, i]] = true
	meta.mastery = m
	save_meta()
	return true


## Trường phái của dụng cụ đang cầm ({} = chưa chọn); có "mastered" nếu đã lên T3
func active_style(w: String) -> Dictionary:
	var i := style_of(w)
	if i < 0 or not STYLES.has(w):
		return {}
	var s: Dictionary = STYLES[w][i].duplicate()
	s.mastered = is_mastered(w, i)
	return s


## Giá mở: nhánh anh em đã mở rồi thì x2
func forge_cost(id: String) -> int:
	var t: Dictionary = WEAPON_TREE[id]
	var c := int(t.cost)
	if t.sibling != "" and has_weapon(t.sibling):
		c *= 2
	return c


func forge_requirements_met(id: String) -> bool:
	for group in WEAPON_TREE[id].requires:
		if not (group as Array).any(func(w): return has_weapon(w)):
			return false
	return true


func can_forge(id: String) -> bool:
	return not has_weapon(id) and forge_requirements_met(id) and forge_points() >= forge_cost(id)


func forge(id: String) -> bool:
	if not can_forge(id):
		return false
	var paid: Dictionary = meta.get("forge_paid", {})
	paid[id] = forge_cost(id)
	meta.forge_paid = paid
	meta.forged.append(id)
	save_meta()
	return true


## Bắt đầu lượt thám hiểm: áp thưởng của các nhà đã xây.
func begin_run() -> void:
	run_active = true
	_run_primes0 = _prime_total()
	pantry = {}
	run_bag = {}
	pantry_changed.emit()
	run_coins = 0
	max_hp = 8 + building_level("kitchen") + StoryData.tea_hp()
	hp = max_hp
	buffs.clear()


# ------------------------------------------------------------------ Vườn Hạt Giống + Hộp Cơm
## Boss / quái tinh anh rơi hạt giống theo vị -> trồng ở Vườn (Bếp, phím G) -> mỗi chuyến thám hiểm
## lớn một nấc, 2 nấc là chín -> thu nông sản -> nấu món vào Hộp Cơm mang theo chuyến sau.
## Hai cây kề nhau có vị ghép được (Bánh Xe Vị) dễ lai ra cây hiếm: thu nhiều hơn + Sao (cho Đĩa Vàng).
const GARDEN_PLOTS := 15   # lưới 5 x 3: đủ rộng thành ruộng
const GARDEN_COLS := 5
const RIPE := 2
const HYBRID_CHANCE := 0.4
signal garden_changed

func _gdn() -> Array:
	var g: Array = meta.get("garden", [])
	while g.size() < GARDEN_PLOTS:
		g.append({})
	meta.garden = g
	return g


## Hạt giống có phẩm: khoá "boom" (thường), "boom@1" (Fine), "boom@2" (Premium).
## Phẩm cao thu nhiều hơn và ra Sao (cho Đĩa Vàng). Tinh anh 25% rơi Fine, boss rơi 1 Premium.
const SEED_Q := [
	{"name": "", "color": Color(0.8, 0.85, 0.9)},
	{"name": "Fine", "color": Color(0.45, 0.75, 1.0)},
	{"name": "Premium", "color": Color(1.0, 0.8, 0.3)},
]


static func seed_key(f: String, q: int) -> String:
	return f if q <= 0 else "%s@%d" % [f, q]


static func seed_flavor(k: String) -> String:
	return k.get_slice("@", 0)


static func seed_q(k: String) -> int:
	return int(k.get_slice("@", 1)) if "@" in k else 0


func add_seed(flavor: String, n := 1) -> void:
	var s: Dictionary = meta.get("seeds", {})
	s[flavor] = int(s.get(flavor, 0)) + n
	meta.seeds = s
	save_meta()
	garden_changed.emit()


func plant(plot: int, flavor: String) -> bool:
	var g := _gdn()
	var s: Dictionary = meta.seeds
	if not g[plot].is_empty() or int(s.get(flavor, 0)) <= 0:
		return false
	s[flavor] = int(s[flavor]) - 1
	if int(s[flavor]) <= 0:
		s.erase(flavor)
	g[plot] = {"f": seed_flavor(flavor), "g": 0, "h": "", "q": seed_q(flavor)}
	save_meta()
	garden_changed.emit()
	return true


func garden_neighbors(plot: int) -> Array[int]:
	var out: Array[int] = []
	var c := plot % GARDEN_COLS
	if c > 0: out.append(plot - 1)
	if c < GARDEN_COLS - 1: out.append(plot + 1)
	if plot - GARDEN_COLS >= 0: out.append(plot - GARDEN_COLS)
	if plot + GARDEN_COLS < GARDEN_PLOTS: out.append(plot + GARDEN_COLS)
	return out


## Fusion của hai vị (Bánh Xe Vị), "" nếu không ghép được
static func fusion_of(a: String, b: String) -> String:
	for fu in DishDB.FUSIONS:
		if (fu.a == a and fu.b == b) or (fu.a == b and fu.b == a):
			return fu.id
	return ""


## Mỗi chuyến thám hiểm kết thúc: cây lớn thêm; lúc vừa chín thì thử lai với cây kề
func grow_garden() -> void:
	var g := _gdn()
	for i in g.size():
		var p: Dictionary = g[i]
		if p.is_empty() or int(p.g) >= RIPE:
			continue
		if grow_block(p.f) != "":
			continue   # sai mùa / giờ / khí hậu: đứng yên chờ
		p.g = int(p.g) + 1
		if int(p.g) >= RIPE and p.h == "":
			for j in garden_neighbors(i):
				var q: Dictionary = g[j]
				if q.is_empty():
					continue
				var fu := fusion_of(p.f, q.f)
				if fu != "" and randf() < HYBRID_CHANCE:
					p.h = fu
					break
	garden_changed.emit()


## Thu hoạch: thường 3 nông sản cùng vị; cây lai 3 + 3 của cả hai vị + 1 Sao
func harvest(plot: int) -> Dictionary:
	var g := _gdn()
	var p: Dictionary = g[plot]
	if p.is_empty() or int(p.g) < RIPE:
		return {}
	var got := {}
	var q := int(p.get("q", 0))
	got[p.f] = 3 + q
	if q >= 2 or (q == 1 and randf() < 0.5):
		got["star"] = 1
	if p.h != "":
		var fu := DishDB.fusion(p.h)
		var other: String = fu.b if fu.a == p.f else fu.a
		got[p.f] = 5 + q
		got[other] = int(got.get(other, 0)) + 3
		got["star"] = int(got.get("star", 0)) + 1
	var pr: Dictionary = meta.get("produce", {})
	for k in got:
		pr[k] = int(pr.get(k, 0)) + int(got[k])
	meta.produce = pr
	g[plot] = {}
	save_meta()
	garden_changed.emit()
	return got


## Chuồng nuôi (bảng Vườn ở Bếp): mua con vật bằng xu, mỗi chuyến thám hiểm nó cho 2 nông sản
## theo vị (15% thêm 1 Sao). Tối đa RANCH_MAX con.
const ANIMALS := {
	"ember_hen": {"name": "Ember Hen", "flavor": "boom", "cost": 40, "item": "Ember Eggs", "hates": "cold"},
	"thunder_pig": {"name": "Thunder Pig", "flavor": "shock", "cost": 60, "item": "Static Bacon"},
	"fluff_sheep": {"name": "Candy Sheep", "flavor": "sweet", "cost": 60, "item": "Sweet Cream", "hates": "hot"},
	"moo_cow": {"name": "Shroom Cow", "flavor": "umami", "cost": 80, "item": "Umami Beef", "hates": "hot"},
	"frost_sheep": {"name": "Frost Sheep", "flavor": "sweet", "cost": 90, "item": "Frost Cream", "hates": "hot"},
}
const RANCH_MAX := 4


static func animal_tex(id: String) -> Texture2D:
	return load("res://assets/characters/animals/%s.png" % id)


func ranch() -> Array:
	return meta.get("ranch", [])


func buy_animal(id: String) -> bool:
	var r := ranch()
	var cost := int(ANIMALS[id].cost)
	if r.size() >= RANCH_MAX or int(meta.coins) < cost:
		return false
	meta.coins = int(meta.coins) - cost
	r.append(id)
	meta.ranch = r
	save_meta()
	garden_changed.emit()
	return true


## Hết chuyến: mỗi con cho nông sản
## Thú ghét khí hậu ("hates": cold/hot): lúc đó không cho nông sản và yếu đi; yếu 2 chuyến liền thì chết.
const SICK_MAX := 2


func animal_block(id: String) -> String:
	var h := str(ANIMALS[id].get("hates", ""))
	return "Too " + h.capitalize() if h != "" and climate() == h else ""


func ranch_yield() -> Dictionary:
	var got := {}
	var sick: Dictionary = meta.get("ranch_sick", {})
	var alive := []
	var r := ranch()
	for k in r.size():
		var id: String = r[k]
		var key := "%d" % k
		if animal_block(id) != "":
			sick[key] = int(sick.get(key, 0)) + 1
			if int(sick[key]) >= SICK_MAX:
				got["lost_" + id] = 1   # chết vì sai khí hậu (UI báo)
				continue
			alive.append(id)
			continue
		sick[key] = 0
		alive.append(id)
	meta.ranch = alive
	meta.ranch_sick = {} if alive.size() != r.size() else sick
	for id in alive:
		if animal_block(id) != "":
			continue
		var f: String = ANIMALS[id].flavor
		got[f] = int(got.get(f, 0)) + 2
		if randf() < 0.15:
			got["star"] = int(got.get("star", 0)) + 1
	var pr: Dictionary = meta.get("produce", {})
	for k in got:
		if not str(k).begins_with("lost_"):
			pr[k] = int(pr.get(k, 0)) + int(got[k])
	meta.produce = pr
	return got


const BENTO_BASE := 3
const PLATE_EXTRA := [0, 2, 4, 4]   # nông sản thêm cho Sứ / Bạc / Vàng (Vàng cần thêm 1 Sao)

func bento_slots() -> int:
	return BENTO_BASE + (1 if building_level("kitchen") >= 2 else 0)


## Túi nguyên liệu trong ván (quái rơi): {vị: số, "star": số}. Hết ván thì thành nông sản.
var pantry: Dictionary = {}
signal pantry_changed
## Nguyên liệu có tên nhặt trong ván này (LarderData.ING id -> số), cuối ván vào Kho meta.larder
var run_bag: Dictionary = {}


func bag_add(id: String, n := 1) -> void:
	run_bag[id] = int(run_bag.get(id, 0)) + n


## Kho nguyên liệu ở làng (Nồi Làng dùng)
func larder() -> Dictionary:
	if not meta.has("larder"):
		meta["larder"] = {}
	return meta.larder


func larder_add(id: String, n: int) -> void:
	var l := larder()
	l[id] = maxi(int(l.get(id, 0)) + n, 0)
	if int(l[id]) == 0:
		l.erase(id)


func add_pantry(k: String, n: int) -> void:
	pantry[k] = maxi(int(pantry.get(k, 0)) + n, 0)
	if int(pantry[k]) == 0:
		pantry.erase(k)
	pantry_changed.emit()


## Nấu trong ván: trừ nguyên liệu, false nếu thiếu
func cook_from_pantry(dish: Dictionary, plate: int) -> bool:
	var cost := cook_cost(dish, plate, pantry)
	if cost.is_empty():
		return false
	for k in cost:
		add_pantry(k, -int(cost[k]))
	return true


## Giá nấu một món: {vị: số} (món không vị lấy nông sản nhiều nhất), null nếu không đủ
func bento_cost(dish: Dictionary, plate: int) -> Dictionary:
	return cook_cost(dish, plate, meta.get("produce", {}))


func cook_cost(dish: Dictionary, plate: int, pr: Dictionary) -> Dictionary:
	var need := 2 + int(PLATE_EXTRA[plate])
	var f: String = dish.flavor
	if f == "":
		var best := ""
		for k in pr:
			if k != "star" and (best == "" or int(pr[k]) > int(pr[best])):
				best = k
		f = best
	if f == "" or int(pr.get(f, 0)) < need:
		return {}
	var cost := {f: need}
	if plate == 3:
		if int(pr.get("star", 0)) < 1:
			return {}
		cost["star"] = 1
	return cost


func cook_bento(dish: Dictionary, plate: int) -> bool:
	var b: Array = meta.get("bento", [])
	if b.size() >= bento_slots():
		return false
	for e in b:
		if e.id == dish.id:
			return false
	var cost := bento_cost(dish, plate)
	if cost.is_empty():
		return false
	var pr: Dictionary = meta.produce
	for k in cost:
		pr[k] = int(pr[k]) - int(cost[k])
	b.append({"id": dish.id, "plate": plate, "cost": cost})
	meta.bento = b
	save_meta()
	garden_changed.emit()
	return true


## Bỏ món khỏi Hộp Cơm: trả lại nông sản
func uncook_bento(i: int) -> void:
	var b: Array = meta.get("bento", [])
	if i < 0 or i >= b.size():
		return
	var pr: Dictionary = meta.get("produce", {})
	var cost: Dictionary = b[i].get("cost", {})
	for k in cost:
		pr[k] = int(pr.get(k, 0)) + int(cost[k])
	meta.produce = pr
	b.remove_at(i)
	save_meta()
	garden_changed.emit()


## Vào trận: lấy Hộp Cơm ra (ăn hết), xoá hộp
func take_bento() -> Array:
	var b: Array = meta.get("bento", [])
	meta.bento = []
	save_meta()
	return b


## Kết thúc lượt: cộng xu (Chợ Gia Vị thưởng thêm), lưu lại.
func end_run(rooms_cleared: int) -> int:
	var gain := int(run_coins * (1.0 + 0.2 * building_level("market")))
	meta.coins = int(meta.coins) + gain
	meta.runs = int(meta.runs) + 1
	if meta.has("story"):
		meta.story["tea_buff"] = false   # chén trà chỉ ấm một chuyến
	meta.qstat["runs"] = float(meta.runs)
	meta.best_rooms = maxi(int(meta.best_rooms), rooms_cleared)
	# nguyên liệu còn thừa trong túi mang về làng thành nông sản (nấu Hộp Cơm)
	var pr: Dictionary = meta.get("produce", {})
	for k in pantry:
		pr[k] = int(pr.get(k, 0)) + int(pantry[k])
	meta.produce = pr
	pantry = {}
	# nguyên liệu có tên về Kho làng (nấu ở Nồi Làng)
	for id in run_bag:
		larder_add(id, int(run_bag[id]))
	run_bag = {}
	# mỗi ván đều có lãi: tối thiểu RUN_MIN_PRIMES nguyên liệu quý mang về (của nhân vật đang chơi)
	var got := _prime_total() - _run_primes0
	if got < RUN_MIN_PRIMES:
		MenuBookData.add_prime(menu_role(), RUN_MIN_PRIMES - got)
		say("+%d %s" % [RUN_MIN_PRIMES - got, MenuBookData.PRIMES[menu_role()].name], Color(1, 0.85, 0.4))
	grow_garden()
	ranch_yield()
	check_quests()
	run_active = false
	max_hp = 8
	hp = max_hp
	save_meta()
	return gain


# ------------------------------------------------------------------ túi đồ
## Dòng "Got N <món>" bên trái màn hình (LootFeed).
func loot(icon: Texture2D, name: String, n := 1, color := Color.WHITE) -> void:
	loot_got.emit(icon, name, n, color)


func add_item(id: StringName, n := 1) -> void:
	inventory[id] = inventory.get(id, 0) + n
	inventory_changed.emit()


func remove_item(id: StringName, n := 1) -> bool:
	if inventory.get(id, 0) < n:
		return false
	inventory[id] -= n
	if inventory[id] <= 0:
		inventory.erase(id)
	inventory_changed.emit()
	return true


func count(id: StringName) -> int:
	return inventory.get(id, 0)


func can_cook(r: RecipeData) -> bool:
	for id in r.ingredients:
		if count(id) < int(r.ingredients[id]):
			return false
	return true


func discover(r: RecipeData) -> void:
	if discovered.has(r.id):
		return
	discovered[r.id] = true
	recipe_discovered.emit(r)


# ------------------------------------------------------------------ máu / buff
func damage_player(n: int) -> void:
	if "--god" in OS.get_cmdline_user_args():
		n = 0   # kiểm thử: bất tử chắc chắn (_invuln của --god bị các đòn đặt lại)
	hp = max(hp - n, 0)
	hp_changed.emit(hp, max_hp)
	player_hurt.emit()


func heal(n: int) -> void:
	hp = min(hp + n, max_hp)
	hp_changed.emit(hp, max_hp)


func add_buff(id: StringName, duration: float) -> void:
	if id == &"":
		return
	buffs[id] = max(buffs.get(id, 0.0), duration)
	buffs_changed.emit()


func has_buff(id: StringName) -> bool:
	return buffs.has(id) or buffs.has(&"storm")


func reset_run() -> void:
	hp = max_hp
	buffs.clear()
	wave = 0
	hp_changed.emit(hp, max_hp)
	buffs_changed.emit()


func say_icons(icons: Array, text := "", color := Color.WHITE) -> void:
	icon_toast.emit(icons, text, color)


func say(text: String, color := Color.WHITE) -> void:
	text = Icons.strip(text).strip_edges()
	toast.emit(text, color)


# ------------------------------------------------------------------ hiệu ứng "nặng tay"
## Dừng hình một chút khi chém trúng — tạo cảm giác lực.
func hitstop(_duration := 0.06, _scale := 0.05) -> void:
	# Người chơi bỏ hẳn dừng hình (2026-12-04): giữ hàm để các chỗ gọi cũ không lỗi, không làm gì.
	pass

var _hitstop_until := 0
const HITSTOP_COOLDOWN := 300  ## ms nghỉ giữa 2 cú dừng hình

## Dừng hình theo khung (60 khung/giây): 2 khung đòn thường, 5 khung đòn chốt / chí mạng.
const HITSTOP_HIT := 2
const HITSTOP_FINISH := 5
func hitstop_frames(n: int) -> void:
	hitstop(n / 60.0)

## Rung màn 3 mức theo loại đòn
enum Shake { LIGHT, MEDIUM, HEAVY }
const SHAKE_AMT := [0.12, 0.28, 0.55]
func shake_level(level: Shake) -> void:
	shake(SHAKE_AMT[level])


func shake(amount: float) -> void:
	get_tree().call_group(&"camera_rig", &"shake", amount)


# ------------------------------------------------------------------ phím
func _setup_input() -> void:
	_bind(&"move_left", [KEY_A, KEY_LEFT], [], [JOY_BUTTON_DPAD_LEFT])
	_bind(&"move_right", [KEY_D, KEY_RIGHT], [], [JOY_BUTTON_DPAD_RIGHT])
	_bind(&"move_up", [KEY_W, KEY_UP], [], [JOY_BUTTON_DPAD_UP])
	_bind(&"move_down", [KEY_S, KEY_DOWN], [], [JOY_BUTTON_DPAD_DOWN])
	_bind(&"attack", [KEY_J], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_X])
	_bind(&"dodge", [KEY_SPACE, KEY_K], [MOUSE_BUTTON_RIGHT], [JOY_BUTTON_A])
	_bind(&"interact", [KEY_E], [], [JOY_BUTTON_Y])
	_bind(&"lift", [KEY_F], [], [JOY_BUTTON_B])
	_bind(&"recipe_book", [KEY_TAB], [], [JOY_BUTTON_BACK])
	_bind(&"stats", [KEY_I], [], [])
	_bind(&"swap_weapon", [KEY_Q], [], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind(&"guard", [KEY_SHIFT, KEY_L], [], [JOY_BUTTON_LEFT_SHOULDER])
	_bind(&"prep_strike", [KEY_SPACE, KEY_J], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_A])
	# cần analog
	for pair in [[&"move_left", JOY_AXIS_LEFT_X, -1.0], [&"move_right", JOY_AXIS_LEFT_X, 1.0],
			[&"move_up", JOY_AXIS_LEFT_Y, -1.0], [&"move_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var ev := InputEventJoypadMotion.new()
		ev.axis = pair[1]
		ev.axis_value = pair[2]
		InputMap.action_add_event(pair[0], ev)


func _bind(action: StringName, keys: Array, mouse: Array, joy: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for m in mouse:
		var e := InputEventMouseButton.new()
		e.button_index = m
		InputMap.action_add_event(action, e)
	for j in joy:
		var e := InputEventJoypadButton.new()
		e.button_index = j
		InputMap.action_add_event(action, e)
