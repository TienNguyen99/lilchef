# Mô tả hình dáng vũ khí (155 món) cho Nano Banana

Sinh bởi tools/gen_weapon_art.py từ docs/weapon_tree.md. Mỗi món: dáng của dòng + chất liệu nguyên tố (T2)
+ dấu ấn huyền thoại (T1). Bậc 4 sắt thô -> bậc 1 huyền thoại.

## Cách dùng

- Chép nguyên dòng **Prompt** vào Nano Banana. Phần đầu prompt (phong cách) giống nhau cho mọi món để cả bộ đồng bộ.
- **Icon** 32x32 như các icon vũ khí hiện có (assets/icons/px/weapon_*.png). Ảnh Nano Banana ra thường to hơn:
  thu nhỏ về 32x32 bằng nearest neighbor rồi khoá bảng màu; không bao giờ phóng to. Nền magenta để tách nền dễ.
- **Cầm tay** = dài bao nhiêu pixel khi nhân vật cầm trong thế giới (chiều dài thật / 0.036 m mỗi pixel).
  Hình cầm tay vẽ riêng ở đúng cỡ đó, không lấy icon phóng to hay thu nhỏ.
- Vẽ bậc 4 và bậc 3 trước, dùng làm ảnh tham chiếu khi vẽ T2 / T1 cùng dòng để giữ dáng.

Phong cách chung (đã nằm trong mỗi prompt):

> Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin.

## Slayer

### Hoanh Dao (bậc 4, icon 32x32, cầm tay dài 26 px)

Đao thẳng một lưỡi, sống dày, mũi vát chéo, chuôi tròn có vòng sắt ở đốc, quấn dây vải xám. Sắt thô, đơn giản, không trang trí.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a straight single-edged dao sabre, thick spine, clipped angled tip, ring pommel, grey cloth-wrapped grip, small disc guard; plain rough iron, simple, no ornament.
```

### Katana (bậc 3, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; well-forged steel, clean shapes, minimal ornament.
```

### Frost Katana (bậc 2, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; infused with its element, subtle glow on details.
```

### Glacier Katana (bậc 1, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Gai băng lớn mọc chĩa ra dọc lưỡi như sông băng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; large ice spikes jutting out along the blade like a glacier; legendary, ornate, small gold trim, clear glow.
```

### Winter Katana (bậc 1, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Đốc hình bông tuyết, chuôi quấn lông thú trắng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; snowflake-shaped pommel, white fur wrapped grip; legendary, ornate, small gold trim, clear glow.
```

### Storm Katana (bậc 2, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Katana (bậc 1, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Katana (bậc 1, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Blood Katana (bậc 2, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; infused with its element, subtle glow on details.
```

### Crimson Katana (bậc 1, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; red serrated edge, long red silk ribbon flowing from the grip; legendary, ornate, small gold trim, clear glow.
```

### Vampire Katana (bậc 1, icon 32x32, cầm tay dài 28 px)

Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Chắn tay hình cánh dơi, khấc nanh đôi gần mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; bat-wing guard, twin fang notches near the tip; legendary, ornate, small gold trim, clear glow.
```

### Twin Dao (bậc 3, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; well-forged steel, clean shapes, minimal ornament.
```

### Blood Twin Dao (bậc 2, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; infused with its element, subtle glow on details.
```

### Crimson Twin Dao (bậc 1, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; red serrated edge, long red silk ribbon flowing from the grip; legendary, ornate, small gold trim, clear glow.
```

### Vampire Twin Dao (bậc 1, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Chắn tay hình cánh dơi, khấc nanh đôi gần mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; bat-wing guard, twin fang notches near the tip; legendary, ornate, small gold trim, clear glow.
```

### Venom Twin Dao (bậc 2, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; infused with its element, subtle glow on details.
```

### Plague Twin Dao (bậc 1, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Lọ độc nhỏ gắn vào sống lưỡi, khói lục bốc nhẹ. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; small poison vials set into the spine, faint green mist rising; legendary, ornate, small gold trim, clear glow.
```

### Viper Twin Dao (bậc 1, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Con rắn kim loại quấn quanh chuôi, đốc là đầu rắn há miệng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; a metal snake coiled around the grip, open-mouthed snake head pommel; legendary, ornate, small gold trim, clear glow.
```

### Ember Twin Dao (bậc 2, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Twin Dao (bậc 1, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Twin Dao (bậc 1, icon 32x32, cầm tay dài 17 px)

Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

### Nodachi (bậc 3, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; well-forged steel, clean shapes, minimal ornament.
```

### Ember Nodachi (bậc 2, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Nodachi (bậc 1, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Nodachi (bậc 1, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

### Gale Nodachi (bậc 2, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; infused with its element, subtle glow on details.
```

### Cyclone Nodachi (bậc 1, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; blade twisted into a spiral like a wind drill, small whirlwind around the tip; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Nodachi (bậc 1, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; black meteorite stone in the pommel, falling-star streak along the blade; legendary, ornate, small gold trim, clear glow.
```

### Frost Nodachi (bậc 2, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; infused with its element, subtle glow on details.
```

### Glacier Nodachi (bậc 1, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Gai băng lớn mọc chĩa ra dọc lưỡi như sông băng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; large ice spikes jutting out along the blade like a glacier; legendary, ornate, small gold trim, clear glow.
```

### Winter Nodachi (bậc 1, icon 32x32, cầm tay dài 44 px)

Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Đốc hình bông tuyết, chuôi quấn lông thú trắng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; snowflake-shaped pommel, white fur wrapped grip; legendary, ornate, small gold trim, clear glow.
```

## Guardian

### Greatsword (bậc 4, icon 32x32, cầm tay dài 39 px)

Đại kiếm thẳng hai lưỡi bản to, chắn tay ngang dày, rãnh máu giữa lưỡi, đốc nặng. Sắt thô, đơn giản, không trang trí.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a broad straight double-edged greatsword, thick crossguard, central fuller, heavy pommel; plain rough iron, simple, no ornament.
```

### Bulwark Blade (bậc 3, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; well-forged steel, clean shapes, minimal ornament.
```

### Frost Bulwark Blade (bậc 2, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; infused with its element, subtle glow on details.
```

### Glacier Bulwark Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Gai băng lớn mọc chĩa ra dọc lưỡi như sông băng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; large ice spikes jutting out along the blade like a glacier; legendary, ornate, small gold trim, clear glow.
```

### Winter Bulwark Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Đốc hình bông tuyết, chuôi quấn lông thú trắng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; snowflake-shaped pommel, white fur wrapped grip; legendary, ornate, small gold trim, clear glow.
```

### Storm Bulwark Blade (bậc 2, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Bulwark Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Bulwark Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Gale Bulwark Blade (bậc 2, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; infused with its element, subtle glow on details.
```

### Cyclone Bulwark Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; blade twisted into a spiral like a wind drill, small whirlwind around the tip; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Bulwark Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; black meteorite stone in the pommel, falling-star streak along the blade; legendary, ornate, small gold trim, clear glow.
```

### Berserker Blade (bậc 3, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; well-forged steel, clean shapes, minimal ornament.
```

### Ember Berserker Blade (bậc 2, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Berserker Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Berserker Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

### Blood Berserker Blade (bậc 2, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; infused with its element, subtle glow on details.
```

### Crimson Berserker Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; red serrated edge, long red silk ribbon flowing from the grip; legendary, ornate, small gold trim, clear glow.
```

### Vampire Berserker Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Chắn tay hình cánh dơi, khấc nanh đôi gần mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; bat-wing guard, twin fang notches near the tip; legendary, ornate, small gold trim, clear glow.
```

### Storm Berserker Blade (bậc 2, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Berserker Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Berserker Blade (bậc 1, icon 32x32, cầm tay dài 39 px)

Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Tower Cleaver (bậc 3, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; well-forged steel, clean shapes, minimal ornament.
```

### Gale Tower Cleaver (bậc 2, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; infused with its element, subtle glow on details.
```

### Cyclone Tower Cleaver (bậc 1, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; blade twisted into a spiral like a wind drill, small whirlwind around the tip; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Tower Cleaver (bậc 1, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; black meteorite stone in the pommel, falling-star streak along the blade; legendary, ornate, small gold trim, clear glow.
```

### Venom Tower Cleaver (bậc 2, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; infused with its element, subtle glow on details.
```

### Plague Tower Cleaver (bậc 1, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Lọ độc nhỏ gắn vào sống lưỡi, khói lục bốc nhẹ. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; small poison vials set into the spine, faint green mist rising; legendary, ornate, small gold trim, clear glow.
```

### Viper Tower Cleaver (bậc 1, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Con rắn kim loại quấn quanh chuôi, đốc là đầu rắn há miệng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; a metal snake coiled around the grip, open-mouthed snake head pommel; legendary, ornate, small gold trim, clear glow.
```

### Ember Tower Cleaver (bậc 2, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Tower Cleaver (bậc 1, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Tower Cleaver (bậc 1, icon 32x32, cầm tay dài 42 px)

Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

## Breaker

### Spear (bậc 4, icon 32x32, cầm tay dài 56 px)

Giáo cán dài thẳng, mũi lá liễu, chụp sắt ở gốc mũi, tua vải ngắn. Sắt thô, đơn giản, không trang trí.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a long straight spear, leaf-shaped spearhead, iron socket collar, short cloth tassel under the head; plain rough iron, simple, no ornament.
```

### Harpoon (bậc 3, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; well-forged steel, clean shapes, minimal ornament.
```

### Storm Harpoon (bậc 2, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Harpoon (bậc 1, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Harpoon (bậc 1, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Frost Harpoon (bậc 2, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; infused with its element, subtle glow on details.
```

### Glacier Harpoon (bậc 1, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Gai băng lớn mọc chĩa ra dọc lưỡi như sông băng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; large ice spikes jutting out along the blade like a glacier; legendary, ornate, small gold trim, clear glow.
```

### Winter Harpoon (bậc 1, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Đốc hình bông tuyết, chuôi quấn lông thú trắng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; snowflake-shaped pommel, white fur wrapped grip; legendary, ornate, small gold trim, clear glow.
```

### Venom Harpoon (bậc 2, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; infused with its element, subtle glow on details.
```

### Plague Harpoon (bậc 1, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Lọ độc nhỏ gắn vào sống lưỡi, khói lục bốc nhẹ. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; small poison vials set into the spine, faint green mist rising; legendary, ornate, small gold trim, clear glow.
```

### Viper Harpoon (bậc 1, icon 32x32, cầm tay dài 53 px)

Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Con rắn kim loại quấn quanh chuôi, đốc là đầu rắn há miệng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; a metal snake coiled around the grip, open-mouthed snake head pommel; legendary, ornate, small gold trim, clear glow.
```

### Lance (bậc 3, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; well-forged steel, clean shapes, minimal ornament.
```

### Ember Lance (bậc 2, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Lance (bậc 1, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Lance (bậc 1, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

### Gale Lance (bậc 2, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; infused with its element, subtle glow on details.
```

### Cyclone Lance (bậc 1, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; blade twisted into a spiral like a wind drill, small whirlwind around the tip; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Lance (bậc 1, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; black meteorite stone in the pommel, falling-star streak along the blade; legendary, ornate, small gold trim, clear glow.
```

### Blood Lance (bậc 2, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; infused with its element, subtle glow on details.
```

### Crimson Lance (bậc 1, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; red serrated edge, long red silk ribbon flowing from the grip; legendary, ornate, small gold trim, clear glow.
```

### Vampire Lance (bậc 1, icon 32x32, cầm tay dài 58 px)

Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Chắn tay hình cánh dơi, khấc nanh đôi gần mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; bat-wing guard, twin fang notches near the tip; legendary, ornate, small gold trim, clear glow.
```

### Glaive (bậc 3, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; well-forged steel, clean shapes, minimal ornament.
```

### Gale Glaive (bậc 2, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; infused with its element, subtle glow on details.
```

### Cyclone Glaive (bậc 1, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; blade twisted into a spiral like a wind drill, small whirlwind around the tip; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Glaive (bậc 1, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; black meteorite stone in the pommel, falling-star streak along the blade; legendary, ornate, small gold trim, clear glow.
```

### Storm Glaive (bậc 2, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Glaive (bậc 1, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Glaive (bậc 1, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Ember Glaive (bậc 2, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Glaive (bậc 1, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Glaive (bậc 1, icon 32x32, cầm tay dài 56 px)

Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

## Hexer

### Throwing Knives (bậc 4, icon 32x32, cầm tay dài 7 px)

Ba phi đao lá liễu không chắn tay, đuôi có vòng, xếp hình quạt. Sắt thô, đơn giản, không trang trí.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three leaf-shaped throwing knives fanned out, no guards, ring at each pommel; plain rough iron, simple, no ornament.
```

### Serpent Knives (bậc 3, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; well-forged steel, clean shapes, minimal ornament.
```

### Venom Serpent Knives (bậc 2, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; infused with its element, subtle glow on details.
```

### Plague Serpent Knives (bậc 1, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Lọ độc nhỏ gắn vào sống lưỡi, khói lục bốc nhẹ. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; small poison vials set into the spine, faint green mist rising; legendary, ornate, small gold trim, clear glow.
```

### Viper Serpent Knives (bậc 1, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Con rắn kim loại quấn quanh chuôi, đốc là đầu rắn há miệng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; a metal snake coiled around the grip, open-mouthed snake head pommel; legendary, ornate, small gold trim, clear glow.
```

### Blood Serpent Knives (bậc 2, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; infused with its element, subtle glow on details.
```

### Crimson Serpent Knives (bậc 1, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; red serrated edge, long red silk ribbon flowing from the grip; legendary, ornate, small gold trim, clear glow.
```

### Vampire Serpent Knives (bậc 1, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Chắn tay hình cánh dơi, khấc nanh đôi gần mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; bat-wing guard, twin fang notches near the tip; legendary, ornate, small gold trim, clear glow.
```

### Storm Serpent Knives (bậc 2, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Serpent Knives (bậc 1, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Serpent Knives (bậc 1, icon 32x32, cầm tay dài 8 px)

Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three wavy serpentine kris-style throwing knives fanned out; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Frost Kunai (bậc 3, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; well-forged steel, clean shapes, minimal ornament.
```

### Frost Frost Kunai (bậc 2, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; infused with its element, subtle glow on details.
```

### Glacier Frost Kunai (bậc 1, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Gai băng lớn mọc chĩa ra dọc lưỡi như sông băng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; large ice spikes jutting out along the blade like a glacier; legendary, ornate, small gold trim, clear glow.
```

### Winter Frost Kunai (bậc 1, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh. Đốc hình bông tuyết, chuôi quấn lông thú trắng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel; snowflake-shaped pommel, white fur wrapped grip; legendary, ornate, small gold trim, clear glow.
```

### Gale Frost Kunai (bậc 2, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; infused with its element, subtle glow on details.
```

### Cyclone Frost Kunai (bậc 1, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; blade twisted into a spiral like a wind drill, small whirlwind around the tip; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Frost Kunai (bậc 1, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi. Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip; black meteorite stone in the pommel, falling-star streak along the blade; legendary, ornate, small gold trim, clear glow.
```

### Venom Frost Kunai (bậc 2, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; infused with its element, subtle glow on details.
```

### Plague Frost Kunai (bậc 1, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Lọ độc nhỏ gắn vào sống lưỡi, khói lục bốc nhẹ. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; small poison vials set into the spine, faint green mist rising; legendary, ornate, small gold trim, clear glow.
```

### Viper Frost Kunai (bậc 1, icon 32x32, cầm tay dài 7 px)

Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt. Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh. Con rắn kim loại quấn quanh chuôi, đốc là đầu rắn há miệng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out; dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard; a metal snake coiled around the grip, open-mouthed snake head pommel; legendary, ornate, small gold trim, clear glow.
```

### Chakram (bậc 3, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; well-forged steel, clean shapes, minimal ornament.
```

### Storm Chakram (bậc 2, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; infused with its element, subtle glow on details.
```

### Thunder Chakram (bậc 1, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling; legendary, ornate, small gold trim, clear glow.
```

### Tempest Chakram (bậc 1, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi. Vòng điện xoáy bao quanh lưỡi, tua rua bay. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip; swirling static rings around the blade, flying tassels; legendary, ornate, small gold trim, clear glow.
```

### Ember Chakram (bậc 2, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; infused with its element, subtle glow on details.
```

### Inferno Chakram (bậc 1, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; real flames flaring from the tip, flame-shaped guard; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Chakram (bậc 1, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen. Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap; guard shaped like fiery bird wings, gold-orange feather at the pommel; legendary, ornate, small gold trim, clear glow.
```

### Blood Chakram (bậc 2, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; infused with its element, subtle glow on details.
```

### Crimson Chakram (bậc 1, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; red serrated edge, long red silk ribbon flowing from the grip; legendary, ornate, small gold trim, clear glow.
```

### Vampire Chakram (bậc 1, icon 32x32, cầm tay dài 8 px)

Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng. Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép. Chắn tay hình cánh dơi, khấc nanh đôi gần mũi. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim; deep crimson steel, deep blood groove, red cord wrap, red streak along the edge; bat-wing guard, twin fang notches near the tip; legendary, ornate, small gold trim, clear glow.
```

## Controller

### Alchemist Flasks (bậc 4, icon 32x32, cầm tay dài 6 px)

Bình thuỷ tinh bầu tròn cổ dài, nút bần, dây buộc cổ, chất lỏng bên trong. Sắt thô, đơn giản, không trang trí.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round-bellied glass alchemy flask with a long neck, cork stopper, cord tied at the neck, liquid inside; plain rough iron, simple, no ornament.
```

### Apothecary (bậc 3, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; well-forged steel, clean shapes, minimal ornament.
```

### Frost Apothecary (bậc 2, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng xanh băng, thành bình đóng sương giá. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; icy blue liquid, frost forming on the glass; infused with its element, subtle glow on details.
```

### Glacier Apothecary (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng xanh băng, thành bình đóng sương giá. Băng nhọn mọc phủ quanh thân bình. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; icy blue liquid, frost forming on the glass; sharp ice spikes growing around the flask; legendary, ornate, small gold trim, clear glow.
```

### Winter Apothecary (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng xanh băng, thành bình đóng sương giá. Nút hình bông tuyết, quấn lông thú trắng. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; icy blue liquid, frost forming on the glass; snowflake-shaped stopper, white fur wrap; legendary, ornate, small gold trim, clear glow.
```

### Venom Apothecary (bậc 2, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng lục sệt, bọt khí, nhãn đầu lâu. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; thick green liquid with bubbles, skull label; infused with its element, subtle glow on details.
```

### Plague Apothecary (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng lục sệt, bọt khí, nhãn đầu lâu. Đầu lâu lớn trên thân, khói lục tràn ra. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; thick green liquid with bubbles, skull label; large skull on the body, green mist spilling out; legendary, ornate, small gold trim, clear glow.
```

### Viper Apothecary (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng lục sệt, bọt khí, nhãn đầu lâu. Rắn kim loại quấn quanh bình, đầu rắn là nút. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; thick green liquid with bubbles, skull label; a metal snake coiled around it, snake head as the stopper; legendary, ornate, small gold trim, clear glow.
```

### Gale Apothecary (bậc 2, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; swirling white cloudy liquid, a feather tied at the neck; infused with its element, subtle glow on details.
```

### Cyclone Apothecary (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình. Thân bình xoắn ốc, gió xoáy bên trong. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; swirling white cloudy liquid, a feather tied at the neck; spiral-twisted glass with a tiny whirlwind inside; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Apothecary (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải. Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình. Đá thiên thạch đen làm nút, vệt sao băng trên thân. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band; swirling white cloudy liquid, a feather tied at the neck; black meteorite stopper, falling-star streak on the glass; legendary, ornate, small gold trim, clear glow.
```

### Catalyst (bậc 3, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; well-forged steel, clean shapes, minimal ornament.
```

### Ember Catalyst (bậc 2, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; bubbling red-orange liquid, small flames at the mouth; infused with its element, subtle glow on details.
```

### Inferno Catalyst (bậc 1, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng. Lửa bùng cao khỏi miệng bình. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; bubbling red-orange liquid, small flames at the mouth; a tall flame bursting from the mouth; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Catalyst (bậc 1, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng. Lông vũ lửa cắm ở nút, hình chim phượng trên thân. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; bubbling red-orange liquid, small flames at the mouth; a fiery feather in the stopper, phoenix emblem on the body; legendary, ornate, small gold trim, clear glow.
```

### Storm Catalyst (bậc 2, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng tím xanh có tia điện bên trong, dây đồng quấn. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; violet-blue liquid with tiny sparks inside, copper wire wrap; infused with its element, subtle glow on details.
```

### Thunder Catalyst (bậc 1, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng tím xanh có tia điện bên trong, dây đồng quấn. Tia sét nhỏ phóng ra từ miệng bình. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; violet-blue liquid with tiny sparks inside, copper wire wrap; small lightning bolts arcing out of the mouth; legendary, ornate, small gold trim, clear glow.
```

### Tempest Catalyst (bậc 1, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng tím xanh có tia điện bên trong, dây đồng quấn. Vòng điện xoáy bao quanh bình. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; violet-blue liquid with tiny sparks inside, copper wire wrap; swirling static rings around the flask; legendary, ornate, small gold trim, clear glow.
```

### Venom Catalyst (bậc 2, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng lục sệt, bọt khí, nhãn đầu lâu. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; thick green liquid with bubbles, skull label; infused with its element, subtle glow on details.
```

### Plague Catalyst (bậc 1, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng lục sệt, bọt khí, nhãn đầu lâu. Đầu lâu lớn trên thân, khói lục tràn ra. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; thick green liquid with bubbles, skull label; large skull on the body, green mist spilling out; legendary, ornate, small gold trim, clear glow.
```

### Viper Catalyst (bậc 1, icon 32x32, cầm tay dài 6 px)

Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu. Chất lỏng lục sệt, bọt khí, nhãn đầu lâu. Rắn kim loại quấn quanh bình, đầu rắn là nút. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: two linked glass vials joined by brass rings, two different coloured liquids; thick green liquid with bubbles, skull label; a metal snake coiled around it, snake head as the stopper; legendary, ornate, small gold trim, clear glow.
```

### Bombardier (bậc 3, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Thép rèn tốt, đường nét rõ, hoạ tiết ít.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; well-forged steel, clean shapes, minimal ornament.
```

### Ember Bombardier (bậc 2, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; bubbling red-orange liquid, small flames at the mouth; infused with its element, subtle glow on details.
```

### Inferno Bombardier (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng. Lửa bùng cao khỏi miệng bình. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; bubbling red-orange liquid, small flames at the mouth; a tall flame bursting from the mouth; legendary, ornate, small gold trim, clear glow.
```

### Phoenix Bombardier (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng. Lông vũ lửa cắm ở nút, hình chim phượng trên thân. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; bubbling red-orange liquid, small flames at the mouth; a fiery feather in the stopper, phoenix emblem on the body; legendary, ornate, small gold trim, clear glow.
```

### Gale Bombardier (bậc 2, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; swirling white cloudy liquid, a feather tied at the neck; infused with its element, subtle glow on details.
```

### Cyclone Bombardier (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình. Thân bình xoắn ốc, gió xoáy bên trong. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; swirling white cloudy liquid, a feather tied at the neck; spiral-twisted glass with a tiny whirlwind inside; legendary, ornate, small gold trim, clear glow.
```

### Skyfall Bombardier (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình. Đá thiên thạch đen làm nút, vệt sao băng trên thân. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; swirling white cloudy liquid, a feather tied at the neck; black meteorite stopper, falling-star streak on the glass; legendary, ornate, small gold trim, clear glow.
```

### Blood Bombardier (bậc 2, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng đỏ thẫm, nút sáp đỏ nhỏ giọt. Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; dark crimson liquid, red wax seal dripping; infused with its element, subtle glow on details.
```

### Crimson Bombardier (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng đỏ thẫm, nút sáp đỏ nhỏ giọt. Dải lụa đỏ dài buộc cổ bình. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; dark crimson liquid, red wax seal dripping; a long red silk ribbon tied at the neck; legendary, ornate, small gold trim, clear glow.
```

### Vampire Bombardier (bậc 1, icon 32x32, cầm tay dài 6 px)

Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh. Chất lỏng đỏ thẫm, nút sáp đỏ nhỏ giọt. Nắp hình cánh dơi, hai nanh nhỏ. Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ.

```
Pixel art game weapon icon, a single item, standing upright, front view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin. Canvas 32x32 pixels. The weapon: a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it; dark crimson liquid, red wax seal dripping; bat-wing cap with two small fangs; legendary, ornate, small gold trim, clear glow.
```
