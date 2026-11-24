# Lilchef

Game hack-and-slash HD-2D (Godot 4.7): đầu bếp thợ săn chém bầy quái nguyên liệu rồi nấu chiến lợi phẩm thành món ăn để mạnh lên. Chơi được 1–4 người.

- **Tài liệu thiết kế:** [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md)
- **Trang showcase** (ý tưởng, gameplay, dữ liệu lọc theo ID): [docs/showcase/index.html](docs/showcase/index.html)
  - Bật GitHub Pages (Settings → Pages → nhánh `main`, thư mục `/ (root)`), rồi mở `https://<tên>.github.io/<repo>/`.
  - Dữ liệu nằm trong `docs/showcase/data.js`. Mục đã có trong game dùng đúng ID trong code.

## Chạy game

```powershell
& "D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path D:\lilchef
```

Cờ thử (thêm sau `--`): `--run` vào thẳng chuyến săn · `--god` bất tử · `--trees` luôn có cây nguyên liệu ·
`--chop-test` tự chặt cây · `--auto-doors` tự đi qua cổng · `--go-north` ưu tiên cổng bắc ·
`--boss-first` đi thẳng tới boss · `--perf-log` in hiệu năng.

Ví dụ: `... --path D:\lilchef res://scenes/horde_test.tscn -- --run --trees --chop-test`

## Cấu trúc

| Thư mục | Nội dung |
|---|---|
| `scripts/horde` | bầy quái (hàng trăm con), combo vũ khí, Món Chớp Nhoáng |
| `scripts/run` | vùng đất ngoài trời: khu, cổng, cây nguyên liệu, boss |
| `scripts/village` | làng, xây nhà, giá dụng cụ |
| `scripts/world` | cây, bụi, cỏ, khói, đom đóm |
| `shaders` | cỏ lay gió, nền cỏ, sprite bầy quái |
| `docs` | thiết kế + showcase |
