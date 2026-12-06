class_name PrepData
## Sơ chế (GDD v3 mục 3): mỗi loài quái cần một cách kết liễu: Chặt, Đập, Thái hoặc Nướng.
## Cách của loài nằm trong HordeManager.TYPES[k].prep; ở đây là dụng cụ -> cách sơ chế và chữ hiện lên.
## Đúng cách: sát thương x1.5, số to, rơi nguyên liệu tươi. Sai cách: nguyên liệu dập.
## Tinh anh "Thượng Hạng": có vỏ, phải phá vỏ bằng SHELL_PREP trước (SHELL_HITS nhát), rồi mới sơ chế đúng.

const TOOL_PREP := {
	"cleaver": "chop", "spear": "chop",
	"sushi": "slice", "whisk": "slice",
	"pan": "pound", "ladle": "pound", "rolling_pin": "pound", "shaker": "pound",
	"blowtorch": "roast", "pepper_mill": "roast",
}
const NAMES := {"chop": "CHOP!", "pound": "POUND!", "slice": "SLICE!", "roast": "ROAST!"}
const COLORS := {"chop": Color(0.95, 0.95, 1.0), "pound": Color(1.0, 0.75, 0.4),
		"slice": Color(0.55, 0.9, 1.0), "roast": Color(1.0, 0.45, 0.2)}
## Tên ngắn để ghi trên HUD / mô tả loài
const SHORT := {"chop": "Chop", "pound": "Pound", "slice": "Slice", "roast": "Roast"}
const WEAK_MULT := 1.5
## Vỏ tinh anh: số nhát đúng cách để phá; đòn sai lúc còn vỏ chỉ ăn SHELL_ABSORB sát thương
const SHELL_HITS := 3
## Một nấc vỏ = SHELL_CHIP điểm: đúng cách trừ cả nấc, dụng cụ khác trừ 1 điểm (không mang đúng đồ vẫn phá được, chậm)
const SHELL_CHIP := 5
const SHELL_ABSORB := 0.25
## Tỉ lệ rơi nguyên liệu của quái thường: kết liễu đúng / sai
const FRESH_CHANCE := 0.35
const BRUISED_CHANCE := 0.18


static func of_tool(tool: String) -> String:
	return TOOL_PREP.get(tool, "")


## Cách phá vỏ của tinh anh loài k: Đập, trừ loài cần Đập thì Chặt
static func shell_prep(weak: String) -> String:
	return "chop" if weak == "pound" else "pound"
