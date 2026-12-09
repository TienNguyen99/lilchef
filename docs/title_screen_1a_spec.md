# Title Screen — Style 1A Spec (Handoff cho Claude → Godot 4.7)

**Đã chốt:** Style **1A · Sứ Khắc Nét (Đêm)** — tối giản, hoa văn gốm sứ đơn sắc, đối xứng trục giữa, thuần bản sắc ẩm thực *Lilchef* (không nhân vật, không bếp/lửa, không khung nút chữ nhật, không 6 viên đá màu, không mũi tên gothic kiểu *Elden Ring*).

---

## 1. Tài nguyên đã tạo sẵn trong repo

Chạy lại bất cứ lúc nào bằng: `python tools/gen_title_svg.py` (tỉ lệ chuẩn cho viewport `1920×1080`, 100% tương thích ThorVG / Godot 4.7).

| File (`res://assets/ui/title/`) | Kích thước | Vai trò |
|---|---|---|
| `plate_crest.svg` | `560×560` | Đĩa sứ 10 cánh + cánh phụ + chấm vành + vân men rạn tự nhiên (tâm `280, 280`, bán kính `R=264`) |
| `cutlery_left.svg` | `64×260` | Nĩa bàn tiệc nét mảnh đặt bên trái đĩa |
| `cutlery_right.svg` | `64×260` | Dao đầu bếp nét mảnh đặt bên phải đĩa (lưỡi hướng vào trong) |
| `steam_wisp_0.svg` / `1` / `2` | `24×60` (×3) | 3 sợi khói rời (cao `30 / 42 / 30 px`) đặt trên đỉnh chữ `LILCHEF` để animate lệch pha |
| `steam_crown.svg` | `96×60` | Bản gộp 3 sợi khói (dự phòng nếu muốn dùng 1 node) |
| `divider_saucer.svg` | `480×32` | Đường phân cách mảnh + đĩa sứ nhìn ngang ở giữa |
| `cursor_fork.svg` | `40×20` | Con trỏ nĩa nhỏ nằm ngang chĩa phải (đặt bên trái mục menu đang chọn) |
| `cursor_spoon.svg` | `40×20` | Con trỏ muỗng nhỏ nằm ngang hướng trái (đặt bên phải mục menu đang chọn) |

- **Font:** `res://assets/fonts/LilchefSerif.ttf` (tiêu đề + nút menu).
- **File cũ có thể bỏ khỏi `scenes/title.tscn`** (giữ lại hoặc archive sau): `sky.svg`, `stars.svg`, `rays.svg`, `hills_back.svg`, `hills_front.svg`, `village_pot.png`, `chef_south.png`, `drop_*.png`, `Steam` GPUParticles2D.

---

## 2. Bảng màu đơn sắc & Typography (`1920×1080`)

| Thành phần | Màu / Alpha | Font / Size / Tracking |
|---|---|---|
| Nền (`Bg`) | `#151826` (`Color(0.082, 0.094, 0.149, 1.0)`) | — |
| `PlateCrest` | `#eae4d7` ở `modulate.a = 0.52` | — |
| `CutleryLeft` / `CutleryRight` | `#eae4d7` ở `modulate.a = 0.36` | — |
| `Steam` (3 sợi) | `#eae4d7` ở `modulate.a = 0.45` | — |
| Tiêu đề `LILCHEF` | `#eae4d7` (`alpha = 1.0`, **không** bóng mờ dày / không outline hoạt hình) | `LilchefSerif.ttf`, `font_size = 102`, thêm khoảng cách chữ bằng `"L  I  L  C  H  E  F"` hoặc `FontVariation.spacing_glyph = 20` |
| `DividerSaucer` | `#eae4d7` ở `modulate.a = 0.90` | — |
| Nút menu (chưa chọn) | `#eae4d7` ở `alpha = 0.52` | `LilchefSerif.ttf`, `font_size = 30`, `spacing_glyph = 5`, chữ IN HOA (`PLAY` / `CHƠI`, `OPTIONS` / `CÀI ĐẶT`, `QUIT` / `THOÁT` — giữ nhất quán ngôn ngữ dự án) |
| Nút menu (hover / focus) | `#eae4d7` ở `alpha = 1.0`, `spacing_glyph` tăng nhẹ hoặc trượt mượt `cursor_fork` / `cursor_spoon` hai bên | **Bắt buộc dùng `StyleBoxEmpty`** cho cả 4 trạng thái `normal / hover / pressed / focus` (không vẽ khung chữ nhật!) |

---

## 3. Bố cục chuẩn & Responsive (`anchors_preset = CENTER`)

Neo toàn bộ sân khấu theo **tâm màn hình** (`anchor = 0.5, 0.5`) để giữ chuẩn trên cả `16:9`, `16:10`, `21:9` (với `stretch/mode = canvas_items`, `aspect = expand`).

Tọa độ tương đối so với tâm màn hình `(0, 0)` (tương đương `(960, 540)` ở `1920×1080`):

- **Tâm cụm Đĩa + Tiêu đề (`CrestCenter`):** `y = -156` *(tức `y = 384` trên `1080px`)*
  - `PlateCrest`: `560×560`, `pivot_offset = (280, 280)`, đặt đúng tâm `(0, -156)`
  - `CutleryLeft`: `64×260`, tâm tại `(-357, -156)` *(cách tâm đĩa `R + 93 = 357px`)*
  - `CutleryRight`: `64×260`, tâm tại `(+357, -156)`
  - `SteamGroup`: tâm tại `(0, -248)` *(ngay trên đỉnh chữ `LILCHEF`)*
    - `Wisp0`: `x = -24`, `Wisp1`: `x = 0`, `Wisp2`: `x = +24`
  - `TitleLabel`: tâm tại `(0, -156)` *(nằm chính giữa lòng đĩa sứ)*
  - `DividerSaucer`: `480×32`, tâm tại `(0, -63)` *(tức `y = 477`)*
- **Cụm Menu dọc (`MenuList` — `VBoxContainer`):**
  - Bắt đầu tại `y = +42` *(tức `y = 582`)*, `separation = 26`, căn giữa `alignment = CENTER`
  - Mỗi nút `custom_minimum_size = Vector2(360, 50)`, `flat = true`, `StyleBoxEmpty`
  - Gợi ý 3 nút (khớp `title_screen.gd` hiện tại) hoặc 4 nút nếu có nút mở Sổ Menu:
    1. `%Play` (`PLAY` hoặc `CHƠI`)
    2. `%Options` (`OPTIONS` hoặc `CÀI ĐẶT`)
    3. `%Quit` (`QUIT` hoặc `THOÁT`)
- **Con trỏ Nĩa & Muỗng (`CursorFork`, `CursorSpoon`):**
  - Đặt cùng cấp dưới `Center` (ngoài `VBoxContainer`, `mouse_filter = IGNORE`)
  - Khi nút `b` được focus/hover, `CursorFork` lướt êm sang trái chữ (`b.center_x - text_half_w - 42`), `CursorSpoon` lướt êm sang phải chữ (`b.center_x + text_half_w + 42`), `y = b.center_y`.

---

## 4. Cây Node đề xuất (`scenes/title.tscn`)

```text
Title (Control · anchors=FULL_RECT · scripts/ui/title_screen.gd)
├── Bg (ColorRect · anchors=FULL_RECT · color=#151826)
├── Center (Control · anchors=CENTER · mouse_filter=IGNORE)
│   ├── Emblem (Control · pivot=(0,-156) · mouse_filter=IGNORE)
│   │   ├── PlateCrest (TextureRect · plate_crest.svg · pivot=(280,280))
│   │   ├── CutleryLeft (TextureRect · cutlery_left.svg)
│   │   └── CutleryRight (TextureRect · cutlery_right.svg)
│   ├── Header (Control · mouse_filter=IGNORE)
│   │   ├── Steam (Control · pos=(0,-248))
│   │   │   ├── Wisp0 (TextureRect · steam_wisp_0.svg)
│   │   │   ├── Wisp1 (TextureRect · steam_wisp_1.svg)
│   │   │   └── Wisp2 (TextureRect · steam_wisp_2.svg)
│   │   ├── TitleLabel (Label · "LILCHEF" · LilchefSerif.ttf 102px)
│   │   └── Divider (TextureRect · divider_saucer.svg)
│   ├── MenuList (VBoxContainer · pos=(-180, 42) · size=(360, 260))
│   │   ├── Play (Button · unique_name=%Play)
│   │   ├── Options (Button · unique_name=%Options)
│   │   └── Quit (Button · unique_name=%Quit)
│   ├── CursorFork (TextureRect · cursor_fork.svg · mouse_filter=IGNORE)
│   └── CursorSpoon (TextureRect · cursor_spoon.svg · mouse_filter=IGNORE)
├── Fade (ColorRect · anchors=FULL_RECT · color=#151826 · mouse_filter=IGNORE)
├── Intro (AnimationPlayer)
├── Loop (AnimationPlayer)
└── Exit (AnimationPlayer)
```

---

## 5. Kịch bản Animation (`AnimationPlayer` trong `.tscn`)

Đúng luật [art_style.md](file:///d:/lilchef/docs/art_style.md): toàn bộ chuyển động chính nằm trong `AnimationPlayer`, **không** dùng `shake`, **không** dùng bounce hoạt hình.

### A. `Intro` (`length = 1.6s`, chạy tự động trong `_ready()`, bấm phím/chuột bất kỳ sẽ skip tới cuối `1.6s`)
1. `Fade:color:a`: `0.0s → 0.55s` (`1.0 → 0.0`, ease out)
2. `Center/Emblem:modulate:a`: `0.0s → 0.85s` (`0.0 → 1.0`, ease out cubic)
3. `Center/Header:modulate:a`: `0.25s → 0.90s` (`0.0 → 1.0`, ease out cubic)
4. `Center/Header:position:y`: `0.25s → 0.90s` (`14.0 → 0.0`, ease out cubic)
5. `Center/MenuList:modulate:a`: `0.65s → 1.35s` (`0.0 → 1.0`, ease out cubic)
6. `Center/MenuList:position:y`: `0.65s → 1.35s` (`54.0 → 42.0`, ease out cubic)
7. `Center/CursorFork:modulate:a` & `CursorSpoon:modulate:a`: `0.95s → 1.40s` (`0.0 → 0.92`)
8. Method track tại `0.0s`: gọi `start_loop()` để đĩa & khói chuyển động ngay từ lúc hiện lên.

### B. `Loop` (`length = 6.0s` cho khói + xoay đĩa cực chậm bằng `_process` hoặc track `rotation`)
- **Đĩa sứ xoay siêu chậm:** `PlateCrest.rotation += dt * 0.014` *(1 vòng ~7.5 phút — chỉ vừa đủ tạo cảm giác sống, hoàn toàn không chóng mặt)*.
- **3 sợi khói uốn nhẹ lệch pha** (track trong `Loop` `length = 4.0s`, `loop_mode = LINEAR`):
  - `Wisp0:position:y`: `0 → -5 → 0`, `modulate:a`: `0.35 → 0.55 → 0.35` (lệch pha `0.0s`)
  - `Wisp1:position:y`: `0 → -7 → 0`, `modulate:a`: `0.40 → 0.62 → 0.40` (lệch pha `1.3s`)
  - `Wisp2:position:y`: `0 → -5 → 0`, `modulate:a`: `0.35 → 0.55 → 0.35` (lệch pha `2.6s`)

### C. `Exit` khi bấm `Play` (`length = 0.75s`)
1. `Center/Header:modulate:a`, `MenuList:modulate:a`, `CursorFork/Spoon:modulate:a`, `CutleryLeft/Right:modulate:a`: `0.0s → 0.30s` (`1.0 → 0.0`)
2. `Center/Emblem:scale`: `0.0s → 0.75s` (`Vector2(1, 1) → Vector2(1.14, 1.14)`, ease out)
3. `Fade:color:a`: `0.25s → 0.75s` (`0.0 → 1.0`, ease in-out)
4. Kết thúc `Exit` → `get_tree().change_scene_to_file(start_scene)` (`res://scenes/village.tscn`).

---

## 6. Logic mẫu cho `scripts/ui/title_screen.gd`

```gdscript
extends Control
## Màn hình bắt đầu Style 1A (Sứ Khắc Nét · Đêm).
## Chuyển động chính nằm trong AnimationPlayer (Intro / Loop / Exit) của scenes/title.tscn.

@export_file("*.tscn") var start_scene := "res://scenes/village.tscn"

const INK := Color("eae4d7")
const PLATE_ROT_SPEED := 0.014

@onready var _intro: AnimationPlayer = $Intro
@onready var _loop: AnimationPlayer = $Loop
@onready var _exit: AnimationPlayer = $Exit
@onready var _plate: TextureRect = $Center/Emblem/PlateCrest
@onready var _fork: TextureRect = $Center/CursorFork
@onready var _spoon: TextureRect = $Center/CursorSpoon
@onready var _buttons: Array[Button] = [%Play, %Options, %Quit]

var _active: Button
var _exiting := false
var _cursor_y := 0.0
var _cursor_spread := 120.0


func _ready() -> void:
	get_tree().paused = false
	%Play.pressed.connect(_on_play)
	%Options.pressed.connect(func(): Settings.open())
	%Quit.pressed.connect(func(): get_tree().quit())

	var empty := StyleBoxEmpty.new()
	for b in _buttons:
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		for st in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
			b.add_theme_stylebox_override(st, empty)
		b.add_theme_color_override(&"font_color", Color(INK, 0.52))
		b.add_theme_color_override(&"font_hover_color", INK)
		b.add_theme_color_override(&"font_focus_color", INK)
		b.add_theme_color_override(&"font_pressed_color", Color(INK, 0.85))
		b.mouse_entered.connect(func(): _select(b, true))
		b.focus_entered.connect(func(): _select(b, false))

	_active = %Play
	_snap_cursors.call_deferred()
	_intro.play(&"intro")
	_intro.animation_finished.connect(func(_n):
		if not _exiting:
			%Play.grab_focus()
	)


func _process(dt: float) -> void:
	_plate.rotation += dt * PLATE_ROT_SPEED
	if _active == null or _exiting:
		return
	var target_y := _active.global_position.y + _active.size.y * 0.5 - $Center.global_position.y
	var half_w := _text_half_width(_active) + 42.0
	var k := minf(1.0, dt * 14.0)
	_cursor_y = lerpf(_cursor_y, target_y, k)
	_cursor_spread = lerpf(_cursor_spread, half_w, k)
	_fork.position = Vector2(-_cursor_spread - _fork.size.x * 0.5, _cursor_y - _fork.size.y * 0.5)
	_spoon.position = Vector2(_cursor_spread - _spoon.size.x * 0.5, _cursor_y - _spoon.size.y * 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if _intro.is_playing() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_intro.seek(_intro.current_animation_length, true)
		start_loop()
		%Play.grab_focus()
		get_viewport().set_input_as_handled()


func start_loop() -> void:
	if not _loop.is_playing():
		_loop.play(&"loop")


func _select(b: Button, from_mouse: bool) -> void:
	if _exiting:
		return
	var changed := (_active != b)
	_active = b
	if from_mouse and not b.has_focus():
		b.grab_focus()
	if changed:
		Sfx.play(&"impact_ting", -16.0, 1.35, 0.04, 0.25)  # Đổi sang &"ui_hover" khi thêm SFX UI


func _snap_cursors() -> void:
	if _active == null:
		return
	_cursor_y = _active.global_position.y + _active.size.y * 0.5 - $Center.global_position.y
	_cursor_spread = _text_half_width(_active) + 42.0


func _text_half_width(b: Button) -> float:
	var f: Font = b.get_theme_font(&"font")
	var sz: int = b.get_theme_font_size(&"font_size")
	return f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, -1, sz).x * 0.5


func _on_play() -> void:
	if _exiting:
		return
	_exiting = true
	Sfx.play(&"reward", -6.0)
	_exit.play(&"exit")
	_exit.animation_finished.connect(func(_n):
		get_tree().change_scene_to_file(start_scene),
		CONNECT_ONE_SHOT
	)
```

---

## 7. Checklist kiểm tra cho Claude sau khi dựng xong
- [ ] Mở `scenes/title.tscn` ở `1920×1080` và `1600×900`: Đĩa, chữ `LILCHEF`, gạch đĩa ngang và 3 nút nằm chính giữa hoàn hảo, không bị cắt mép.
- [ ] Không còn khung hộp chữ nhật bao quanh 3 nút (`StyleBoxEmpty` cho cả 4 state).
- [ ] `PlateCrest` xoay siêu chậm quanh đúng tâm `(280, 280)` (không bị đảo tâm khi xoay).
- [ ] Di chuột & bấm phím `↑ / ↓` làm `CursorFork` (trái) và `CursorSpoon` (phải) lướt mượt đúng khoảng cách theo độ rộng chữ từng nút.
- [ ] Bấm phím bất kỳ trong lúc `Intro` đang chạy sẽ skip mượt về cuối và focus ngay vào `%Play`.
- [ ] Bấm `%Play` chạy `Exit` (mờ chữ → phóng nhẹ đĩa → fade `#151826`) rồi chuyển sang `res://scenes/village.tscn` sạch sẽ.
- [ ] Bấm `%Options` mở được `Settings.open()` bình thường.
