// Nền làng vẽ theo bản đồ pixel (assets/world/maps/village_map.png, tools/gen_village_map.py):
// mỗi chấm màu = một loại địa hình -> texture PixelLab tương ứng, trải đúng 0.036 m/texel.
// Mép giữa các vùng lởm chởm theo ô pixel (rung vị trí đọc bản đồ) để không thành ô vuông 0.5 m.
shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/cloud_shadow.gdshaderinc"

uniform sampler2D map_tex : filter_nearest, repeat_disable;
uniform vec2 map_origin = vec2(-20.0, -14.0);   // góc trên trái bản đồ (x, z) mét
uniform float map_cell = 0.5;                  // mét mỗi chấm
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D sand_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D pebble_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D floor_tex : source_color, filter_nearest, repeat_enable;
uniform float texel_m = 0.036;
uniform float tile_px = 32.0;
uniform float edge_jitter = 0.0;               // mét: lốm đốm mép vùng (0 = mép cong liền, viền 1 px)
uniform float cloud_strength = 0.0;
uniform bool palette_lock = true;   // khoá màu nền về bảng ít màu (Endesga)
// lỗ hồ trũng (x, z, bán kính): bỏ nền trong đúng hình bờ (scripts/life/pond.gd dựng lòng hồ + vách bờ)
#include "res://shaders/blob_shape.gdshaderinc"
uniform vec3 hole = vec3(0.0, 0.0, 0.0);
#include "res://shaders/lake_shape.gdshaderinc"
uniform bool lake_cut = true;   // hồ lớn phía nam: bỏ nền từ đầu bãi cát trở xuống (MapFeatures dựng lòng hồ)
varying vec3 wpos;

uniform float meander_m = 0.45;               // mét: độ uốn lượn lớn của mép vùng
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
#include "res://shaders/map_jitter.gdshaderinc"

bool near(vec3 a, vec3 b) { return distance(a, b) < 0.06; }

// Bảng màu nền (Endesga 32, 13 màu): 4 lục, 3 đất, 2 cát, 3 đá, 1 mực
const vec3 PAL[13] = vec3[13](
	vec3(0.098, 0.235, 0.243), vec3(0.149, 0.361, 0.259), vec3(0.243, 0.537, 0.282), vec3(0.388, 0.780, 0.302),
	vec3(0.243, 0.153, 0.192), vec3(0.451, 0.243, 0.224), vec3(0.722, 0.435, 0.314),
	vec3(0.894, 0.651, 0.447), vec3(0.918, 0.831, 0.667),
	vec3(0.149, 0.169, 0.267), vec3(0.227, 0.267, 0.400), vec3(0.353, 0.412, 0.533),
	vec3(0.094, 0.078, 0.145));

vec3 snap(vec3 lin) {
	vec3 c = pow(max(lin, vec3(0.0)), vec3(1.0 / 2.2));   // texture source_color ở không gian tuyến tính -> so trong sRGB
	vec3 best = PAL[0];
	float bd = 1e9;
	for (int i = 0; i < 13; i++) {
		vec3 d = c - PAL[i];
		float e = d.r * d.r * 2.0 + d.g * d.g * 4.0 + d.b * d.b * 3.0;
		if (e < bd) { bd = e; best = PAL[i]; }
	}
	return pow(best, vec3(2.2));
}

// loại địa hình ở một ô texel (đọc bản đồ có uốn lượn, giống hệt fragment)
vec3 kind_at(vec2 cell) {
	vec2 w = (cell + 0.5) * texel_m;
	return map_smooth(map_tex, w + map_jit(w, texel_m, meander_m, edge_jitter), map_origin, map_cell, vec3(0.243, 0.537, 0.282));
}

bool grassy(vec3 k) {
	return near(k, vec3(0.243, 0.537, 0.282)) || near(k, vec3(0.149, 0.361, 0.259)) || near(k, vec3(0.098, 0.235, 0.243));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 tile(sampler2D t, vec2 cell, bool vary) {
	vec2 local = mod(cell, tile_px);
	if (vary) {
		float r = h21(floor(cell / tile_px) + 17.0);
		if (r > 0.5) local.x = tile_px - 1.0 - local.x;
		if (fract(r * 7.31) > 0.5) local.y = tile_px - 1.0 - local.y;
	}
	return texture(t, (local + 0.5) / tile_px).rgb;
}

vec3 map_k(vec2 w) {
	return map_smooth(map_tex, w, map_origin, map_cell, vec3(0.0));
}

bool is_water(vec3 k) { return near(k, vec3(0.0, 0.6, 0.859)) || near(k, vec3(0.071, 0.306, 0.537)); }

void fragment() {
	if (hole.z > 0.0 && blob_r((wpos.xz - hole.xy) / (2.0 * hole.z)) < 1.0) discard;
	if (lake_cut && wpos.z > lake_z(wpos.x) - lake_beach) discard;
	vec2 cell = floor(wpos.xz / texel_m);
	// đọc bản đồ ở vị trí lệch: (1) uốn lượn lớn theo nhiễu -> mép vùng cong tự nhiên, không theo ô 0.5 m;
	// (2) rải chấm theo cụm 2 texel -> dải chuyển tiếp lốm đốm pixel (cát lẫn đất, đất lẫn cỏ)
	vec2 jit = map_jit((cell + 0.5) * texel_m, texel_m, meander_m, edge_jitter);
	vec3 k = kind_at(cell);   // ngoài bản đồ = cỏ cao
	vec3 g = tile(grass_tex, cell, true);
	vec3 c = g;
	if (near(k, vec3(0.243, 0.537, 0.282))) c = g * vec3(0.82, 0.9, 0.85);          // cỏ cao
	else if (near(k, vec3(0.149, 0.361, 0.259)) || near(k, vec3(0.098, 0.235, 0.243))) c = g * vec3(0.62, 0.72, 0.7);   // rừng / gốc cây
	else if (near(k, vec3(0.722, 0.435, 0.314))) c = tile(dirt_tex, cell, true);       // đường chính
	else if (near(k, vec3(0.761, 0.522, 0.412))) c = tile(pebble_tex, cell, true);     // lối mòn / sân nhà
	else if (near(k, vec3(0.545, 0.608, 0.706))) c = tile(stone_tex, cell, true);      // sân đá
	else if (near(k, vec3(0.894, 0.651, 0.447)) || near(k, vec3(0.910, 0.718, 0.588))) {   // bờ cát / dưới cầu
		// sát nước: cát ướt sẫm, sát hơn nữa: sỏi (nước đánh trôi cát)
		vec2 wq = wpos.xz + jit;
		float wet = 0.0;
		for (int i = 0; i < 8; i++) {
			float an = float(i) * 0.785;
			wet = max(wet, is_water(map_k(wq + vec2(cos(an), sin(an)) * 0.22)) ? 2.0 : 0.0);
			wet = max(wet, is_water(map_k(wq + vec2(cos(an), sin(an)) * 0.5)) ? 1.0 : 0.0);
		}
		c = tile(sand_tex, cell, true);
		if (wet > 1.5) c = tile(pebble_tex, cell, true) * vec3(0.6, 0.6, 0.6);   // sỏi ướt (sẫm, khỏi lẫn với bọt)
		else if (wet > 0.5) c *= vec3(0.76, 0.72, 0.7);
	}
	else if (near(k, vec3(0.071, 0.306, 0.537))) {                                      // lòng suối sâu: sỏi đá to, sẫm
		c = tile(pebble_tex, cell, true) * 0.7;
		if (mj_h21(floor(cell / 4.0) + 2.7) > 0.8) c = tile(stone_tex, cell, true) * 0.62;
	}
	else if (near(k, vec3(0.0, 0.6, 0.859))) {                                          // lòng suối nông: sỏi lẫn cát
		c = mj_n2(wpos.xz * 2.2) > 0.42 ? tile(pebble_tex, cell, true) * 0.82 : tile(sand_tex, cell, true) * 0.78;
	}
	else if (near(k, vec3(0.243, 0.153, 0.192))) c = tile(floor_tex, cell, false);     // nền nhà
	else if (near(k, vec3(0.996, 0.682, 0.204))) {                                      // ruộng: luống đất
		c = tile(dirt_tex, cell, true) * (mod(floor(wpos.z / 0.36), 2.0) < 1.0 ? 0.8 : 1.0);
	}
	else if (near(k, vec3(0.710, 0.314, 0.533))) c = tile(dirt_tex, cell, true) * 0.85; // vườn thơm
	c *= (1.0 - cloud_strength * cloud_cover(wpos.xz));
	// mép vùng: viền 1 texel sẫm; cỏ phía trên (bắc) đổ mép 2 texel xuống lối đi -> có độ nổi, không khối vuông
	vec3 k0 = k;
	bool g0 = grassy(k0);
	vec3 kn = kind_at(cell + vec2(0.0, -1.0));
	vec3 kn2 = kind_at(cell + vec2(0.0, -2.0));
	vec3 ks = kind_at(cell + vec2(0.0, 1.0));
	vec3 ke = kind_at(cell + vec2(1.0, 0.0));
	vec3 kw = kind_at(cell + vec2(-1.0, 0.0));
	if (!g0 && (grassy(kn) || grassy(kn2))) c *= 0.55;                       // bóng mép cỏ
	else if (g0 && (!grassy(ks) && !is_water(ks) && distance(ks, k0) > 0.06)) c *= 0.6;   // viền dưới mép cỏ
	else if (distance(ke, k0) > 0.06 || distance(kw, k0) > 0.06) c *= 0.78;   // viền cạnh bên
	ALBEDO = palette_lock ? snap(c) : c;
	ROUGHNESS = 1.0;
}


// Bóng nắng sắc theo bậc (như arena_soil ở màn chiến đấu): bóng sprite rõ, mép pixel, giữ màu nắng theo giờ.
uniform float shadow_dark = 0.4;
void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	if (LIGHT_IS_DIRECTIONAL) {
		float a = step(0.5, ATTENUATION);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ndl * mix(shadow_dark, 1.0, a);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ndl * ATTENUATION;
	}
}
