// Nền khe núi (user 2026-12-06: "mặt đất người ta làm đơn giản", "đây là shader"): đá nện xám nâu,
// phiến đá lớn mờ + vết nứt, bụi và rêu theo nhiễu, gồ ghề nhẹ để ăn ánh sáng. Lưới 0.036 m cho hợp nét pixel.
shader_type spatial;
#include "res://shaders/cloud_shadow.gdshaderinc"

uniform vec3 stone_a : source_color = vec3(0.42, 0.39, 0.35);
uniform vec3 stone_b : source_color = vec3(0.30, 0.28, 0.26);
uniform vec3 dust : source_color = vec3(0.52, 0.45, 0.36);
uniform vec3 crack : source_color = vec3(0.14, 0.13, 0.13);
uniform vec3 moss : source_color = vec3(0.25, 0.32, 0.2);
uniform float px = 0.036;              // m mỗi điểm ảnh; 0 = mịn
uniform float slab = 1.8;              // m: cỡ phiến đá
uniform float slab_show : hint_range(0.0, 1.0) = 0.42;   // phiến rõ tới đâu (phần còn lại mòn thành đất)
uniform float crack_w = 0.035;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.35;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.3;
uniform float bump : hint_range(0.0, 2.0) = 0.7;
uniform float cloud_shadow = 0.2;
uniform float seed = 0.0;
// tối dần về phía vách: mắt dồn vào giữa sân
uniform float rim_dark : hint_range(0.0, 1.0) = 0.35;
uniform vec3 rim_tint : source_color = vec3(0.6, 0.7, 0.82);
uniform vec2 rim_half = vec2(16.5, 12.6);
// floor_run đặt các tham số này cho mọi nền; khai báo để khỏi lỗi, không dùng
uniform vec3 grass_a : source_color;
uniform vec3 grass_b : source_color;
uniform float dirt_amount;
uniform vec4 exits;
uniform vec2 gap;

varying vec3 wpos;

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
// Voronoi: x = khoảng cách mép (F2 - F1), yz = id ô
vec3 vor(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = 0.15 + 0.7 * h22(i + g + seed);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = i + g; } else if (d < d2) { d2 = d; }
	}
	return vec3(d2 - d1, id);
}

// độ cao bề mặt (m): phiến đá nghiêng nhẹ, nứt lõm, sần
float height(vec2 w, out vec3 v, out float worn) {
	v = vor(w / slab);
	worn = smoothstep(slab_show - 0.15, slab_show + 0.15, fbm(w * 0.18 + seed + 3.0));   // 1 = mòn thành đất
	float edge = smoothstep(0.0, crack_w * 2.5 / slab * 1.8, v.x);
	float h = (h21(v.yz) - 0.5) * 0.03 * (1.0 - worn);
	h -= (1.0 - edge) * 0.03 * (1.0 - worn);
	h += (fbm(w * 3.0) - 0.5) * 0.02;
	return h;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = wpos.xz;
	if (px > 0.0) w = (floor(w / px) + 0.5) * px;
	vec3 v; float worn;
	float h = height(w, v, worn);
	// pháp tuyến từ độ cao (lệch 1 điểm ảnh)
	float e = max(px, 0.02);
	vec3 v2; float w2;
	float hx = height(w + vec2(e, 0.0), v2, w2);
	float hz = height(w + vec2(0.0, e), v2, w2);
	vec3 n = normalize(vec3(-(hx - h) / e * bump, 1.0, -(hz - h) / e * bump));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// màu: tông phiến + mảng lớn sáng tối
	vec3 c = mix(stone_b, stone_a, h21(v.yz) * 0.6 + fbm(w * 0.12 + seed) * 0.5);
	c = mix(c, mix(stone_b, dust, 0.45), worn * 0.7);
	float edge = smoothstep(0.0, crack_w / slab * 1.8, v.x);
	float crack_vis = (1.0 - edge) * (1.0 - worn) * step(0.35, vn(w * 1.3 + 7.0));
	c = mix(c, crack, crack_vis * 0.55);
	// bụi sáng ấm từng mảng
	float du = smoothstep(1.0 - dust_amount * 0.5, 1.05 - dust_amount * 0.5, fbm(w * 0.22 + seed + 11.0));
	c = mix(c, dust, du * 0.55);
	// rêu trong kẽ nứt và chỗ râm
	float mo = (1.0 - smoothstep(0.0, crack_w * 3.0 / slab * 1.8, v.x)) * smoothstep(1.0 - moss_amount, 1.0, fbm(w * 0.35 + 23.0));
	c = mix(c, moss, clamp(mo * 1.4, 0.0, 0.8));
	c *= 0.92 + 0.12 * (h21(floor(w / max(px, 0.01)) + seed) - 0.5) * 2.0 * 0.4;   // hạt lấm tấm rất nhẹ
	// rìa sân
	vec2 q = abs(wpos.xz) / rim_half;
	float rim = smoothstep(0.35, 1.05, length(q * vec2(1.0, 1.1)));
	c = mix(c, c * rim_tint * (1.0 - rim_dark), rim);
	ALBEDO = c * (1.0 - cloud_shadow * cloud_cover(wpos.xz));
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
