class_name QuestData
extends RefCounted
## Nhiệm vụ: cốt truyện (làm lần lượt), nhiệm vụ phụ, nhiệm vụ bí mật (ẩn "???" tới khi làm được).
## Mỗi nhiệm vụ thưởng MỘT LẦN khi hoàn thành (GameState.quest_event -> thẻ thưởng có animation).
##
## stat: chỉ số đếm (GameState.quest_event(stat, n)) hoặc chỉ số đọc trực tiếp:
##   rooms, dishes, boss, kills, trees, runs, snow_m, clean_room   (đếm dồn, lưu trong meta.qstat)
##   coins (xu đang có), kitchen / forge / pantry / market (cấp nhà)
##
## Cốt truyện "Thực Đơn Thất Lạc":
##   Làng Lilchef giữ Cuốn Thực Đơn Lớn, ghi mọi món từng nấu. Đêm Bão Tiệc, nguyên liệu trong
##   Rừng Pháo Hoa bỗng sống dậy, xé cuốn sách thành trang và mang vào rừng. Bà Than Hồng, người
##   giữ bếp lửa của làng, nhờ người đầu bếp lang thang không mặt đi tìm lại từng trang.

const STORY_GIVER := "Granny Ember"

const QUESTS := [
	# ---------------------------------------------------------------- cốt truyện
	{"id": "s1", "kind": "story", "title": "Torn Pages", "stat": "rooms", "goal": 3, "coins": 40,
		"desc": "Clear 3 areas in the Firework Grove.",
		"story": "\"The ingredients took our Grand Menu into the grove. Bring back what you can, wanderer.\""},
	{"id": "s2", "kind": "story", "title": "A Taste Remembered", "stat": "dishes", "goal": 5, "coins": 60,
		"desc": "Cook 5 dishes with the Cooking Chain.",
		"story": "\"Smell that? Every dish you cook brings a page back to life. The book remembers.\""},
	{"id": "s3", "kind": "story", "title": "The Clearing", "stat": "boss", "goal": 1, "coins": 120,
		"desc": "Hunt the beast of the Boss Clearing.",
		"story": "\"So it was the Clearing's beast that held the first chapter. The storm still rages deeper in.\""},
	{"id": "s4", "kind": "story", "title": "Hearth Rekindled", "stat": "kitchen", "goal": 2, "coins": 80,
		"desc": "Upgrade the Kitchen tent to level 2.",
		"story": "\"A warmer hearth, a longer memory. Now the pages you bring will not fade.\""},
	{"id": "s5", "kind": "story", "title": "Four Seasons of Flavor", "stat": "runs", "goal": 4, "coins": 150,
		"desc": "Return from 4 expeditions (one for every season).",
		"story": "\"Spring, summer, autumn, winter. Each season hides other pages. The Grand Menu is waking up.\""},
	# ---------------------------------------------------------------- nhiệm vụ phụ
	{"id": "p1", "kind": "side", "title": "Pest Control", "stat": "kills", "goal": 500, "coins": 50,
		"desc": "Defeat 500 wild ingredients."},
	{"id": "p2", "kind": "side", "title": "Harvester", "stat": "trees", "goal": 10, "coins": 40,
		"desc": "Chop 10 ingredient trees."},
	{"id": "p3", "kind": "side", "title": "Full Purse", "stat": "coins", "goal": 500, "coins": 0,
		"desc": "Hold 500 coins at once.", "bonus": "A golden apron stitch (pride only)"},
	# ---------------------------------------------------------------- bí mật
	{"id": "x1", "kind": "secret", "title": "Snow Plough", "stat": "snow_m", "goal": 80, "coins": 60,
		"desc": "Plough 80 m of trails through the winter snow.",
		"hint": "The village looks different when it snows..."},
	{"id": "x2", "kind": "secret", "title": "Untouched", "stat": "clean_room", "goal": 1, "coins": 50,
		"desc": "Clear a fighting area without getting hit.",
		"hint": "Not a scratch on the apron."},
	{"id": "x3", "kind": "secret", "title": "Butcher's Patience", "stat": "kills", "goal": 2000, "coins": 150,
		"desc": "Defeat 2000 wild ingredients.",
		"hint": "Keep chopping. And chopping."},
]


static func get_quest(id: String) -> Dictionary:
	for q in QUESTS:
		if q.id == id:
			return q
	return {}
