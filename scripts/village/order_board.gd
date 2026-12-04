extends Node3D
## Bảng phiếu gọi món (story_design mục 6): 5 dân làng x 3 phiếu, nhận lần lượt.
## [E]: chưa có phiếu -> nhận phiếu kế; đủ đồ -> giao (+1 danh tiếng); chưa đủ -> báo tiến độ.

signal changed


func prompt() -> String:
	var t := StoryData.active()
	if t.is_empty():
		return "[E] Order Board  ·  Fame %d" % StoryData.fame()
	return "[E] %s %s" % ["Deliver" if StoryData.ready_to_give(t) else "Order:", StoryData.ticket_line()]


func interact(_player: Node) -> void:
	var t := StoryData.active()
	if t.is_empty():
		var v := StoryData.take_next(String(StoryData.s().get("last", "")))
		if v == "":
			GameState.say("No orders right now", UISkin.CREAM)
			return
		_talk([[v, StoryData.active().ask]])
	elif StoryData.ready_to_give(t):
		var v := StoryData.give()
		StoryData.s()["last"] = v
		Sfx.play(&"reward", 0.0)
		_talk([[v, t.done]])
		GameState.say("Fame %d" % StoryData.fame(), UISkin.GOLD)
	else:
		GameState.say(StoryData.ticket_line(), UISkin.CREAM)


func _talk(lines: Array) -> void:
	DialogueBox.play(self, lines).finished.connect(func(): changed.emit())
