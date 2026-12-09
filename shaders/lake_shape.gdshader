shader_type canvas_item;
// Hồ vẽ theo từng pixel (không theo ô 32 px): mép tròn lượn, bọt 1 px, nước nhạt 1 px, bãi cát có viền như autotile cát.
// Màu lấy từ tile có sẵn (water_anim 4 khung, sand). Đặt trên ColorRect trong village_ground.tscn, 1 px = 1 texel nền.
uniform sampler2D water_tex : filter_nearest, repeat_enable;
uniform sampler2D sand_tex : filter_nearest, repeat_enable;
uniform vec2 center = vec2(300.0, 200.0);     // px, trong ColorRect
uniform vec2 radius = vec2(280.0, 150.0);     // px
uniform float wobble = 0.08;                  // độ lượn mép (tỉ lệ bán kính)
uniform float seed = 1.3;
uniform float sand_px = 30.0;                 // bề rộng bãi cát
uniform float frame_time = 0.35;
uniform float depth_px = 70.0;                // từ bờ tới chỗ sâu nhất (px)
uniform float anim_fps = 8.0;                 // sóng nhảy theo khung như pixel art
const vec4 DEEP = vec4(0.071, 0.306, 0.537, 1.0);
const vec4 MID = vec4(0.0, 0.6, 0.859, 1.0);
const vec3 SHALLOW_TINT = vec3(0.45, 0.82, 0.92);
// mép cỏ vẽ tròn rồi trong suốt dần vào cỏ tile bên dưới (cùng ô ruột của grass_blob, khớp lưới 32 px)
uniform sampler2D grass_tex : filter_nearest;
uniform ivec2 grass_cell = ivec2(192, 160);   // px: ô ruột (đủ 8 hướng) trong grass_blob.png
uniform vec2 grid_off = vec2(0.0);            // vị trí ColorRect mod 32
uniform float grass_px = 8.0;
const vec4 FOAM = vec4(0.753, 0.796, 0.863, 1.0);
const vec4 LITE = vec4(0.0, 0.6, 0.859, 1.0);
const vec4 INK = vec4(0.094, 0.078, 0.145, 1.0);      // viền mực của autotile cỏ
const vec4 GLITE = vec4(0.388, 0.780, 0.302, 1.0);    // 1 px cỏ sáng sau viền

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float shape_r(vec2 d) {
	float a = atan(d.y, d.x);
	float c = cos(a), s = sin(a);
	float r = radius.x * radius.y / sqrt(pow(radius.y * c, 2.0) + pow(radius.x * s, 2.0));
	float w = 0.55 * sin(2.0 * a + seed) + 0.3 * sin(3.0 * a + 2.1 * seed) + 0.15 * sin(5.0 * a + 0.7 * seed);
	return r * (1.0 + wobble * w);
}

float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
uniform float caustic_width = 0.035;          // bề dày vằn sáng (nhỏ = mảnh)
uniform float refract_px = 2.0;               // đáy cát lệch tối đa bao nhiêu px (méo theo nhiễu)

// nước trong: nông thấy cát đáy, sâu dần (dither Bayer 2x2 ở ranh dải), vệt sóng trôi, lấp lánh, sóng vỗ bờ
vec4 water(vec2 p, ivec2 ip, float dist, float ang) {
	float t = floor(TIME * anim_fps) / anim_fps;
	float depth = clamp(-dist / depth_px, 0.0, 1.0);
	float bayer = (mod(p.x, 2.0) < 1.0 ? (mod(p.y, 2.0) < 1.0 ? 0.0 : 0.5) : (mod(p.y, 2.0) < 1.0 ? 0.75 : 0.25)) - 0.375;
	float band = floor(depth * 3.0 + bayer * 0.9);
	// hai lớp nhiễu trôi ngược chiều: méo đáy (lệch nguyên px) + vằn caustics (chỗ hai lớp gần bằng nhau)
	vec2 q = p * 0.035;
	float n1 = vnoise(q + vec2(t * 0.30, t * 0.12));
	float n2 = vnoise(q * 1.35 - vec2(t * 0.22, t * 0.17) + 7.3);
	bool caustic = abs(n1 - n2) < caustic_width;
	vec4 c;
	if (band < 1.0) {
		ivec2 rp = ip + ivec2(floor((vec2(n1, n2) - 0.5) * 2.0 * refract_px + 0.5));
		vec3 bed = texelFetch(sand_tex, ivec2(int(mod(float(rp.x), 32.0)), int(mod(float(rp.y), 32.0))), 0).rgb;
		c = vec4(bed * SHALLOW_TINT, 1.0);
		if (caustic) {
			c = vec4(min(bed * SHALLOW_TINT * 1.35, vec3(1.0)), 1.0);
		}
	} else if (band < 2.0) {
		c = caustic ? vec4(0.173, 0.71, 0.9, 1.0) : MID;
	} else {
		c = caustic && h21(floor(p * 0.5)) > 0.5 ? MID : DEEP;
	}
	// vệt sóng: đoạn ngang 3-7 px trên các hàng uốn lượn, trôi chậm sang phải
	float row = p.y + 3.0 * sin(p.x * 0.045 + t * 0.9);
	float lane = floor(row / 11.0);
	float seg = floor((p.x - t * 6.0 * (0.6 + h21(vec2(lane, 3.0)))) / 13.0);
	float on = step(0.55, h21(vec2(seg, lane)));
	float len = 3.0 + floor(h21(vec2(lane, seg + 9.0)) * 5.0);
	float xin = mod(p.x - t * 6.0 * (0.6 + h21(vec2(lane, 3.0))), 13.0);
	float blink = step(0.25, fract(t * 0.35 + h21(vec2(seg, lane + 5.0))));
	if (mod(row, 11.0) < 1.0 && xin < len && on * blink > 0.5 && depth > 0.08) {
		c = band < 2.0 ? FOAM : MID;
	}
	// lấp lánh
	if (h21(floor(p) + floor(t * 2.0) * 17.0) > 0.9993 && depth > 0.2) {
		c = vec4(1.0);
	}
	// sóng vỗ bờ: đường bọt thứ hai chạy vào ra theo từng đoạn bờ
	float lap = 3.0 + floor(3.5 * (0.5 + 0.5 * sin(t * 1.3 + ang * 4.0)));
	if (floor(-dist) == lap) {
		c = FOAM;
	}
	return c;
}

void fragment() {
	vec2 p = floor(lp) + 0.5;
	vec2 d = p - center;
	float dist = length(d) - shape_r(d);   // < 0 trong nước, px theo tia
	float dw = floor(dist);
	ivec2 ip = ivec2(floor(p));
	if (dw < -2.0) {
		COLOR = water(p, ip, dist, atan(d.y, d.x));
	} else if (dw < -1.0) {
		COLOR = LITE;
	} else if (dw < 0.0) {
		COLOR = FOAM;
	} else if (dw < sand_px) {
		COLOR = texelFetch(sand_tex, ivec2(ip.x % 32, ip.y % 32), 0);
	} else if (dw < sand_px + 1.0) {
		COLOR = INK;
	} else if (dw < sand_px + 2.0) {
		COLOR = GLITE;
	} else if (dw < sand_px + grass_px) {
		ivec2 g = (ip + ivec2(grid_off)) % 32;
		COLOR = texelFetch(grass_tex, grass_cell + g, 0);
	} else {
		COLOR = vec4(0.0);
	}
}
