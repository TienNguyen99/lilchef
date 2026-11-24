// Vết phá hoại trên mặt đất sau đòn mạnh: đất cháy sém + vết nứt toả ra phát sáng,
// nguội dần (heat 1 -> 0) rồi mờ hẳn (fade 1 -> 0).
// Vẽ mịn (khử răng cưa): tia nứt ngoằn ngoèo, nhỏ dần về đầu, có nhánh rẽ, tâm vỡ vụn, quầng than hồng.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec3 glow : source_color = vec3(1.0, 0.45, 0.12);
uniform float seed = 0.0;
/** Số tia nứt chính */
uniform float cracks = 7.0;
/** Độ dày tia nứt ở gốc */
uniform float crack_width : hint_range(0.002, 0.08) = 0.028;
/** Độ ngoằn ngoèo */
uniform float jagged : hint_range(0.0, 1.0) = 0.55;
/** Độ đậm vết cháy sém */
uniform float soot : hint_range(0.0, 1.0) = 0.7;
/** Quầng sáng quanh vết nứt */
uniform float halo : hint_range(0.0, 2.0) = 0.5;
/** 0 = mịn; > 0 = vẽ kiểu pixel (số pixel trên 1 mét) */
uniform float pixel_density = 0.0;
uniform float radius_m = 2.0;

float hash1(float n) { return fract(sin(n * 91.345 + seed * 13.1) * 47453.53); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 7.7) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += vnoise(p) * a;
		p = p * 2.1 + vec2(1.3, 7.1);
		a *= 0.5;
	}
	return s;
}

// khoảng cách (đơn vị UV) tới tia nứt gần nhất trong một bộ tia
// n = số tia, r0..r1 = tia chạy từ bán kính nào tới đâu, w0 = độ dày gốc, salt = khác nhau giữa các bộ
float ray_set(vec2 c, float r, float n, float r0, float len_min, float w0, float salt, out float tip) {
	float ang = atan(c.y, c.x) / 6.28318 + 0.5;
	// bẻ cong theo nhiễu: tia ngoằn ngoèo
	ang += (fbm(c * 3.0 + salt) - 0.5) * 0.08 * jagged;
	float k = ang * n + salt;
	float id = floor(k);
	float len = len_min + (1.0 - len_min) * hash1(id + salt * 3.0);
	float wig = (hash1(id + salt) - 0.5) * 0.3
			+ (vnoise(vec2(r * 9.0, id * 7.0 + salt)) - 0.5) * 0.9 * jagged
			+ (vnoise(vec2(r * 26.0, id * 3.0 + salt)) - 0.5) * 0.25 * jagged;
	float x = fract(k) - 0.5 - wig * 0.5;
	// đổi lệch góc ra khoảng cách thật (độ dài cung)
	float dist = abs(x) / n * 6.28318 * max(r, 0.02);
	tip = clamp((r - r0) / max(len - r0, 0.01), 0.0, 1.0);
	float inside = step(r0, r) * step(r, len);
	float w = w0 * mix(1.0, 0.15, tip);   // nhỏ dần về đầu tia
	return inside > 0.5 ? dist - w : 1.0;
}

// vỡ vụn quanh tâm (lưới đa giác)
float shatter(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash2(n + g), hash2(n + g + 17.0));
			vec2 rr = g + o - f;
			float d = dot(rr, rr);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return sqrt(d2) - sqrt(d1);
}

void fragment() {
	vec2 uv = UV;
	if (pixel_density > 0.0) {
		float g = radius_m * 2.0 * pixel_density;
		uv = floor(uv * g) / g;
	}
	vec2 c = (uv - 0.5) * 2.0;
	float r = length(c);
	if (r > 1.0) { discard; }

	// vết cháy sém: mép loang lổ theo nhiễu
	float edge = 0.62 + (fbm(c * 2.2 + seed) - 0.5) * 0.5;
	float burn = (1.0 - smoothstep(edge * 0.35, edge, r)) * soot;

	// ba bộ tia: chính, nhánh, nhánh nhỏ
	float t1;
	float t2;
	float t3;
	float d = ray_set(c, r, cracks, 0.04, 0.55, crack_width, 0.0, t1);
	d = min(d, ray_set(c, r, cracks * 1.7, 0.22, 0.35, crack_width * 0.6, 11.0, t2));
	d = min(d, ray_set(c, r, cracks * 2.9, 0.4, 0.5, crack_width * 0.35, 23.0, t3));
	// tâm vỡ vụn
	float sh = shatter(c * 6.0 + seed) / 6.0 - 0.004;
	d = min(d, mix(1.0, sh, 1.0 - smoothstep(0.15, 0.32, r)));

	float aa = max(fwidth(d), 0.0008);
	float crack = 1.0 - smoothstep(-aa, aa, d);
	float glow_d = max(d, 0.0);
	float hal = exp(-glow_d * 45.0) * halo * heat * (1.0 - r * 0.7);

	vec3 col = vec3(0.06, 0.045, 0.04);
	float a = burn * 0.8;
	// lòng vết nứt: nóng thì trắng vàng ở giữa, nguội thì đen
	vec3 hot = mix(glow, vec3(1.0, 0.8, 0.5), heat * 0.2) * (0.9 + 0.8 * heat) * heat;
	col = mix(col, hot + vec3(0.03, 0.02, 0.02), crack);
	col += glow * hal * 0.9;
	a = max(a, crack * (0.6 + 0.4 * heat));
	a = max(a, clamp(hal, 0.0, 0.8));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
