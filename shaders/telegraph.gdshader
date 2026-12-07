// Cảnh báo kỹ năng quái trên mặt đất: vòng tròn / vòng khuyên / đường thẳng / hình quạt.
// Đọc chung: viền đỏ sáng = vùng nguy hiểm; phần tô lan dần (progress 0 -> 1) = còn bao lâu;
// viền: nét màu + nét tối mảnh + vạch đứt trắng trôi chậm; 25% cuối vạch đứt khép thành vòng trắng liền = sắp nổ (không chớp);
// flash = chớp trắng lúc trúng đòn. Dùng chung cho mọi quái/boss, chỉ đổi màu.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform int shape = 0;              // 0 tròn, 1 khuyên, 2 đường thẳng, 3 quạt
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color : source_color = vec4(1.0, 0.25, 0.12, 1.0);
uniform float inner = 0.45;         // vòng khuyên: bán kính trong (0..1)
uniform float half_angle = 0.6;     // quạt: nửa góc (radian)
uniform vec2 size = vec2(4.0, 4.0); // kích thước thật (mét) để vạch chéo đều nhau
/** 0 = mịn; > 0 = vẽ kiểu pixel (số pixel trên 1 mét) */
uniform float pixel_density = 0.0;

// bước mịn (khử răng cưa) thay cho step()
float aastep(float edge, float x) {
	if (pixel_density > 0.0) {
		return step(edge, x);   // kiểu pixel: mép cứng
	}
	float w = max(fwidth(x), 0.0001);
	return smoothstep(edge - w, edge + w, x);
}

void fragment() {
	vec2 uvq = UV;
	if (pixel_density > 0.0) {
		uvq = floor(UV * size * pixel_density) / (size * pixel_density);
	}
	vec2 w = uvq * size;
	float edge_d = 1.0;   // khoảng cách tới viền (mét), âm = ngoài vùng
	float fill = 0.0;     // 1 = phần đã tô

	if (shape == 2) {
		// đường thẳng: UV.x = dọc theo chiều dài (từ boss ra), UV.y = bề ngang
		edge_d = min(min(w.y, size.y - w.y), min(w.x, size.x - w.x) * 2.0);
		fill = 1.0 - aastep(progress, uvq.x);
	} else {
		vec2 c = (uvq - 0.5) * 2.0;           // -1..1
		float r = length(c);
		float R = size.x * 0.5;
		edge_d = (1.0 - r) * R;
		if (shape == 1) {
			edge_d = min(edge_d, (r - inner) * R);
			// khuyên: tô từ ngoài vào trong
			fill = aastep(1.0 - (1.0 - inner) * progress, r);
		} else if (shape == 3) {
			// quạt mở về phía +x của UV (đầu quạt ở tâm)
			float a = abs(atan(c.y, c.x));
			edge_d = min(edge_d, (half_angle - a) * r * R);
			fill = 1.0 - aastep(progress, r);
		} else {
			// tròn: tô từ viền vào tâm
			fill = aastep(1.0 - progress, r);
		}
	}
	if (shape == 2) {
		// đường thẳng: không tô cả tấm (nhiều con cùng lao thì chồng chéo rối mắt)
		// -> hàng mũi tên >>> ô pixel dọc tâm đường, sáng dần từ gốc theo progress, vạch chặn ở cuối
		float pxm = pixel_density > 0.0 ? 1.0 / pixel_density : 0.072;
		vec2 q = floor(w / pxm) * pxm;
		float cy = abs(q.y - size.y * 0.5);
		float hw = size.y * 0.5;
		float per = 0.55;
		float ch = fract((q.x + cy * 0.9) / per);
		float arrow = step(ch, 0.22) * step(cy, hw * 0.75) * step(0.15, q.x) * step(q.x, size.x - 0.2);
		float cap = step(size.x - 0.2, q.x) * step(q.x, size.x - 0.2 + pxm * 2.0) * step(cy, hw * 0.85);
		float lit = step(q.x / size.x, progress);
		float m = max(arrow, cap);
		if (m <= 0.0 && flash <= 0.0) { discard; }
		vec3 lc = mix(color.rgb, vec3(1.0, 0.95, 0.85), step(0.75, progress) * lit);
		float la = m * mix(0.28, 0.95, lit);
		// trúng: vệt sáng mảnh dọc tâm, tắt nhanh
		float streak = step(cy, pxm * 1.5) * flash;
		ALBEDO = mix(lc, vec3(1.0), streak);
		ALPHA = max(la, streak * 0.9) * fade;
		if (ALPHA <= 0.01) { discard; }
	} else {
	float inside = aastep(0.0, edge_d);
	if (inside <= 0.0) {
		discard;
	}
	// toạ độ chạy dọc viền (mét) cho băng trắng đen
	vec2 cc = (uvq - 0.5) * 2.0;
	float along = shape == 2 ? (w.x + w.y) : atan(cc.y, cc.x) * size.x * 0.5;
	if (shape == 3) along = (abs(atan(cc.y, cc.x)) + 1.0) * length(cc) * size.x * 0.5;   // quạt: chạy cả cạnh thẳng lẫn cung
	// Êm mắt: không nhấp nháy, không sọc chạy nhanh.
	// Viền ngoài = một nét màu cảnh báo + nét tối mảnh bên ngoài cho nổi trên mọi nền.
	// Ngay trong viền = vạch đứt trắng dài, trôi rất chậm. Sắp nổ (25% cuối): các vạch đứt dài ra,
	// khép lại thành vòng trắng liền -> đọc được "sắp nổ" mà không chớp.
	float near = smoothstep(0.75, 1.0, progress);
	float px = pixel_density > 0.0 ? 1.0 / pixel_density : 0.036;
	float outline = 1.0 - aastep(px, edge_d);                         // nét tối 1 px ngoài cùng
	float rim = 1.0 - aastep(px * 3.0, edge_d);                       // nét màu 3 px
	float dash_band = (1.0 - aastep(px * 5.0, edge_d)) * aastep(px * 3.0, edge_d);   // 2 px vạch trắng
	float duty = mix(0.55, 1.0, near);
	float dash = step(fract(along * 1.2 - TIME * 0.15), duty) * dash_band;
	// trong vòng: một màu nhạt, phần tô lan dần đậm vừa phải
	vec3 base = color.rgb;
	float a = mix(0.14, 0.32, fill);
	vec3 col = mix(base * 0.9, base * 1.1, fill);
	col = mix(col, base * 1.25, rim);
	col = mix(col, vec3(1.0), dash * 0.9);
	col = mix(col, vec3(0.08, 0.05, 0.08), outline);
	a = max(a, max(rim * 0.95, dash * 0.85));
	// nổ: chỉ viền loé trắng, phần trong chỉ sáng lên nhẹ (trước cả tấm trắng đặc)
	col = mix(col, vec3(1.0), flash * max(rim, 0.25));
	a = max(a, flash * max(rim * 0.95, 0.35));
	ALBEDO = col;
	ALPHA = a * fade * inside;
	}
}
