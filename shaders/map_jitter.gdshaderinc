// Đọc bản đồ pixel (assets/maps/village_map.png) ở vị trí lệch để mép vùng không ra ô vuông 0.5 m:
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
