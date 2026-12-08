# assets/

| Thư mục | Chứa |
|---|---|
| `characters/` | chef, beasts (thú lửa...), boss, mobs (quái thực vật cũ), animals (trại) |
| `world/village/` | `sprites/` nhà + đồ làng, `props/` |
| `world/regions/` | `sprites/` cây/đồ theo vùng (`r<N>_prop_*`), `textures/` nền vùng |
| `world/life/` | cây trồng (`crop_*`), sinh vật làng |
| `world/props/` | đá, bụi, lửa trại dùng chung |
| `world/maps/`, `world/env/`, `world/materials/`, `world/textures/` | bản đồ pixel, Environment, material + texture nền (HD-2D cũ còn dùng ở `textures/hd2d`) |
| `items/` | icon món/nguyên liệu, `primes/` |
| `icons/` | glyph SVG + icon pixel (`px/`) cho UI và vật phẩm |
| `fx/` | `sprites/` sheet hiệu ứng, `particles/` chấm/khói, `materials/` |
| `ui/` | khung, nút (`px/`, `svg/`), `hud/` |
| `audio/sfx/` | âm thanh |
| `fonts/`, `palette/`, `data/` | phông, bảng màu `lilchef.hex`, dữ liệu |

Đồ cũ không dùng: `archive/` (Godot bỏ qua). Bản trước khi dọn: git tag `backup-hd2d`.
Tìm asset thừa: `python tools/maint/find_unused.py out.json` (kiểm cả load động, nhưng vẫn soát tay trước khi chuyển).
