// Vách đá khe núi bằng shader (user 2026-12-06: không dùng ô vẽ sẵn): khối đá xếp lớp theo vỉa,
// nứt tối giữa khối, gờ trên sáng, chân vách tối (bóng), mặt trên rêu. Lưới 0.036 m cho hợp nét pixel.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 rock_a : source_color = vec3(0.52, 0.53, 0.55);
uniform vec3 rock_b : source_color = vec3(0.34, 0.35, 0.39);
uniform vec3 crack : source_color = vec3(0.09, 0.1, 0.12);
uniform vec3 moss : source_color = vec3(0.2, 0.28, 0.17);
uniform vec3 top_col : source_color = vec3(0.14, 0.19, 0.14);
uniform float px = 0.036;
uniform float block = 0.9;          // m: cỡ khối đá
uniform float strata = 0.55;        // m: bề dày vỉa
uniform float moss_amount : hint_range(0.0, 1.0) = 0.35;
uniform float foot_dark : hint_range(0.0, 1.0) = 0.3;
uniform float bump : hint_range(0.0, 3.0) = 1.2;

varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return vec2(h21(p), h21(p + 19.19)); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { v += vn(p) * a; p *= 2.03; a *= 0.5; }
	return v;
}
vec3 vor(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = 0.1 + 0.8 * h22(i + g);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = i + g; } else if (d < d2) { d2 = d; }
	}
	return vec3(d2 - d1, id);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// độ lồi mặt vách tại toạ độ (dọc vách, cao)
float relief(vec2 uv, out vec3 v) {
	vec2 s = uv / vec2(block, strata);
	s.x += floor(s.y) * 0.37;   // so le theo vỉa
	v = vor(s);
	float r = smoothstep(0.0, 0.12, v.x) * (0.6 + 0.4 * h21(v.yz));
	return r + (fbm(uv * 4.0) - 0.5) * 0.35;
}

void fragment() {
	vec3 p = wpos;
	if (px > 0.0) p = (floor(p / px) + 0.5) * px;
	if (wnrm.y > 0.6) {
		// mặt trên vách: đất rêu tối, lốm đốm
		float m = fbm(p.xz * 0.8);
		ALBEDO = mix(top_col * 0.7, top_col * 1.25, m);
		ROUGHNESS = 1.0;
	} else {
		// toạ độ trên mặt đứng: dọc theo vách + độ cao
		vec2 side = abs(wnrm.x) > abs(wnrm.z) ? vec2(p.z, p.y) : vec2(p.x, p.y);
		vec3 v;
		float r = relief(side, v);
		vec3 v2;
		float e = 0.04;
		float rx = relief(side + vec2(e, 0.0), v2);
		float ry = relief(side + vec2(0.0, e), v2);
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), wnrm));
		vec3 n = normalize(wnrm - t * (rx - r) / e * bump * 0.05 - vec3(0.0, 1.0, 0.0) * (ry - r) / e * bump * 0.05);
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 c = mix(rock_b, rock_a, h21(v.yz) * 0.7 + fbm(side * 0.3) * 0.4);
		c = mix(crack, c, smoothstep(0.0, 0.1, v.x));
		// gờ trên mỗi vỉa sáng hơn (nắng rọi từ trên)
		float lip = smoothstep(0.75, 0.95, fract(side.y / strata + 0.0));
		c *= 1.0 + lip * 0.18;
		// rêu ở chỗ khuất, nhiều hơn ở chân vách
		float mo = smoothstep(1.0 - moss_amount, 1.0, fbm(side * 0.9 + 5.0) + (1.0 - clamp(p.y / 1.2, 0.0, 1.0)) * 0.25);
		c = mix(c, moss, mo * 0.7);
		c *= mix(1.0 - foot_dark, 1.0, smoothstep(0.0, 1.4, p.y));   // chân vách tối (bóng, đất ẩm)
		ALBEDO = c;
		ROUGHNESS = 0.95;
	}
}
