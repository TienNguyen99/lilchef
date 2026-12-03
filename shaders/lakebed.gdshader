// Lòng hồ + bãi (scripts/life/pond.gd): vật liệu theo độ cao, như ngoài tự nhiên:
// cát khô (trên bãi) -> cát ướt sẫm (sát mép nước) -> dải sỏi ngay dưới mép nước (sóng đánh trôi cát)
// -> cát dưới nước -> bùn sẫm ở chỗ sâu (nước lặng, cặn lắng). Ranh giới lởm chởm theo cụm pixel.
shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/map_jitter.gdshaderinc"

uniform sampler2D sand_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D pebble_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_nearest, repeat_enable;
uniform vec3 rocks = vec3(0.0);     // mũi đá (x, z, bán kính): đá thay cho cát
uniform float water_y = -0.35;
uniform float silt_depth = 0.6;     // sâu hơn mặt nước bao nhiêu thì thành bùn
uniform float texel_m = 0.036;
uniform float tile_px = 32.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 tex_px(sampler2D t, vec2 px) {
	return texture(t, (mod(px, tile_px) + 0.5) / tile_px).rgb;
}

void fragment() {
	vec2 px = floor(wpos.xz / texel_m);
	// rung độ cao theo cụm 2 texel + nhiễu lớn -> dải vật liệu lởm chởm, không thành vòng tròn đều
	float jit = (mj_h21(floor(px / 2.0)) - 0.5) * 0.08 + (mj_n2(wpos.xz * 0.8) - 0.5) * 0.12;
	float y = wpos.y + jit;
	vec3 sand = tex_px(sand_tex, px);
	vec3 peb = tex_px(pebble_tex, px);
	vec3 c;
	bool rocky = rocks.z > 0.0 && distance(wpos.xz, rocks.xy) < rocks.z + jit * 3.0;
	if (y > 0.05) c = tex_px(grass_tex, px) * 0.92;                       // đỉnh đảo: cỏ
	else if (rocky && y > water_y - 0.3) c = tex_px(stone_tex, px) * (y > water_y ? 1.0 : 0.7);   // mũi đá
	else if (y > water_y + 0.14) c = sand;                                // cát khô
	else if (y > water_y - 0.02) c = sand * vec3(0.74, 0.7, 0.68);        // cát ướt
	else if (y > water_y - 0.28) c = peb * vec3(0.82, 0.84, 0.82);        // sỏi mép nước
	else if (y > water_y - silt_depth) {
		c = sand * 0.88;                                                   // cát dưới nước, lác đác sỏi
		if (mj_h21(floor(px / 3.0) + 4.2) > 0.93) c = peb * 0.8;
	} else {
		c = sand * vec3(0.5, 0.56, 0.5);                                   // bùn
		if (mj_n2(wpos.xz * 1.6) > 0.62) c *= 0.82;                        // mảng bùn sẫm
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
