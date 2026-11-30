// Vết phá hoại trên mặt đất sau đòn mạnh: mặt đất vỡ thành mảng, vết nứt sâu toả ra liền mạch,
// lòng nứt nóng đỏ rồi nguội dần (heat 1 -> 0) và mờ hẳn (fade 1 -> 0).
// Mỗi vết nứt là một đường gấp khúc thật (nhiều đoạn thẳng nối nhau) nên không bao giờ đứt quãng;
// nhánh rẽ mọc ra từ giữa tia chính.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec3 glow : source_color = vec3(1.0, 0.45, 0.12);
uniform float seed = 0.0;
/** Số tia nứt chính (tối đa 12) */
uniform float cracks = 7.0;
/** Độ rộng vết nứt ở gốc (tính theo bán kính vết = 1) */
uniform float crack_width : hint_range(0.002, 0.08) = 0.022;
/** Độ gấp khúc */
uniform float jagged : hint_range(0.0, 1.0) = 0.6;
/** Độ đậm vết cháy sém */
uniform float soot : hint_range(0.0, 1.0) = 0.65;
/** Vết nám lan rộng cỡ nào (1 = gần hết vết) */
uniform float soot_reach : hint_range(0.2, 1.0) = 0.6;
/** Mặt đất vỡ thành mảng quanh tâm */
uniform float rubble : hint_range(0.0, 1.0) = 0.7;
/** Quầng sáng quanh vết nứt khi còn nóng */
uniform float halo : hint_range(0.0, 2.0) = 0.6;
/** 0 = mịn; > 0 = vẽ kiểu pixel (số pixel trên 1 mét) */
uniform float pixel_density = 22.2;
uniform float radius_m = 2.0;

const int SEGS = 6;

float h1(float n) { return fract(sin(n * 91.345 + seed * 13.17) * 47453.53); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 7.7) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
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

// khoảng cách tới đoạn ab; t = vị trí trên đoạn (0..1)
float seg_dist(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 ab = b - a;
	t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	return length(p - a - ab * t);
}

// Một đường nứt gấp khúc từ `start`, hướng `ang`, dài `len`, `n` đoạn.
// Trả về khoảng cách đã trừ độ rộng (âm = nằm trong vết nứt).
float crack_line(vec2 p, vec2 start, float ang, float len, float w0, float salt, int n) {
	float best = 1e3;
	vec2 a = start;
	float step_len = len / float(n);
	float dir = ang;
	for (int k = 0; k < SEGS; k++) {
		if (k >= n) { break; }
		dir += (h1(salt + float(k) * 3.7) - 0.5) * 1.1 * jagged;
		vec2 b = a + vec2(cos(dir), sin(dir)) * step_len * (0.75 + 0.5 * h1(salt + float(k) * 5.3));
		float t;
		float d = seg_dist(p, a, b, t);
		float along = (float(k) + t) / float(n);
		// nhỏ dần về đầu, mép sứt mẻ theo nhiễu
		float w = w0 * mix(1.0, 0.12, along) * (0.75 + 0.5 * vnoise(p * 40.0 + salt));
		best = min(best, d - w);
		a = b;
		// lệch hướng dần về hướng gốc để tia không cuộn tròn
		dir = mix(dir, ang, 0.35);
	}
	return best;
}

// mảng đất vỡ: x = khoảng cách tới mép mảng, y = số ngẫu nhiên của mảng
vec2 plates(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(h2(n + g), h2(n + g + 17.0));
			vec2 rr = g + o - f;
			float d = dot(rr, rr);
			if (d < d1) { d2 = d1; d1 = d; id = n + g; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), h2(id + 3.0));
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

	// --- các vết nứt liền mạch
	float d = 1e3;
	int n_main = int(clamp(cracks, 3.0, 12.0));
	for (int i = 0; i < 12; i++) {
		if (i >= n_main) { break; }
		float fi = float(i);
		float ang = (fi + h1(fi * 1.7) * 0.6) / float(n_main) * 6.28318;
		float len = 0.55 + 0.42 * h1(fi * 2.9 + 1.0);
		d = min(d, crack_line(c, vec2(0.0), ang, len, crack_width, fi * 19.0, SEGS));
		// nhánh rẽ mọc từ khoảng giữa tia chính
		if (h1(fi * 4.1 + 2.0) > 0.35) {
			float side = h1(fi * 6.3) > 0.5 ? 1.0 : -1.0;
			float at = 0.25 + 0.25 * h1(fi * 8.1);
			// điểm gốc nhánh: đi lại đường tia chính tới vị trí `at`
			vec2 a = vec2(0.0);
			float dir = ang;
			float step_len = len / float(SEGS);
			int stop = int(at * float(SEGS));
			for (int k = 0; k < SEGS; k++) {
				if (k > stop) { break; }
				dir += (h1(fi * 19.0 + float(k) * 3.7) - 0.5) * 1.1 * jagged;
				a += vec2(cos(dir), sin(dir)) * step_len * (0.75 + 0.5 * h1(fi * 19.0 + float(k) * 5.3));
				dir = mix(dir, ang, 0.35);
			}
			d = min(d, crack_line(c, a, ang + side * (0.5 + 0.4 * h1(fi * 9.7)), len * 0.45, crack_width * 0.55, fi * 31.0 + 7.0, 4));
		}
	}

	// --- mặt đất vỡ thành mảng quanh tâm
	float rub = (1.0 - smoothstep(0.12, 0.45, r)) * rubble;
	vec2 pl = plates(c * 7.0 + seed);
	float plate_edge = pl.x / 7.0 - crack_width * 0.35;
	d = min(d, mix(1e3, plate_edge, step(0.01, rub)));

	float aa = max(fwidth(d), 0.0006);
	float crack = 1.0 - smoothstep(-aa, aa, d);

	// --- vết cháy sém, mép loang lổ
	float edge = soot_reach + (fbm(c * 2.4 + seed) - 0.5) * 0.4;
	float burn = (1.0 - smoothstep(edge * 0.55, edge, r)) * soot;

	vec3 col = vec3(0.025, 0.02, 0.018);
	// mảng đất vỡ: mỗi mảng sáng / tối khác nhau một chút (như bị bật lên, nghiêng đi)
	col *= mix(1.0, 0.6 + 0.9 * pl.y, rub);
	float a = max(burn * 0.92, rub * 0.6);

	// lòng nứt: sâu, tối; còn nóng thì đỏ cam ở giữa lòng
	float core = 1.0 - smoothstep(-crack_width * 0.6, 0.0, d);   // phần sâu nhất của khe
	vec3 deep = vec3(0.02, 0.015, 0.012);
	vec3 hot = glow * (0.8 + 1.2 * heat) * heat;
	vec3 crack_col = mix(deep, hot, clamp(core * 1.4, 0.0, 1.0) * step(0.001, heat));
	col = mix(col, crack_col, crack);
	a = max(a, crack * 0.95);

	// quầng than hồng quanh khe khi còn nóng
	float hal = exp(-max(d, 0.0) * 40.0) * halo * heat * (1.0 - r * 0.6);
	col += glow * hal * 0.6;
	a = max(a, clamp(hal * 0.7, 0.0, 0.7));

	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
