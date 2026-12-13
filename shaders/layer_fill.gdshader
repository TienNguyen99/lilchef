// Fill theo lớp (bản thử): mask RGB = đường đất / nước / đá lát, phần còn lại là cỏ.
// Không lưu tile nào: mỗi texel tự suy ra hình của nó từ khoảng cách tới mép các vùng.
// Ưu tiên: nước > đá > đường > cỏ; đường đè lên nước = cầu ván.
shader_type canvas_item;

uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform vec2 map_px = vec2(320.0, 240.0);
uniform float warp_px = 1.6;   // mép vùng lượn tự nhiên thay vì bậc thang của brush

const int R = 6;
const vec2 DIRS[8] = vec2[8](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1),
		vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071), vec2(0.7071, -0.7071), vec2(-0.7071, -0.7071));

// Endesga 32 (assets/palette/lilchef.hex)
const vec3 G_LIGHT = vec3(0.388, 0.780, 0.302);
const vec3 G_MID = vec3(0.243, 0.537, 0.282);
const vec3 G_DARK = vec3(0.149, 0.361, 0.259);
const vec3 G_DEEP = vec3(0.098, 0.235, 0.243);
const vec3 D_PALE = vec3(0.918, 0.831, 0.667);
const vec3 D_BASE = vec3(0.894, 0.651, 0.447);
const vec3 D_RIM = vec3(0.722, 0.435, 0.314);
const vec3 D_DARK = vec3(0.451, 0.243, 0.224);
const vec3 WOOD_INK = vec3(0.243, 0.153, 0.192);
const vec3 W_FOAM = vec3(0.173, 0.910, 0.961);
const vec3 W_MID = vec3(0.0, 0.600, 0.859);
const vec3 W_DEEP = vec3(0.071, 0.306, 0.537);
const vec3 S_LIGHT = vec3(0.753, 0.796, 0.863);
const vec3 S_MID = vec3(0.545, 0.608, 0.706);
const vec3 S_SHADE = vec3(0.353, 0.412, 0.533);
const vec3 S_GROUT = vec3(0.227, 0.267, 0.400);
const vec3 INK = vec3(0.094, 0.078, 0.145);
const vec3 WHITE = vec3(1.0);

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return vec2(h21(p), h21(p + 17.3)); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

// đọc mask tại texel p (đã lượn mép), kênh ch: 0 đường, 1 nước, 2 đá
bool m(vec2 p, int ch) {
	vec2 w = vec2(vnoise(p * 0.09), vnoise(p * 0.09 + 31.7)) * 2.0 - 1.0;
	vec2 q = floor(p + round(w * warp_px)) + 0.5;
	return texture(mask_tex, q / map_px)[ch] > 0.5;
}
// texel trong vùng: cách mép bao nhiêu (1 = sát mép); ngoài vùng: 0
float din(vec2 p, int ch) {
	if (!m(p, ch)) return 0.0;
	for (int r = 1; r <= R; r++)
		for (int k = 0; k < 8; k++)
			if (!m(p + round(DIRS[k] * float(r)), ch)) return float(r);
	return float(R + 1);
}
// texel ngoài vùng: cách vùng bao nhiêu; trong vùng: 0
float dout(vec2 p, int ch) {
	if (m(p, ch)) return 0.0;
	for (int r = 1; r <= R; r++)
		for (int k = 0; k < 8; k++)
			if (m(p + round(DIRS[k] * float(r)), ch)) return float(r);
	return float(R + 1);
}

vec3 grass(vec2 p, float near_path, float near_water, float near_stone) {
	bool light = vnoise(p * 0.03) > 0.74;                     // mảng cỏ sáng lớn, phẳng
	vec3 c = light ? G_LIGHT : G_MID;
		vec2 cell = floor(p / 6.0);                                 // nhúm cỏ nhỏ hình chữ v, thưa
	vec2 o = floor(h22(cell) * 4.0);
	vec2 lp = p - cell * 6.0 - o;
	if (h21(cell + 4.1) > 0.82 && (lp == vec2(0, 0) || lp == vec2(2, 0) || lp == vec2(1, 1)))
		c = light ? G_MID : G_DARK;
	if (near_path == 1.0 || near_stone == 1.0) c = G_DARK;     // cỏ sẫm ôm mép đường / đá
	if (near_water == 2.0) c = G_DARK;
	if (near_water == 1.0) c = INK;                            // viền mực quanh bờ nước
	return c;
}

vec3 path(vec2 p, float d) {
	vec3 c = D_BASE;
	if (vnoise(p * 0.08 + 3.0) > 0.7 && d >= 3.0) c = D_PALE;
	if (h21(p) > 0.985) c = D_RIM;                              // sỏi lác đác
	if (d == 1.0) c = D_RIM;
	return c;
}

vec3 water(vec2 p, float d) {
	// bóng bờ phía trên-trái đổ xuống nước
	bool shade = !m(p + vec2(-1, -2), 1) || !m(p + vec2(0, -3), 1);
	vec3 c = d >= 4.0 ? W_DEEP : W_MID;
	if (shade && d > 1.0) c = W_DEEP;
	if (d == 1.0) c = W_FOAM;
	// gợn sáng chạy theo dòng, nhảy theo khung để giữ chất pixel
	float t = floor(TIME * 4.0);
	vec2 g = floor((p + vec2(t, 0.0)) / vec2(9.0, 5.0));
	vec2 lp = p + vec2(t, 0.0) - g * vec2(9.0, 5.0);
	if (d >= 3.0 && h21(g) > 0.86 && lp.y == 2.0 && lp.x >= 2.0 && lp.x <= 4.0) c = d >= 4.0 ? W_MID : W_FOAM;
	return c;
}

vec3 stone(vec2 p, float d) {
	// lát đá kiểu voronoi ~8 px, mạch vữa ở chỗ hai ô gần bằng nhau
	vec2 c0 = floor(p / 8.0);
	float f1 = 99.0, f2 = 99.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			vec2 cc = c0 + vec2(float(x), float(y));
			vec2 site = (cc + 0.15 + h22(cc) * 0.7) * 8.0;
			float dd = length(p + 0.5 - site);
			if (dd < f1) { f2 = f1; f1 = dd; id = cc; } else if (dd < f2) f2 = dd;
		}
	vec3 c = h21(id) > 0.5 ? S_LIGHT : S_MID;
	if (f2 - f1 < 1.4) c = S_GROUT;
	if (d == 1.0) c = S_GROUT;
	return c;
}

vec3 bridge(vec2 p, float dpath) {
	// sông chạy ngang hay dọc: đo bề ngang nước quanh texel
	float vx = 0.0, vy = 0.0;
	for (int i = 1; i <= 8; i++) {
		vx += float(m(p + vec2(float(i), 0), 1)) + float(m(p - vec2(float(i), 0), 1));
		vy += float(m(p + vec2(0, float(i)), 1)) + float(m(p - vec2(0, float(i)), 1));
	}
	bool planks_h = vx >= vy;              // sông ngang -> cầu dọc -> ván nằm ngang
	float a = planks_h ? p.y : p.x;
	vec3 c = mod(a, 4.0) == 0.0 ? WOOD_INK : (mod(floor(a / 4.0), 2.0) == 0.0 ? D_RIM : D_BASE);
	if (dpath == 1.0) c = WOOD_INK;        // tay vịn ở hai mép cầu
	return c;
}

void fragment() {
	vec2 p = floor(UV * map_px);
	float w_in = din(p, 1);
	float p_in = din(p, 0);
	float s_in = din(p, 2);
	vec3 c;
	if (w_in > 0.0 && p_in > 0.0) c = bridge(p, p_in);
	else if (w_in > 0.0) c = water(p, w_in);
	else if (s_in > 0.0) c = stone(p, s_in);
	else if (p_in > 0.0) {
		c = path(p, p_in);
		if (dout(p, 2) == 1.0) c = D_RIM;
	} else {
		c = grass(p, dout(p, 0), dout(p, 1), dout(p, 2));
		// bóng đá lát đổ xuống-phải lên cỏ
		if (m(p + vec2(-1, -1), 2) && !m(p, 2)) c = G_DEEP;
	}
	COLOR = vec4(c, 1.0);
}
