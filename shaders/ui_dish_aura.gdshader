// Hiệu ứng quanh đĩa món trên HUD Thực Đơn, mỗi vị một kiểu (món sắp lên / vừa lên).
// mode: 0 cay = lửa liếm, 1 nổ = tia lửa bắn ra, 2 sốc = sét chớp quanh vành, 3 chua = bong bóng độc
// nổi lên, 4 ngọt = sao lấp lánh, 5 umami = hạt sáng bay vòng có đuôi.
// Đặt trên ColorRect vuông, tâm trùng tâm đĩa. Ô pixel cố định (px ô trên cạnh), nhịp 12 khung/giây.
// power: 0 tắt, ~1 đang nhen, >1 bùng lúc lên món.
shader_type canvas_item;

uniform vec4 c_core : source_color = vec4(1.0, 0.906, 0.38, 1.0);
uniform vec4 c_mid : source_color = vec4(0.969, 0.463, 0.133, 1.0);
uniform vec4 c_edge : source_color = vec4(0.894, 0.231, 0.267, 1.0);
/** số ô pixel trên cạnh */
uniform float px = 68.0;
/** bán kính vành đĩa, chuẩn hoá theo nửa cạnh */
uniform float r_in = 0.53;
uniform float power = 1.0;
uniform float seed = 0.0;
uniform int mode = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// trả về 0 = không vẽ, 1 lõi, 2 giữa, 3 mép
float fire(vec2 q, float d, float t) {
	float ang = atan(q.x, -q.y);
	float up = clamp(0.5 - q.y * 0.75, 0.0, 1.0);
	float n = vnoise(vec2(ang * 5.0 + seed, d * 6.0 - t * 8.0)) * 0.6
			+ vnoise(vec2(ang * 11.0 - seed, d * 14.0 - t * 12.0)) * 0.4;
	float tongue = smoothstep(0.3, 0.8, n);
	float h = min((0.02 + 0.42 * up * up) * power * (0.15 + 1.5 * tongue), 0.98 - r_in);
	if (d < -0.02 || d > h) return 0.0;
	float k = max(d, 0.0) / max(h, 0.001);
	return k < 0.3 ? 1.0 : (k < 0.68 ? 2.0 : 3.0);
}

// nổ: tia lửa ngắn bắn từ vành ra ngoài, trắng -> màu vị -> tối rồi tắt
float sparks(vec2 q, float t, float cell) {
	float res = 0.0;
	for (int i = 0; i < 22; i++) {
		float fi = float(i);
		float sp = 0.9 + hash(vec2(fi, seed)) * 0.6;
		float off = hash(vec2(seed, fi));
		float ph = fract(t * sp + off);
		float a = hash(vec2(fi, floor(t * sp + off))) * TAU;
		vec2 dir = vec2(sin(a), -cos(a));
		float dist = r_in + 0.02 + ph * 0.42 * min(power, 2.0);
		vec2 rel = q - dir * dist;
		float along = dot(rel, dir);
		float side = abs(dot(rel, vec2(-dir.y, dir.x)));
		if (ph < 0.85 && side < cell * 1.0 && along < cell * 0.8 && along > -cell * (2.0 + 3.0 * (1.0 - ph))) {
			res = max(res, ph < 0.3 ? 3.0 : (ph < 0.6 ? 2.0 : 1.0));
		}
	}
	return res == 0.0 ? 0.0 : 4.0 - res;
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * h);
}

// sốc: tia sét gấp khúc (đường nối liền) bò quanh vành, chớp tắt; một nhánh đâm ra ngoài
float lightning(vec2 q, float t, float cell) {
	float tq = floor(t * 8.0);
	float dmin = 9.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		if (hash(vec2(tq, fi + seed)) < 0.3) continue;
		float a0 = hash(vec2(fi * 3.1 + seed, tq)) * TAU;
		float span = 0.7 + 0.4 * min(power, 2.0);
		vec2 prev = vec2(0.0);
		for (int k = 0; k < 7; k++) {
			float fk = float(k);
			float a = a0 + span * fk / 6.0;
			float rr = r_in + 0.07 + (hash(vec2(fk + fi * 7.0, tq)) - 0.5) * 0.16 * min(power, 2.0);
			vec2 p = vec2(sin(a), -cos(a)) * rr;
			if (k > 0) dmin = min(dmin, seg_dist(q, prev, p));
			prev = p;
		}
	}
	if (hash(vec2(tq, 7.0 + seed)) > 0.45) {
		float a1 = hash(vec2(tq, 9.0 + seed)) * TAU;
		vec2 prev = vec2(sin(a1), -cos(a1)) * r_in;
		for (int k = 1; k < 5; k++) {
			float fk = float(k);
			float a = a1 + (hash(vec2(fk, tq + 3.0)) - 0.5) * 0.35;
			vec2 p = vec2(sin(a), -cos(a)) * (r_in + fk * 0.08 * min(power, 2.0));
			dmin = min(dmin, seg_dist(q, prev, p));
			prev = p;
		}
	}
	return dmin < cell * 0.55 ? 1.0 : (dmin < cell * 1.3 ? 2.0 : 0.0);
}

// chua: bong bóng độc nổi lên, vỏ màu vị + chấm sáng, vỡ ở đỉnh
float bubbles(vec2 q, float t, float cell) {
	float res = 0.0;
	for (int i = 0; i < 14; i++) {
		float fi = float(i);
		float sp = 0.25 + hash(vec2(fi, 1.0 + seed)) * 0.25;
		float off = hash(vec2(fi, 2.0 + seed));
		float ph = fract(t * sp + off);
		if (ph > 0.92) continue;
		float x = (hash(vec2(fi, floor(t * sp + off) + seed)) * 2.0 - 1.0) * 0.8;
		if (abs(x) < r_in * 0.85) x = (mod(fi, 2.0) * 2.0 - 1.0) * (r_in * 0.85 + hash(vec2(fi, 5.0 + seed)) * 0.3);
		float y = 0.85 - ph * 1.8 * (0.7 + 0.3 * min(power, 2.0));
		float rad = (0.06 + hash(vec2(fi, 3.0)) * 0.07) * (0.7 + 0.3 * min(power, 1.5));
		vec2 c = vec2(x + sin(ph * 9.0 + fi) * 0.04, y);
		float dd = length(q - c);
		if (dd < rad && dd > rad - cell * 1.1) res = max(res, 2.0);
		if (length(q - c + vec2(rad * 0.4)) < cell * 0.8) res = 1.0;
	}
	return res == 2.0 ? 2.0 : res;
}

// ngọt: sao 4 cánh lấp lánh hiện rồi tắt quanh vành
float twinkle(vec2 q, float t, float cell) {
	float res = 0.0;
	for (int i = 0; i < 8; i++) {
		float fi = float(i);
		float off = hash(vec2(fi, seed));
		float ph = fract(t * 0.7 + off);
		float cyc = floor(t * 0.7 + off);
		float a = hash(vec2(fi, cyc + seed)) * TAU;
		float rr = r_in + 0.06 + hash(vec2(cyc, fi)) * 0.3 * min(power, 1.8);
		vec2 d = abs(q - vec2(sin(a), -cos(a)) * rr);
		float sz = sin(ph * PI) * (0.05 + 0.04 * min(power, 2.0));
		if ((d.x < cell * 0.6 && d.y < sz) || (d.y < cell * 0.6 && d.x < sz)) {
			res = (d.x < cell && d.y < cell) ? 1.0 : 2.0;
		}
	}
	return res;
}

// umami: 3 hạt sáng bay vòng quanh đĩa, ngược chiều nhau, kéo đuôi
float orbs(vec2 q, float r, float t, float cell) {
	float ang = atan(q.x, -q.y);
	float res = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float dir = mod(fi, 2.0) == 0.0 ? 1.0 : -1.0;
		float rr = r_in + 0.09 + fi * 0.06;
		float a0 = t * (1.6 - fi * 0.3) * dir + fi * 2.1 + seed;
		float behind = mod(dir * (a0 - ang), TAU);
		float trail = 0.9 * min(power, 2.0);
		if (abs(r - rr) < cell * 0.8 && behind < trail) {
			float k = behind / trail;
			res = max(res, k < 0.12 ? 3.0 : (k < 0.5 ? 2.0 : 1.0));
		}
	}
	return res == 0.0 ? 0.0 : 4.0 - res;
}

void fragment() {
	if (power <= 0.01) {
		discard;
	}
	float t = floor(TIME * 12.0) / 12.0;
	float cell = 2.0 / px;
	vec2 q = (floor(UV * px) + 0.5) / px * 2.0 - 1.0;
	float r = length(q);
	float v = 0.0;
	if (mode == 1) v = sparks(q, t, cell);
	else if (mode == 2) v = lightning(q, t, cell);
	else if (mode == 3) v = bubbles(q, t, cell);
	else if (mode == 4) v = twinkle(q, t, cell);
	else if (mode == 5) v = orbs(q, r, t, cell);
	else v = fire(q, r - r_in, t);
	if (v < 0.5) {
		discard;
	}
	COLOR = vec4(v < 1.5 ? c_core.rgb : (v < 2.5 ? c_mid.rgb : c_edge.rgb), 1.0);
}
