shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// Vết nước quả/nước sốt loang trên đất (combat kiểu ARPG: sàn đầy vệt sau trận).
// Vẽ thẳng trên lưới pixel 0.036 m/px: khối loang lồi lõm + giọt văng, 2 tông (thân / viền tối), không khử răng cưa.
// INSTANCE_CUSTOM: x = seed, y = độ mờ (1 -> 0 khi phai), z = số px của cạnh quad.
varying vec4 cus;
varying vec4 col;
void vertex() { cus = INSTANCE_CUSTOM; col = COLOR; }
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float n = cus.z;
	vec2 px = floor(UV * n);
	vec2 c = px - n * 0.5 + 0.5;
	float s = cus.x * 91.7;
	float a = atan(c.y, c.x);
	float r = length(c) / (n * 0.5);
	// mép loang: vài thùy theo góc
	vec2 sq = c / n * vec2(1.0, 1.6);   // dẹt theo phối cảnh nhìn chéo
	r = length(sq) * 2.0;
	float lobe = 0.40 + 0.12 * sin(a * 2.0 + s) + 0.06 * sin(a * 3.0 + s * 1.7) + 0.08 * (h21(floor(px / 3.0) + s) - 0.5);
	float body = step(r, lobe);
	float rim = step(r, lobe) * step(lobe - 0.09, r);
	// giọt văng 1-2 px quanh khối
	float drop = 0.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float ang = h21(vec2(s, fi)) * 6.2832;
		float dist = (0.55 + h21(vec2(fi, s)) * 0.4) * n * 0.5;
		vec2 dp = floor(vec2(cos(ang), sin(ang)) * dist);
		vec2 d = c - dp;
		float sz = h21(vec2(fi * 3.1, s)) > 0.6 ? 1.5 : 0.5;
		drop = max(drop, step(abs(d.x), sz) * step(abs(d.y), sz));
	}
	float m = max(body, drop);
	if (m < 0.5) discard;
	vec3 sat = mix(vec3(dot(col.rgb, vec3(0.33))), col.rgb, 1.6);   // đậm màu hơn màu quái (vệt ướt)
	vec3 base = clamp(sat, 0.0, 1.0) * 0.55;
	vec3 dark = clamp(sat, 0.0, 1.0) * 0.3;
	// đốm sáng ướt nhỏ trong thân
	float wet = step(0.965, h21(px + s)) * body * (1.0 - rim);
	vec3 rgb = rim > 0.5 || (drop > 0.5 && body < 0.5) ? dark : base;
	rgb = mix(rgb, col.rgb * 0.95, wet);
	ALBEDO = rgb;
	ALPHA = cus.y * 0.9;
}
