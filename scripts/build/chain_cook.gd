class_name ChainCook
extends RefCounted
## Kỹ thuật của dụng cụ (TECH: chiêu riêng mỗi dụng cụ, icon, hệ số sát thương).
## Chuỗi Nấu và Nồi Nấu trong ván đã bỏ; công thức bí mật nằm ở LarderData.

## cat: prep (sơ chế) · cook (nấu) · season (nêm) · plate (bày đĩa, chốt món)
const TECH := {
	"chop": {"name": "Chop", "icon": "🔪", "cat": "prep", "dmg": 1.4, "desc": "3 quick chops in front"},
	"slice": {"name": "Slice", "icon": "🗡", "cat": "prep", "dmg": 1.0, "desc": "Wide sweeping cut"},
	"skewer": {"name": "Skewer", "icon": "🍢", "cat": "prep", "dmg": 1.2, "desc": "Pierce a whole line"},
	"sear": {"name": "Sear", "icon": "🍳", "cat": "cook", "dmg": 1.6, "desc": "Pan slam, sets enemies on fire"},
	"simmer": {"name": "Simmer", "icon": "♨", "cat": "cook", "dmg": 1.0, "desc": "Boiling ring, slows enemies"},
	"flambe": {"name": "Flambé", "icon": "🔥", "cat": "cook", "dmg": 1.8, "desc": "Cone of fire"},
	"toss": {"name": "Toss", "icon": "🥘", "cat": "cook", "dmg": 1.0, "desc": "Pulls enemies together"},
	"season": {"name": "Season", "icon": "🧂", "cat": "season", "dmg": 0.5, "desc": "Doubles the flavors so far"},
	"plate": {"name": "Plate", "icon": "🍽", "cat": "plate", "dmg": 1.5, "desc": "Finish: serves the dish"},
}
