# Cân bằng chiến đấu (2026-12-03)

Mục tiêu: ván dài và khó hơn. Đo bằng `--auto-swing --dmg-log` (in sát thương và máu quái mỗi nhát).

## Số liệu trước khi sửa
- Nhát chém gốc (player.tscn): 10 / 12 / 25 cho 3 nhát combo; Dao Phay nhân 0.8 / 0.8 / 1.3.
- Sức mạnh đầu ván (save đang chơi): +47% (DPS +15+5×cấp menu, món đã nếm, khay khởi đầu).
- Máu quái thường 30-55, tinh anh x9-10, boss x55, vùng sau x1.6-4.0.
- Kết quả: quái thường chết sau 1-3 nhát, tinh anh vài nhát (dấu thái Dao Phay nổ x2.5 + lan x1.2).

## Đã đổi
- Máu mọi quái x2.2 (`HP_SCALE` trong horde_manager): quái thường 66-121 → 4-6 nhát; tinh anh ~600-1100 → khoảng 20-35 nhát với build đầu ván.
- Dấu thái Dao Phay: nổ x1.8 (cũ x2.5), lan x0.8 (cũ x1.2).
- Món đã nếm: +1% mỗi món, tối đa +15% (cũ không giới hạn, save đang có 22 món).

## Mục tiêu tham chiếu
| Thứ | Nhát chém để hạ (build đầu ván) |
|---|---|
| Quái thường vùng 1 | 4-6 |
| Tinh anh vùng 1 | 20-35 |
| Boss vùng 1 | 60-90 giây đánh liên tục |

## Chưa làm
- Quái gây sát thương theo loại (tinh anh / boss đánh mạnh hơn), hiện mọi đòn chạm trừ 1 HP.
- Khiên ban đầu: 2 tấm (BASE_ARMOR), mỗi tấm chặn trọn 1 đòn, hồi sau 8 giây.
- Rà lại sát thương món (nổ, sét, lửa) theo cùng thước đo.
