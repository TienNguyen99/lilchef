// Đọc bản đồ pixel (assets/world/maps/village_map.png) ở vị trí lệch để mép vùng không ra ô vuông 0.5 m:
// (1) uốn lượn lớn theo nhiễu -> mép cong tự nhiên; (2) rải theo cụm 2 texel -> dải chuyển tiếp lốm đốm pixel.
// Dùng chung cho nền (terrain_map) và nước suối (water_hd2d) để mép nước khớp đúng mép lòng suối.
float mj_h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float mj_n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mj_h21(i), mj_h21(i + vec2(1, 0)), f.x), mix(mj_h21(i + vec2(0, 1)), mj_h21(i + vec2(1, 1)), f.x), f.y);
}

// w: vị trí thế giới (x, z) đã chia theo ô texel; trả về độ lệch (mét) khi đọc bản đồ
vec2 map_jit(vec2 w, float texel, float mj_amp, float mj_dith) {
	vec2 cell = floor(w / texel);
	vec2 meander = (vec2(mj_n2(w * 0.7), mj_n2(w * 0.7 + 17.3)) - 0.5) * 2.0 * mj_amp;
	vec2 b = floor(cell / 2.0);
	return meander + (vec2(mj_h21(b), mj_h21(b + 9.1)) - 0.5) * 2.0 * mj_dith;
}

// Đọc bản đồ "mềm": chọn loại chiếm trọng số nội suy lớn nhất trong 4 ô quanh điểm -> góc ô bo tròn,
// mép chéo liền, không ra bậc thang 0.5 m. outside = loại ngoài bản đồ.
vec3 mj_fetch(sampler2D t, ivec2 c, vec3 outside) {
	ivec2 sz = textureSize(t, 0);
	if (c.x < 0 || c.y < 0 || c.x >= sz.x || c.y >= sz.y) return outside;
	return texelFetch(t, c, 0).rgb;
}

vec3 map_smooth(sampler2D t, vec2 w, vec2 org, float cm, vec3 outside) {
	vec2 p = (w - org) / cm - 0.5;
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	vec3 k0 = mj_fetch(t, i, outside);
	vec3 k1 = mj_fetch(t, i + ivec2(1, 0), outside);
	vec3 k2 = mj_fetch(t, i + ivec2(0, 1), outside);
	vec3 k3 = mj_fetch(t, i + ivec2(1, 1), outside);
	float w0 = (1.0 - f.x) * (1.0 - f.y), w1 = f.x * (1.0 - f.y), w2 = (1.0 - f.x) * f.y, w3 = f.x * f.y;
	vec3 best = k0;
	float bs = -1.0;
	for (int a = 0; a < 4; a++) {
		vec3 ka = a == 0 ? k0 : (a == 1 ? k1 : (a == 2 ? k2 : k3));
		float s = 0.0;
		s += distance(ka, k0) < 0.02 ? w0 : 0.0;
		s += distance(ka, k1) < 0.02 ? w1 : 0.0;
		s += distance(ka, k2) < 0.02 ? w2 : 0.0;
		s += distance(ka, k3) < 0.02 ? w3 : 0.0;
		if (s > bs) { bs = s; best = ka; }
	}
	return best;
}
