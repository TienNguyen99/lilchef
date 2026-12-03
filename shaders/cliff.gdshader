// Vách núi HD-2D: mesh khối dựng từ bản đồ (scripts/world/map_features.gd), texture PixelLab trải đúng 0.036 m/texel.
// Mặt đứng: đá (2 kiểu xen theo khối), rêu loang theo nhiễu, viền cỏ rủ rễ ở mép trên, chân vách tối dần (AO).
// Mặt trên: cỏ như nền làng; mùa đông phủ tuyết (snow = 1).
// COLOR.r = độ cao đỉnh cột / 4 (để biết mép trên ở đâu).
shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/cloud_shadow.gdshaderinc"

uniform sampler2D rock_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D rock_b_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D dark_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D lip_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D top_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_nearest, repeat_enable;
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float texel_m = 0.036;
uniform float tile_px = 32.0;
uniform float lip_rows = 20.0;      // số hàng pixel của viền cỏ + rễ
uniform float moss_amount = 0.35;
uniform float base_y = 0.0;         // chân vách (bờ hồ: đáy hồ sát bờ)
uniform float cloud_strength = 0.35;

varying vec3 wpos;
varying vec3 wnorm;
varying float top_y;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

vec3 tex_px(sampler2D t, vec2 px) {
	return texture(t, (mod(px, tile_px) + 0.5) / tile_px).rgb;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	top_y = COLOR.r * 4.0;
}

void fragment() {
	vec3 c;
	if (wnorm.y > 0.5) {
		vec2 px = floor(wpos.xz / texel_m);
		vec3 g = tex_px(top_tex, px) * vec3(0.9, 0.95, 0.92);
		c = mix(g, tex_px(snow_tex, px), snow);
	} else {
		// trục ngang dọc theo mặt vách, trục dọc tính từ mép trên xuống (viền cỏ luôn nằm ở mép)
		// vách cong: trải texture theo trục chính (x hoặc z) -> các đoạn liền nhau khớp vân đá
		vec2 tang = abs(wnorm.z) > abs(wnorm.x) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
		float u = floor(dot(wpos.xz, tang) / texel_m);
		float v = floor((top_y - wpos.y) / texel_m);
		vec2 px = vec2(u, v);
		vec2 blk = floor(px / tile_px);
		c = h21(blk + 3.1) > 0.5 ? tex_px(rock_tex, px) : tex_px(rock_b_tex, px);
		// rêu loang theo mảng lớn, đậm hơn ở nửa trên
		float m = n2(vec2(u, v * 1.6) * 0.035) * (1.0 - smoothstep(10.0, 60.0, v) * 0.5);
		if (m > 1.0 - moss_amount) c = tex_px(moss_tex, px);
		// chân vách: đá tối + AO
		float base_v = (wpos.y - base_y) / texel_m;
		if (base_v < 10.0 + 4.0 * h21(vec2(u, 1.0))) c = tex_px(dark_tex, px);
		c *= mix(0.6, 1.0, smoothstep(0.0, 0.9, wpos.y - base_y));
		// viền cỏ rủ rễ (mép răng cưa theo cột pixel)
		float lip = lip_rows - floor(3.0 * h21(vec2(floor(u / 2.0), 7.0)));
		if (v < lip) {
			vec3 l = tex_px(lip_tex, vec2(u, v));
			c = v < 6.0 ? mix(l, vec3(0.93, 0.96, 1.0), snow) : l;
		}
	}
	ALBEDO = c * (1.0 - cloud_strength * cloud_cover(wpos.xz));
	ROUGHNESS = 1.0;
}
