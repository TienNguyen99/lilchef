// Cảnh báo kỹ năng quái trên mặt đất: vòng tròn / vòng khuyên / đường thẳng / hình quạt.
// Đọc chung: viền đỏ sáng = vùng nguy hiểm; phần tô lan dần (progress 0 -> 1) = còn bao lâu;
// vạch chéo chạy chậm để nhìn rõ trên cỏ lẫn đá; flash = chớp trắng lúc trúng đòn.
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
uniform float pixel_density = 14.0;

float stripes(vec2 w) {
	return step(0.5, fract((w.x + w.y) * 1.4 - TIME * 0.9));
}

void fragment() {
	// lượng tử hoá theo pixel thế giới cho hợp pixel art
	vec2 uvq = floor(UV * size * pixel_density) / (size * pixel_density);
	vec2 w = uvq * size;
	float inside = 0.0;   // 1 = trong vùng
	float edge_d = 1.0;   // khoảng cách tới viền (mét)
	float fill = 0.0;     // 1 = phần đã tô

	if (shape == 2) {
		// đường thẳng: UV.x = dọc theo chiều dài (từ boss ra), UV.y = bề ngang
		inside = 1.0;
		edge_d = min(min(w.y, size.y - w.y), min(w.x, size.x - w.x) * 2.0);
		fill = step(uvq.x, progress);
	} else {
		vec2 c = (uvq - 0.5) * 2.0;           // -1..1
		float r = length(c);
		float R = size.x * 0.5;
		inside = step(r, 1.0);
		edge_d = (1.0 - r) * R;
		if (shape == 1) {
			inside *= step(inner, r);
			edge_d = min(edge_d, (r - inner) * R);
			// khuyên: tô từ ngoài vào trong
			fill = step(1.0 - (1.0 - inner) * progress, r);
		} else if (shape == 3) {
			// quạt mở về phía +x của UV (đầu quạt ở tâm)
			float a = abs(atan(c.y, c.x));
			inside *= step(a, half_angle);
			edge_d = min(edge_d, (half_angle - a) * r * R);
			fill = step(r, progress);
		} else {
			// tròn: tô từ viền vào tâm
			fill = step(1.0 - progress, r);
		}
	}
	if (inside < 0.5) {
		discard;
	}
	float rim = 1.0 - smoothstep(0.0, 0.16, edge_d);
	float st = stripes(w);
	vec3 base = color.rgb;
	float a = 0.16 + 0.10 * st;                 // nền mờ có vạch chéo
	a = mix(a, 0.42 + 0.08 * st, fill);          // phần đã tô đậm hơn
	vec3 col = mix(base * 0.85, base * 1.25, fill);
	// viền sáng, nhấp nháy nhanh dần khi sắp trúng
	float pulse = 0.75 + 0.25 * sin(TIME * mix(8.0, 26.0, progress));
	col = mix(col, vec3(1.0, 0.85, 0.7) * 1.6, rim * pulse);
	a = max(a, rim * 0.95);
	// mép tô đang chạy: một dải sáng mảnh
	col = mix(col, vec3(1.0), flash);
	a = mix(a, 0.9, flash);
	ALBEDO = col;
	ALPHA = a * fade;
}
