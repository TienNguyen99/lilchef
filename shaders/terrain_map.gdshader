// Nền làng vẽ theo bản đồ pixel (assets/maps/village_map.png, tools/gen_village_map.py):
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
uniform float edge_jitter = 0.32;              // mét: độ lởm chởm của mép vùng
uniform float cloud_strength = 0.35;
// lỗ hồ trũng (x, z, bán kính): bỏ nền trong đúng hình bờ (scripts/life/pond.gd dựng lòng hồ + vách bờ)
#include "res://shaders/blob_shape.gdshaderinc"
uniform vec3 hole = vec3(0.0, 0.0, 0.0);
varying vec3 wpos;

uniform float meander_m = 0.45;               // mét: độ uốn lượn lớn của mép vùng
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

bool near(vec3 a, vec3 b) { return distance(a, b) < 0.06; }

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

void fragment() {
	if (hole.z > 0.0 && blob_r((wpos.xz - hole.xy) / (2.0 * hole.z)) < 1.0) discard;
	vec2 cell = floor(wpos.xz / texel_m);
	// đọc bản đồ ở vị trí lệch: (1) uốn lượn lớn theo nhiễu -> mép vùng cong tự nhiên, không theo ô 0.5 m;
	// (2) rải chấm theo cụm 2 texel -> dải chuyển tiếp lốm đốm pixel (cát lẫn đất, đất lẫn cỏ)
	vec2 meander = (vec2(n2(wpos.xz * 0.7), n2(wpos.xz * 0.7 + 17.3)) - 0.5) * 2.0 * meander_m;
	vec2 jit = meander + (vec2(h21(floor(cell / 2.0)), h21(floor(cell / 2.0) + 9.1)) - 0.5) * 2.0 * edge_jitter;
	vec2 muv = (wpos.xz + jit - map_origin) / (map_cell * vec2(textureSize(map_tex, 0)));
	vec3 k = vec3(0.24, 0.53, 0.28);   // ngoài bản đồ = rừng
	if (muv.x >= 0.0 && muv.y >= 0.0 && muv.x <= 1.0 && muv.y <= 1.0) k = texture(map_tex, muv).rgb;
	vec3 g = tile(grass_tex, cell, true);
	vec3 c = g;
	if (near(k, vec3(0.243, 0.537, 0.282))) c = g * vec3(0.82, 0.9, 0.85);          // cỏ cao
	else if (near(k, vec3(0.149, 0.361, 0.259)) || near(k, vec3(0.098, 0.235, 0.243))) c = g * vec3(0.62, 0.72, 0.7);   // rừng / gốc cây
	else if (near(k, vec3(0.722, 0.435, 0.314))) c = tile(dirt_tex, cell, true);       // đường chính
	else if (near(k, vec3(0.761, 0.522, 0.412))) c = tile(pebble_tex, cell, true);     // lối mòn / sân nhà
	else if (near(k, vec3(0.545, 0.608, 0.706))) c = tile(stone_tex, cell, true);      // sân đá
	else if (near(k, vec3(0.894, 0.651, 0.447)) || near(k, vec3(0.910, 0.718, 0.588))) c = tile(sand_tex, cell, true);   // bờ cát / dưới cầu
	else if (near(k, vec3(0.0, 0.6, 0.859)) || near(k, vec3(0.071, 0.306, 0.537))) c = tile(sand_tex, cell, true) * 0.8; // lòng suối
	else if (near(k, vec3(0.243, 0.153, 0.192))) c = tile(floor_tex, cell, false);     // nền nhà
	else if (near(k, vec3(0.996, 0.682, 0.204))) {                                      // ruộng: luống đất
		c = tile(dirt_tex, cell, true) * (mod(floor(wpos.z / 0.36), 2.0) < 1.0 ? 0.8 : 1.0);
	}
	else if (near(k, vec3(0.710, 0.314, 0.533))) c = tile(dirt_tex, cell, true) * 0.85; // vườn thơm
	ALBEDO = c * (1.0 - cloud_strength * cloud_cover(wpos.xz));
	ROUGHNESS = 1.0;
}
