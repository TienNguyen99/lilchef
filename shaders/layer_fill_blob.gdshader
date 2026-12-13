// Cây / bụi / đá cho layer fill, vẽ tay mượt: tán vỏ sò có viền mực, các vòng sáng tối lồng nhau,
// nắng từ trên-trái. shadow = true: chỉ vẽ bóng mờ cùng hình (đặt ở lớp dưới, dịch xuống-phải).
shader_type canvas_item;

uniform float seed = 1.0;
uniform float bumps = 11.0;        // số vỏ sò quanh mép
uniform float bump_amp = 0.07;
uniform int rings = 2;             // số vòng lồng bên trong (0 = đá)
uniform vec3 col_dark : source_color = vec3(0.16, 0.36, 0.19);
uniform vec3 col_mid : source_color = vec3(0.27, 0.52, 0.25);
uniform vec3 col_light : source_color = vec3(0.42, 0.68, 0.32);
uniform vec3 col_ink : source_color = vec3(0.07, 0.15, 0.08);
uniform float line_w = 0.025;      // bề dày viền theo bán kính
uniform float curl_scale = 6.0;    // số lọn xoăn theo đường kính
uniform bool shadow = false;
uniform float shadow_alpha = 0.32;

float edge_r(float an, float ph, float amp, float n) {
	float base = 0.84 + 0.05 * sin(3.0 * an + seed) + 0.03 * sin(5.0 * an + seed * 2.3);
	return base + amp * sqrt(abs(sin(an * n * 0.5 + ph)));
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float an = atan(q.y, q.x);
	float r = length(q);
	float R = edge_r(an, seed, bump_amp, bumps) * 0.92;
	float aa = fwidth(r) * 1.2;
	float inside = 1.0 - smoothstep(R - aa, R + aa, r);
	if (shadow) {
		COLOR = vec4(0.03, 0.10, 0.06, shadow_alpha * (1.0 - smoothstep(R - 0.08, R + 0.04, r)));
	} else {
		// sáng dần về phía trên-trái
		float lit = clamp(0.5 - dot(q, vec2(0.55, 0.65)) * 0.6, 0.0, 1.0);
		vec3 c = mix(col_dark, col_mid, smoothstep(0.25, 0.65, lit));
		float line = 1.0 - smoothstep(line_w - aa, line_w + aa, abs(r - R));
		for (int i = 1; i <= rings; i++) {
			float k = 1.0 - float(i) * 0.3;
			vec2 qi = q + vec2(0.12, 0.14) * float(i);     // các vòng trong lệch về phía nắng
			float ri = length(qi);
			float ai = atan(qi.y, qi.x);
			float Ri = edge_r(ai, seed * 1.7 + float(i) * 2.1, bump_amp * 0.9, bumps - float(i) * 2.0) * 0.92 * k;
			float inn = 1.0 - smoothstep(Ri - aa, Ri + aa, ri);
			c = mix(c, i == rings ? col_light : mix(col_mid, col_light, 0.45), inn);
			// nét vòng trong chỉ vẽ nửa dưới-phải (như nét bút vẽ tay)
			float half_side = smoothstep(-0.2, 0.4, dot(normalize(qi), vec2(0.6, 0.8)));
			line = max(line, (1.0 - smoothstep(line_w * 0.7 - aa, line_w * 0.7 + aa, abs(ri - Ri))) * half_side * 0.8);
		}
		// lọn xoăn nhỏ khắp tán (kiểu súp lơ): mỗi ô voronoi một cung tối ở nửa dưới-phải
		if (rings > 0) {
			vec2 g = q * curl_scale;
			vec2 gi = floor(g);
			float f1 = 9.0;
			vec2 site = vec2(0.0);
			for (int y = -1; y <= 1; y++)
				for (int x = -1; x <= 1; x++) {
					vec2 cc = gi + vec2(float(x), float(y));
					vec2 st = cc + 0.5 + (fract(sin(vec2(dot(cc, vec2(127.1, 311.7)), dot(cc, vec2(269.5, 183.3))) + seed) * 43758.5) - 0.5) * 0.7;
					float d = length(g - st);
					if (d < f1) { f1 = d; site = st; }
				}
			vec2 dir = g - site;
			float side = smoothstep(-0.1, 0.5, dot(normalize(dir + 1e-4), vec2(0.6, 0.8)));
			c *= 1.0 - 0.18 * smoothstep(0.15, 0.5, f1) * side;
			float aw = fwidth(f1) * 1.2;
			float arc = 1.0 - smoothstep(0.045 - aw, 0.045 + aw, abs(f1 - 0.48));
			line = max(line, arc * side * 0.55 * smoothstep(R - 0.02, R - 0.12, r));
		}
		c = mix(c, col_ink, line);
		COLOR = vec4(c, inside);
	}
}
