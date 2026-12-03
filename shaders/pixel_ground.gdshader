// Nền HD-2D: texture pixel PixelLab trải theo tọa độ thế giới (đúng 0.036 m/texel),
// trộn mảng tex_b (đất / sỏi) theo nhiễu chia ô pixel, nhận bóng mây.
shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/cloud_shadow.gdshaderinc"
#include "res://shaders/blob_shape.gdshaderinc"

uniform sampler2D tex_a : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_b : source_color, filter_nearest, repeat_enable;
uniform float texel_m = 0.036;
uniform float tile_px = 32.0;
// tỉ lệ diện tích tex_b (0 = không có)
uniform float b_amount : hint_range(0.0, 1.0) = 0.0;
uniform float patch_scale = 0.18;
uniform float cloud_strength = 0.35;
// lật ngẫu nhiên từng ô texture -> bớt lộ lưới lặp
uniform bool vary_tiles = false;
// lòng hồ: chỉ vẽ trong hình bờ hồ (shape_amp > 0), nới rộng thêm blob_margin
uniform float blob_margin = 0.0;
varying vec2 v_uv;
varying vec3 wpos;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	vec2 cell = floor(wpos.xz / texel_m);          // ô pixel
	if (shape_amp > 0.0 && blob_r(v_uv - 0.5) > 1.0 + blob_margin) discard;
	vec2 local = mod(cell, tile_px);
	if (vary_tiles) {
		float r = h21(floor(cell / tile_px) + 17.0);
		if (r > 0.5) local.x = tile_px - 1.0 - local.x;
		if (fract(r * 7.31) > 0.5) local.y = tile_px - 1.0 - local.y;
	}
	vec2 uv = (local + 0.5) / tile_px;
	vec3 c = texture(tex_a, uv).rgb;
	if (b_amount > 0.0) {
		vec2 q = cell * texel_m * patch_scale;
		float m = n2(q) * 0.7 + n2(q * 2.3 + 7.0) * 0.3;
		// mép mảng lởm chởm theo pixel
		m += (h21(cell) - 0.5) * 0.08;
		if (m < b_amount * 0.75) c = texture(tex_b, uv).rgb;
	}
	ALBEDO = c * (1.0 - cloud_strength * cloud_cover(wpos.xz));
	ROUGHNESS = 1.0;
}
