// Fill theo lớp, nét vẽ tay mượt (theo video tham chiếu): mask RGB = đường / nước / đá lát, còn lại là cỏ.
// Không có tile: mỗi điểm trên màn hình tự suy ra hình từ độ phủ mờ (blur) của mask quanh nó.
// Ưu tiên: nước > đá > đường > cỏ; đường đè nước = cầu gỗ.
shader_type canvas_item;

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec2 map_px = vec2(480.0, 270.0);
uniform sampler2D stroke_tex : filter_linear, repeat_disable;   // nét đang tô (trắng) = preview
uniform vec3 preview_col : source_color = vec3(0.78, 0.92, 0.93);

const vec3 GRASS_A = vec3(0.235, 0.565, 0.200);
const vec3 GRASS_B = vec3(0.380, 0.710, 0.270);
const vec3 GRASS_DK = vec3(0.150, 0.420, 0.170);
const vec3 INK = vec3(0.075, 0.140, 0.090);
const vec3 SAND = vec3(0.850, 0.715, 0.480);
const vec3 SAND_LT = vec3(0.910, 0.800, 0.590);
const vec3 SAND_DK = vec3(0.690, 0.545, 0.340);
const vec3 W_DEEP = vec3(0.035, 0.270, 0.330);
const vec3 W_MID = vec3(0.080, 0.430, 0.500);
const vec3 W_LT = vec3(0.200, 0.620, 0.690);
const vec3 STONE = vec3(0.800, 0.760, 0.630);
const vec3 STONE_LT = vec3(0.870, 0.840, 0.720);
const vec3 CRACK = vec3(0.530, 0.490, 0.380);
const vec3 CLIFF = vec3(0.600, 0.560, 0.440);
const vec3 WOOD = vec3(0.600, 0.410, 0.250);
const vec3 WOOD_LT = vec3(0.700, 0.500, 0.320);
const vec3 WOOD_INK = vec3(0.220, 0.140, 0.090);

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return vec2(h21(p), h21(p + 17.3)); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 5.2) * 0.3 + vnoise(p * 4.3 + 9.1) * 0.15; }

vec3 S(vec2 p) { return texture(mask_tex, p / map_px).rgb; }
// độ phủ trung bình của mask trong đĩa bán kính r
vec3 blur(vec2 p, float r) {
	vec3 a = S(p) * 2.0;
	float w = 2.0;
	for (int i = 0; i < 10; i++) {
		float an = float(i) * 0.6283;
		a += S(p + vec2(cos(an), sin(an)) * r);
		a += S(p + vec2(cos(an + 0.31), sin(an + 0.31)) * r * 0.5);
		w += 2.0;
	}
	return a / w;
}
// trường mép: > 0.5 là trong vùng; nhiễu làm mép lượn và lởm chởm như cỏ mọc
vec3 field(vec2 p) {
	vec3 f = blur(p, 2.2);
	float big = (fbm(p * 0.07) - 0.5) * 0.35;
	float fine = (vnoise(p * 1.3) - 0.5) * 0.14;
	return f + big + fine;
}
float aa(float x, float w) { return smoothstep(-w, w, x); }

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

vec3 grass(vec2 p) {
	vec3 c = mix(GRASS_A, GRASS_B, smoothstep(0.25, 0.8, fbm(p * 0.018)));
	c *= 0.94 + 0.1 * vnoise(p * 0.12);
	// nét cỏ ngắn rải đều
	vec2 cell = floor(p / 3.0);
	vec2 o = cell * 3.0 + 0.5 + h22(cell) * 2.0;
	float tilt = h21(cell + 3.3) - 0.5;
	float d = seg(p, o, o + vec2(tilt * 0.9, -1.4));
	float k = h21(cell + 7.7);
	if (k > 0.45) c = mix(c, k > 0.8 ? c * 1.18 : c * 0.78, 1.0 - smoothstep(0.12, 0.32, d));
	return c;
}

vec3 flowers(vec2 p, vec3 c, float amount) {
	vec2 cell = floor(p / 7.0);
	if (h21(cell + 1.7) > amount) return c;
	vec2 o = cell * 7.0 + 1.8 + h22(cell + 2.0) * 3.4;
	bool purple = h21(cell + 9.4) > 0.9;
	vec3 petal = purple ? vec3(0.62, 0.45, 0.85) : vec3(0.98, 0.70, 0.22);
	float dp = 9.0;
	for (int i = 0; i < 5; i++) {
		float an = float(i) * 1.2566 + h21(cell) * 6.0;
		dp = min(dp, length(p - o - vec2(cos(an), sin(an)) * 1.0));
	}
	c = mix(c, c * 0.55, 1.0 - smoothstep(0.8, 1.15, dp));      // viền tối nhẹ
	c = mix(c, petal, 1.0 - smoothstep(0.55, 0.78, dp));
	c = mix(c, vec3(1.0, 0.95, 0.65), 1.0 - smoothstep(0.3, 0.5, length(p - o)));
	return c;
}

vec3 path_col(vec2 p, float depth) {
	vec3 c = mix(SAND_DK, SAND, smoothstep(0.5, 0.7, depth));
	c = mix(c, SAND_LT, smoothstep(0.55, 0.8, fbm(p * 0.09)) * smoothstep(0.6, 0.9, depth));
	vec2 cell = floor(p / 4.0);                                    // sỏi nhỏ
	vec2 o = cell * 4.0 + 0.5 + h22(cell) * 3.0;
	if (h21(cell + 5.1) > 0.75) c = mix(c, SAND_DK * 0.9, 1.0 - smoothstep(0.25, 0.45, length(p - o)));
	return c;
}

vec3 water_col(vec2 p, float depth) {
	vec3 c = mix(W_MID, W_DEEP, smoothstep(0.55, 0.9, depth));
	// dòng chảy sáng giữa sông
	float flow = vnoise(vec2(p.x * 0.05 - TIME * 0.25, p.y * 0.35));
	c = mix(c, W_LT, smoothstep(0.62, 0.85, flow) * 0.55 * smoothstep(0.6, 0.85, depth));
	// bóng bờ phía trên đổ xuống mặt nước (nắng từ trên-trái)
	float land_above = 1.0 - blur(p - vec2(2.0, 4.5), 3.0).g;
	c *= 1.0 - 0.45 * smoothstep(0.15, 0.6, land_above);
	// lấp lánh
	vec2 cell = floor(p / 4.0);
	float tw = sin(TIME * 3.0 + h21(cell) * 40.0) * 0.5 + 0.5;
	vec2 o = cell * 4.0 + 0.5 + h22(cell) * 3.0;
	if (h21(cell + 8.8) > 0.88) c = mix(c, vec3(0.75, 0.95, 1.0), (1.0 - smoothstep(0.1, 0.28, length(p - o))) * tw);
	return c;
}

vec3 stone_col(vec2 p, float depth) {
	vec2 c0 = floor(p / 7.0);
	float f1 = 99.0, f2 = 99.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			vec2 cc = c0 + vec2(float(x), float(y));
			vec2 site = (cc + 0.15 + h22(cc) * 0.7) * 7.0;
			float dd = length(p - site);
			if (dd < f1) { f2 = f1; f1 = dd; id = cc; } else if (dd < f2) f2 = dd;
		}
	vec3 c = mix(STONE, STONE_LT, h21(id) * 0.8);
	c *= 0.96 + 0.08 * vnoise(p * 0.5);
	c = mix(CRACK, c, smoothstep(0.25, 0.55, f2 - f1));
	// cỏ mọc lấn vào kẽ đá gần mép
	float g = fbm(p * 0.06 + 3.0) - (depth - 0.5) * 0.9;
	if (g > 0.55) c = mix(c, grass(p), smoothstep(0.55, 0.62, g));
	return c;
}

vec3 bridge_col(vec2 p, float path_f) {
	float vx = 0.0, vy = 0.0;
	for (int i = 1; i <= 5; i++) {
		float s = float(i) * 2.0;
		vx += S(p + vec2(s, 0)).g + S(p - vec2(s, 0)).g;
		vy += S(p + vec2(0, s)).g + S(p - vec2(0, s)).g;
	}
	float a = vx >= vy ? p.y : p.x;
	float plank = floor(a / 2.2);
	vec3 c = mix(WOOD, WOOD_LT, h21(vec2(plank, 1.0)));
	c *= 0.92 + 0.1 * vnoise(vec2(vx >= vy ? p.x : p.y, plank) * vec2(0.6, 3.0));
	c = mix(WOOD_INK, c, smoothstep(0.08, 0.3, abs(fract(a / 2.2) - 0.5) * 2.2 - 0.0) );
	c = mix(c, WOOD_INK, 1.0 - smoothstep(0.03, 0.08, path_f - 0.5));   // tay vịn
	return c;
}

void fragment() {
	vec2 p = UV * map_px;
	vec3 f = field(p);
	vec3 deep = blur(p, 6.0);
	float w = 0.035;                                       // ~nửa điểm ảnh của độ phủ
	float in_w = aa(f.g - 0.5, w), in_p = aa(f.r - 0.5, w), in_s = aa(f.b - 0.5, w);

	// cỏ + hoa (mảng hoa theo nhiễu lớn, dày hơn dọc đường)
	vec3 c = grass(p);
	float near_path = smoothstep(0.0, 0.25, blur(p, 9.0).r) * (1.0 - in_p);
	float patch = smoothstep(0.6, 0.75, fbm(p * 0.03 + 11.0));
	c = flowers(p, c, max(patch * 0.45, near_path * 0.35) * (1.0 - smoothstep(0.0, 0.2, deep.g)));
	// bóng sân đá đổ lên cỏ
	float st_sh = blur(p - vec2(3.0, 5.0), 3.0).b;
	c *= 1.0 - 0.35 * smoothstep(0.2, 0.6, st_sh) * (1.0 - in_s);

	// đường đất: mép mềm, cỏ lấn
	c = mix(c, path_col(p, f.r), in_p);

	// sân đá: mặt lát + vách mép + viền
	vec3 sc = stone_col(p, f.b);
	// mép nam: vách đá dày ~4 texel lộ ra dưới mặt lát, có nét mực ngăn cách
	float below = field(p + vec2(0.0, 4.0)).b;
	vec3 cliff = CLIFF * (0.78 + 0.22 * vnoise(vec2(p.x * 0.9, p.y * 0.25)));
	cliff = mix(cliff, CRACK, smoothstep(0.6, 0.8, vnoise(vec2(p.x * 1.3, 2.0))) * 0.7);
	cliff *= 0.85 + 0.15 * smoothstep(0.0, 0.5, below);
	float top = aa(below - 0.5, w);
	sc = mix(cliff, sc, top);
	sc = mix(INK * 1.6, sc, 1.0 - (1.0 - smoothstep(0.0, 0.06, abs(below - 0.5))) * step(0.05, 1.0 - top + top));
	sc = mix(INK * 1.6, sc, aa(f.b - 0.535, w * 0.6));
	c = mix(c, sc, in_s);

	// nước: viền bờ mực + bọt ở bờ dưới
	vec3 wc = water_col(p, f.g);
	float land_below = 1.0 - blur(p + vec2(0.0, 2.5), 1.5).g;
	float foam = (1.0 - aa(f.g - 0.57, w)) * smoothstep(0.2, 0.6, land_below) * step(0.35, vnoise(p * 0.8 + TIME * 0.6));
	wc = mix(wc, vec3(0.88, 0.97, 0.98), foam * 0.85);
	float bridge = in_w * in_p;
	vec3 out_w = mix(wc, bridge_col(p, f.r), bridge);
	c = mix(c, INK, aa(f.g - 0.47, w) * (1.0 - in_w) * (1.0 - in_p * 0.0));
	c = mix(c, out_w, in_w);
	// preview nét đang tô: mảng xanh nhạt phẳng, mép lượn như vùng thật, viền mực, mép trên hơi tối
	float st = 0.0, sw = 0.0;
	for (int i = 0; i < 10; i++) {
		float an = float(i) * 0.6283;
		st += texture(stroke_tex, (p + vec2(cos(an), sin(an)) * 2.2) / map_px).r;
		st += texture(stroke_tex, (p + vec2(cos(an + 0.31), sin(an + 0.31)) * 1.1) / map_px).r;
		sw += 2.0;
	}
	float sf = st / sw + (fbm(p * 0.07) - 0.5) * 0.35 + (vnoise(p * 1.3) - 0.5) * 0.14;
	if (sf > 0.4) {
		float above = texture(stroke_tex, (p - vec2(1.5, 3.0)) / map_px).r;
		vec3 pc = preview_col * (1.0 - 0.12 * (1.0 - above));
		pc = mix(INK, pc, aa(sf - 0.53, w));
		c = mix(c, pc, aa(sf - 0.47, w));
	}
	COLOR = vec4(c, 1.0);
}
