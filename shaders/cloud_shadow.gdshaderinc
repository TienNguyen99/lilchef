// Bóng mây trôi dùng chung cho mặt đất và mọi sprite (cùng một đám mây -> nhà, cỏ, đá tối cùng lúc).
// cloud_cover(xz) trả 0 (nắng) .. 1 (dưới mây).
float cs_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
float cs_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cs_hash(i), cs_hash(i + vec2(1.0, 0.0)), f.x),
			mix(cs_hash(i + vec2(0.0, 1.0)), cs_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud_cover(vec2 xz) {
	vec2 p = xz * 0.06 + vec2(TIME * 0.03, TIME * 0.015);
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += cs_noise(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return smoothstep(0.5, 0.75, v);
}
