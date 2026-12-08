// Sàn đá phiến tự vẽ bằng shader: phiến đá có gờ vát, khe đất, vết nứt, sỏi, mặt đá lồi lõm.
// Độ lồi lõm được tính thành pháp tuyến nên đèn chiếu xiên sẽ bắt từng gờ đá.
// Mọi thông số chỉnh trong vật liệu (assets/world/materials/run/arena_floor.tres).
shader_type spatial;
#include "res://shaders/cloud_shadow.gdshaderinc"
render_mode diffuse_burley;

group_uniforms Stone;
uniform vec3 stone_light : source_color = vec3(0.47, 0.43, 0.39);
uniform vec3 stone_dark : source_color = vec3(0.24, 0.22, 0.21);
uniform vec3 grout : source_color = vec3(0.13, 0.11, 0.095);
uniform vec3 dirt : source_color = vec3(0.23, 0.18, 0.13);
uniform vec3 scorch : source_color = vec3(0.07, 0.05, 0.045);
/** Cỡ phiến đá (lớn = phiến nhỏ hơn) */
uniform float tile_scale = 0.75;
/** Độ rộng khe giữa các phiến */
uniform float grout_width : hint_range(0.0, 0.3) = 0.04;
/** Độ vát mép phiến */
uniform float bevel : hint_range(0.01, 0.5) = 0.2;
group_uniforms Detail;
/** Độ sâu lồi lõm (ảnh hưởng ánh sáng) */
uniform float bump_strength : hint_range(0.0, 3.0) = 1.6;
/** Mật độ vết nứt trên mặt phiến */
uniform float crack_amount : hint_range(0.0, 1.0) = 0.45;
/** Lượng đất cát phủ */
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.35;
/** Vệt cháy sém lan từ giữa sân (0 = không) */
uniform float scorch_amount : hint_range(0.0, 1.0) = 0.5;
uniform float scorch_radius = 7.0;
/** 0 = mịn; > 0: lượng tử hoá theo số "pixel" trên 1 mét cho hợp pixel art */
uniform float pixel_density = 0.0;
group_uniforms Embers;
uniform vec3 ember : source_color = vec3(1.0, 0.35, 0.08);
uniform float ember_amount : hint_range(0.0, 3.0) = 0.6;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += vnoise(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

// x = khoảng cách tới mép phiến, y = số ngẫu nhiên của phiến
vec2 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g) * 0.75 + 0.125;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), hash(id));
}

// độ cao mặt sàn tại điểm p (0 = đáy khe, ~1 = mặt phiến)
float height_at(vec2 p, out vec2 cell, out float crack) {
	// mép phiến hơi méo cho tự nhiên
	vec2 q = p + (vec2(fbm(p * 1.3), fbm(p * 1.3 + 5.2)) - 0.5) * 0.35;
	cell = voronoi(q * tile_scale);
	float e = cell.x / tile_scale;
	float plate = smoothstep(grout_width, grout_width + bevel, e);
	float tilt = (hash(vec2(cell.y, 3.1)) - 0.5) * 0.12;   // mỗi phiến hơi nghiêng / lún khác nhau
	float surf = fbm(p * 3.0) * 0.18 + vnoise(p * 14.0) * 0.05;
	float ridge = 1.0 - abs(fbm(p * 1.1 + 20.0) * 2.0 - 1.0);
	crack = smoothstep(1.0 - 0.06 * crack_amount, 1.0, ridge) * plate;
	return plate * (0.8 + tilt + surf) - crack * 0.35;
}

void fragment() {
	vec2 p = world_pos.xz;
	if (pixel_density > 0.0) {
		p = floor(p * pixel_density) / pixel_density;
	}
	vec2 cell;
	float crack;
	float h = height_at(p, cell, crack);
	// pháp tuyến từ độ cao (sai phân hữu hạn)
	float eps = pixel_density > 0.0 ? 1.0 / pixel_density : 0.02;
	vec2 c2;
	float k2;
	float hx = height_at(p + vec2(eps, 0.0), c2, k2);
	float hz = height_at(p + vec2(0.0, eps), c2, k2);
	vec3 n = normalize(vec3(-(hx - h) / eps * 0.06 * bump_strength, 1.0, -(hz - h) / eps * 0.06 * bump_strength));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float plate = smoothstep(0.05, 0.5, h);
	float tone = cell.y * 0.55 + fbm(p * 2.2) * 0.45;
	vec3 c = mix(stone_dark, stone_light, tone);
	// đốm khoáng nhỏ trên mặt đá
	c *= 0.82 + 0.3 * fbm(p * 9.0) + 0.1 * vnoise(p * 40.0);
	// đất cát đọng ở khe + chỗ trũng
	float d = clamp((1.0 - plate) * 0.8 + smoothstep(0.55, 0.8, fbm(p * 0.5 + 7.0)) * dirt_amount, 0.0, 1.0);
	c = mix(c, dirt * (0.8 + 0.4 * vnoise(p * 25.0)), d * dirt_amount * 1.4);
	c = mix(grout, c, smoothstep(0.0, 0.12, h));
	// sỏi lấm tấm trong khe
	float pebble = step(0.82, vnoise(p * 22.0)) * (1.0 - plate);
	c = mix(c, stone_light * 0.8, pebble * 0.6);
	c = mix(c, grout, crack * 0.8);
	// cháy sém lan từ giữa sân
	float sc = (1.0 - smoothstep(0.0, scorch_radius, length(world_pos.xz) + (fbm(p * 0.7) - 0.5) * 4.0)) * scorch_amount;
	c = mix(c, scorch, sc * 0.75);

	ALBEDO = c * (1.0 - 0.35 * cloud_cover((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz));
	ROUGHNESS = mix(0.95, 0.72, plate * (1.0 - d));
	SPECULAR = 0.35;
	AO = mix(0.35, 1.0, smoothstep(0.0, 0.4, h));
	AO_LIGHT_AFFECT = 0.5;
	// than hồng âm ỉ trong khe nứt ở vùng cháy sém
	float glow = (crack + (1.0 - plate) * 0.4) * sc;
	EMISSION = ember * glow * ember_amount * (0.65 + 0.35 * sin(TIME * 1.6 + cell.y * 30.0));
}
