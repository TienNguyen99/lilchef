// Cảnh báo kỹ năng quái trên mặt đất: vòng tròn / vòng khuyên / đường thẳng / hình quạt.
// Đọc chung: viền đỏ sáng = vùng nguy hiểm; phần tô lan dần (progress 0 -> 1) = còn bao lâu;
// viền là băng trắng đen chạy dọc mép (nhìn rõ trên mọi nền); 25% cuối viền dày ra, chạy nhanh, chớp đỏ-trắng = sắp nổ;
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
	float inside = aastep(0.0, edge_d);
	if (inside <= 0.0) {
		discard;
	}
	// toạ độ chạy dọc viền (mét) cho băng trắng đen
	vec2 cc = (uvq - 0.5) * 2.0;
	float along = shape == 2 ? (w.x + w.y) : atan(cc.y, cc.x) * size.x * 0.5;
	if (shape == 3) along = (abs(atan(cc.y, cc.x)) + 1.0) * length(cc) * size.x * 0.5;   // quạt: chạy cả cạnh thẳng lẫn cung
	// sắp nổ (25% thời gian cuối): viền dày ra, băng chạy nhanh, chớp đỏ-trắng
	float near = smoothstep(0.75, 1.0, progress);
	float band = mix(0.18, 0.3, near);
	if (pixel_density > 0.0) band = max(band, 3.0 / pixel_density);
	float rim = 1.0 - aastep(band, edge_d);
	float tape = step(0.5, fract((along + edge_d) * 2.2 - TIME * mix(1.2, 7.0, near)));
	vec3 rim_col = mix(vec3(0.07, 0.05, 0.08), vec3(1.0), tape);   // băng trắng đen
	float blink = near * step(0.5, fract(TIME * mix(3.0, 12.0, near)));
	rim_col = mix(rim_col, mix(color.rgb * 1.4, vec3(1.0), tape), blink);
	// trong vòng: chỉ một màu, phần tô lan dần đậm hơn
	vec3 base = color.rgb;
	float a = mix(0.18, 0.45, fill) + 0.12 * near * (0.5 + 0.5 * sin(TIME * 30.0));
	vec3 col = mix(base * 0.85, base * 1.2, fill);
	col = mix(col, rim_col, rim);
	a = max(a, rim * 0.95);
	col = mix(col, vec3(1.0), flash);
	a = mix(a, 0.9, flash);
	ALBEDO = col;
	ALPHA = a * fade * inside;
}
