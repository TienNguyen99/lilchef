// Layer fill bản iso: các mặt phẳng (đất, mặt nước, mặt sân đá, mặt cầu) đọc chung bảng ô (cells,
// 1 ô = 1 texel = 0.036 m, đúng mật độ voxel của stack). R đường, G nước, B đá; CPU phân loại sẵn.
// Mỗi mặt chỉ giữ phần ô của mình (discard phần còn lại); vách đứng do mesh riêng dựng.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D stroke_tex : filter_linear, repeat_disable;   // nét đang tô = preview xanh nhạt
uniform vec2 map_px = vec2(480.0, 270.0);
uniform float texel = 0.036;
uniform vec3 origin = vec3(0.0);
uniform int layer = 0;            // 0 đất, 1 nước, 2 sân đá, 3 cầu
uniform vec3 cursor = vec3(-99.0, -99.0, 0.0);   // x, z (texel), bán kính

const vec3 G_A = vec3(0.30, 0.62, 0.24);
const vec3 G_B = vec3(0.40, 0.72, 0.29);
const vec3 G_DK = vec3(0.20, 0.47, 0.20);
const vec3 SAND = vec3(0.86, 0.71, 0.47);
const vec3 SAND_LT = vec3(0.92, 0.80, 0.58);
const vec3 SAND_DK = vec3(0.70, 0.54, 0.34);
const vec3 W_DEEP = vec3(0.07, 0.33, 0.43);
const vec3 W_MID = vec3(0.13, 0.50, 0.58);
const vec3 W_LT = vec3(0.32, 0.70, 0.74);
const vec3 FOAM = vec3(0.86, 0.96, 0.96);
const vec3 STONE = vec3(0.80, 0.76, 0.64);
const vec3 STONE_LT = vec3(0.88, 0.85, 0.74);
const vec3 CRACK = vec3(0.55, 0.50, 0.40);
const vec3 WOOD = vec3(0.62, 0.42, 0.26);
const vec3 WOOD_LT = vec3(0.72, 0.52, 0.33);
const vec3 WOOD_INK = vec3(0.24, 0.15, 0.10);
const vec3 INK = vec3(0.10, 0.14, 0.12);

varying vec3 wpos;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return vec2(h21(p), h21(p + 17.3)); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

vec3 C(vec2 c) {   // ngoài bản đồ = ô mép gần nhất: không có bọt / viền giả ở biên
	return texelFetch(cells, ivec2(clamp(c, vec2(0.0), map_px - 1.0)), 0).rgb;
}
bool is_w(vec2 c) { return C(c).g > 0.5; }
bool is_s(vec2 c) { vec3 v = C(c); return v.b > 0.5 && v.g < 0.5; }
bool is_p(vec2 c) { vec3 v = C(c); return v.r > 0.5 && v.b < 0.5; }   // đường (kể cả cầu)
bool kind(vec2 c, int k) { return k == 0 ? is_p(c) : (k == 1 ? is_w(c) : is_s(c)); }

const vec2 DIRS[8] = vec2[8](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1),
		vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071), vec2(0.7071, -0.7071), vec2(-0.7071, -0.7071));
float din(vec2 c, int k) {
	if (!kind(c, k)) return 0.0;
	for (int r = 1; r <= 6; r++)
		for (int i = 0; i < 8; i++)
			if (!kind(c + round(DIRS[i] * float(r)), k)) return float(r);
	return 7.0;
}
float dout(vec2 c, int k) {
	if (kind(c, k)) return 0.0;
	for (int r = 1; r <= 5; r++)
		for (int i = 0; i < 8; i++)
			if (kind(c + round(DIRS[i] * float(r)), k)) return float(r);
	return 6.0;
}

vec3 grass(vec2 c) {
	vec3 col = mix(G_A, G_B, step(0.62, vnoise(c * 0.03)));
	vec2 cell = floor(c / 5.0);                       // nhúm cỏ chữ v
	vec2 lp = c - cell * 5.0 - floor(h22(cell) * 3.0);
	if (h21(cell + 4.1) > 0.7 && (lp == vec2(0, 0) || lp == vec2(2, 0) || lp == vec2(1, 1)))
		col = col * 0.8;
	vec2 fc = floor(c / 7.0);                         // hoa: mảng theo nhiễu lớn, dày hơn gần đường
	float patch = max(step(0.66, vnoise(c * 0.025 + 11.0)), step(dout(c, 0), 4.0) * 0.6);
	vec2 fo = fc * 7.0 + 2.0 + floor(h22(fc + 2.0) * 3.0);
	vec2 d = abs(c - fo);
	if (patch > 0.0 && h21(fc + 1.7) < 0.55 * patch && d.x + d.y <= 1.0) {
		bool purple = h21(fc + 9.4) > 0.85;
		col = d.x + d.y == 0.0 ? vec3(1.0, 0.94, 0.62) : (purple ? vec3(0.64, 0.47, 0.86) : vec3(0.98, 0.69, 0.22));
	}
	if (dout(c, 0) == 1.0) col = G_DK;                // cỏ sẫm ôm mép đường
	return col;
}

vec3 path_c(vec2 c) {
	float d = din(c, 0);
	vec3 col = d == 1.0 ? SAND_DK : SAND;
	if (d >= 3.0 && vnoise(c * 0.09) > 0.62) col = SAND_LT;
	if (h21(c) > 0.975) col = SAND_DK;
	return col;
}

vec3 water_c(vec2 c) {
	float d = din(c, 1);
	vec3 col = d >= 4.0 ? W_DEEP : W_MID;
	float t = floor(TIME * 4.0);
	vec2 g = floor((c + vec2(t, 0.0)) / vec2(11.0, 6.0));
	vec2 lp = c + vec2(t, 0.0) - g * vec2(11.0, 6.0);
	if (d >= 3.0 && h21(g) > 0.75 && lp.y == 2.0 && lp.x >= 2.0 && lp.x <= 5.0) col = W_LT;
	if (d == 1.0) col = step(0.4, vnoise(c * 0.5 + TIME * 0.8)) > 0.0 ? FOAM : W_LT;
	return col;
}

vec3 stone_c(vec2 c) {
	vec2 c0 = floor(c / 7.0);
	float f1 = 99.0, f2 = 99.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			vec2 cc = c0 + vec2(float(x), float(y));
			float dd = length(c + 0.5 - (cc + 0.15 + h22(cc) * 0.7) * 7.0);
			if (dd < f1) { f2 = f1; f1 = dd; id = cc; } else if (dd < f2) f2 = dd;
		}
	vec3 col = mix(STONE, STONE_LT, step(0.5, h21(id)));
	if (f2 - f1 < 1.2) col = CRACK;
	if (din(c, 2) == 1.0) col = STONE_LT;              // mép mặt sân bắt nắng
	return col;
}

vec3 bridge_c(vec2 c) {
	float vx = 0.0, vy = 0.0;
	for (int i = 1; i <= 8; i++) {
		vx += float(is_w(c + vec2(float(i), 0))) + float(is_w(c - vec2(float(i), 0)));
		vy += float(is_w(c + vec2(0, float(i)))) + float(is_w(c - vec2(0, float(i))));
	}
	float a = vx >= vy ? c.y : c.x;
	vec3 col = mod(a, 4.0) == 0.0 ? WOOD_INK : (mod(floor(a / 4.0), 2.0) == 0.0 ? WOOD : WOOD_LT);
	if (din(c, 0) == 1.0) col = WOOD_INK;              // tay vịn
	return col;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (wpos.xz - origin.xz) / texel;
	vec2 c = floor(p);
	bool w = is_w(c), s = is_s(c), pa = is_p(c);
	vec3 col;
	if (layer == 0) {
		if (w || s) discard;
		col = pa ? path_c(c) : grass(c);
	} else if (layer == 1) {
		if (!w) discard;
		col = water_c(c);
	} else if (layer == 2) {
		if (!s) discard;
		col = stone_c(c);
	} else {
		if (!(w && pa)) discard;
		col = bridge_c(c);
	}
	// preview nét đang tô: xanh nhạt phẳng, viền mực
	float st = texture(stroke_tex, (c + 0.5) / map_px).r;
	if (st > 0.5) {
		bool edge = texture(stroke_tex, (c + vec2(1, 0) + 0.5) / map_px).r < 0.5
			|| texture(stroke_tex, (c - vec2(1, 0) + 0.5) / map_px).r < 0.5
			|| texture(stroke_tex, (c + vec2(0, 1) + 0.5) / map_px).r < 0.5
			|| texture(stroke_tex, (c - vec2(0, 1) + 0.5) / map_px).r < 0.5;
		col = edge ? INK : vec3(0.78, 0.92, 0.93);
	}
	// vòng brush
	if (cursor.z > 0.0 && abs(length(p - cursor.xy) - cursor.z) < 0.6) col = vec3(0.95, 0.42, 0.38);
	ALBEDO = pow(col, vec3(2.2));   // màu viết theo sRGB
}

void light() {
	// một nắng: chỗ bị che tối ngả lạnh, không pha màu đèn (giữ đúng màu vẽ)
	DIFFUSE_LIGHT += mix(vec3(0.56, 0.62, 0.78), vec3(1.0), ATTENUATION) * step(0.0, dot(NORMAL, LIGHT));
}
