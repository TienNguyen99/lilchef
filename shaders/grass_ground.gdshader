// Nền cỏ ngoài trời: cỏ loang màu, mảng đất, hoa nhỏ, bóng mây trôi. Lượng tử hoá theo pixel thế giới.
shader_type spatial;
#include "res://shaders/cloud_shadow.gdshaderinc"

uniform vec3 grass_a : source_color = vec3(0.38, 0.55, 0.24);
uniform vec3 grass_b : source_color = vec3(0.22, 0.38, 0.15);
uniform vec3 dirt : source_color = vec3(0.45, 0.34, 0.22);
uniform vec3 flower_a : source_color = vec3(1.0, 0.85, 0.35);
uniform vec3 flower_b : source_color = vec3(1.0, 0.45, 0.5);
uniform float pixel_density = 16.0;
uniform float seed = 0.0;
uniform float dirt_amount = 0.35;
uniform float cloud_shadow = 0.35;
// Ô lát pixel PixelLab (Wang 4x4, 32px): có thì vẽ nền bằng ô lát, ghép theo 4 góc (cỏ / đường đất)
uniform sampler2D tiles : source_color, filter_nearest;
uniform bool use_tiles = false;
uniform float detail_soften : hint_range(0.0, 1.0) = 0.0;   // kéo từng điểm ảnh về màu trung bình quanh nó
uniform vec3 tile_tint = vec3(1.0);   // nhân màu điểm ảnh cỏ (xanh trội) để chỉnh tông, đất giữ nguyên; không sửa ảnh gốc
uniform float spot_shade = 0.82;      // đốm cỏ thành vệt cỏ tối nhẹ cùng tông (không còn xám xanh gắt)
uniform bool remove_spots = true;   // bỏ đốm cỏ: điểm ảnh xanh đậm / xám xanh nằm giữa cỏ -> màu cỏ nền
uniform vec3 grass_base : source_color = vec3(0.388, 0.780, 0.302);   // (99,199,77) màu cỏ chính của ground_meadow

bool near_srgb(vec3 lin, vec3 srgb255) {
	return distance(pow(lin, vec3(1.0 / 2.2)), srgb255 / 255.0) < 0.06;
}
uniform float tile_m = 1.44;          // 32px x 0.045 m/px = mật độ điểm ảnh của đầu bếp
uniform float path_amount = 0.42;     // (cũ) tỉ lệ đường đất ngẫu nhiên, chỉ dùng khi không có lối ra
// Đường mòn: từ giữa sân chạy tới khe của từng lối ra (x=N, y=E, z=S, w=W; 1 = có lối)
uniform vec4 exits = vec4(0.0);
uniform vec2 gap = vec2(16.5, 12.6);  // khoảng cách từ tâm tới khe vách E/W (x) và N/S (y)
uniform float trail_width = 1.25;     // nửa bề rộng đường (mét)
const vec2 ATLAS[16] = vec2[16](vec2(2.0, 1.0), vec2(3.0, 1.0), vec2(2.0, 2.0), vec2(1.0, 2.0), vec2(2.0, 0.0), vec2(3.0, 2.0), vec2(0.0, 1.0), vec2(3.0, 3.0), vec2(1.0, 1.0), vec2(2.0, 3.0), vec2(1.0, 0.0), vec2(0.0, 2.0), vec2(3.0, 0.0), vec2(0.0, 0.0), vec2(1.0, 3.0), vec2(0.0, 3.0));

varying vec3 wpos;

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
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += vnoise(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float trail_d(vec2 w, vec2 e, float salt) {
	// khoảng cách tới đường mòn uốn lượn từ tâm tới khe e (đi quá khe một chút để chui qua vách)
	float L = length(e);
	vec2 dir = e / L;
	float t = clamp(dot(w, dir), 0.0, L + 3.0);
	float s = t / L;
	float wob = (vnoise(vec2(s * 3.0 + salt, seed * 0.37)) - 0.5) * 3.2 * sin(clamp(s, 0.0, 1.0) * 3.14159);
	vec2 c = dir * t + vec2(-dir.y, dir.x) * wob;
	return distance(w, c) - trail_width * (0.85 + 0.3 * vnoise(vec2(s * 6.0, salt)));
}

float upper_at(vec2 c) {
	// 1 = cỏ, 0 = đường đất
	if (dot(exits, vec4(1.0)) < 0.5) {
		return fbm(c * 0.21 + seed + 11.0) > 1.0 - path_amount * 0.9 ? 0.0 : 1.0;
	}
	vec2 w = c * tile_m;
	// khoảng đất nhỏ giữa sân (chỗ các đường gặp nhau)
	float d = length(w) - 2.2 - 1.2 * vnoise(w * 0.4 + seed);
	if (exits.x > 0.5) d = min(d, trail_d(w, vec2(0.0, -gap.y), 1.0));
	if (exits.y > 0.5) d = min(d, trail_d(w, vec2(gap.x, 0.0), 7.0));
	if (exits.z > 0.5) d = min(d, trail_d(w, vec2(0.0, gap.y), 13.0));
	if (exits.w > 0.5) d = min(d, trail_d(w, vec2(-gap.x, 0.0), 19.0));
	return d < 0.0 ? 0.0 : 1.0;
}

void fragment() {
	if (use_tiles) {
		vec2 g = wpos.xz / tile_m;
		vec2 ci = floor(g);
		vec2 f = fract(g);
		int idx = int(upper_at(ci)) * 8 + int(upper_at(ci + vec2(1.0, 0.0))) * 4
				+ int(upper_at(ci + vec2(0.0, 1.0))) * 2 + int(upper_at(ci + vec2(1.0, 1.0)));
		// ô thuần (toàn cỏ / toàn đất): xoay + lật ngẫu nhiên để khỏi lặp
		if (idx == 15 || idx == 0) {
			float r = hash(ci + seed);
			if (r > 0.5) f = vec2(f.y, f.x);
			if (fract(r * 7.0) > 0.5) f.x = 1.0 - f.x;
			if (fract(r * 13.0) > 0.5) f.y = 1.0 - f.y;
		}
		f = clamp(f, 0.5 / 32.0, 1.0 - 0.5 / 32.0);
		vec2 tuv = (ATLAS[idx] + f) / 4.0;
		vec3 tc = texture(tiles, tuv).rgb;
		if (remove_spots) {
			if (near_srgb(tc, vec3(62.0, 137.0, 72.0)) || near_srgb(tc, vec3(38.0, 92.0, 66.0))) {
				tc = grass_base * spot_shade;
			} else if (near_srgb(tc, vec3(139.0, 155.0, 180.0)) || near_srgb(tc, vec3(90.0, 105.0, 136.0))) {
				// xám xanh: giữa cỏ thì là đốm, trên đất là sỏi -> chỉ thay khi xung quanh là cỏ
				float o = 2.0 / 128.0;
				vec2 lo = ATLAS[idx] / 4.0 + 0.5 / 128.0;
				vec2 hi = (ATLAS[idx] + 1.0) / 4.0 - 0.5 / 128.0;
				vec3 nb = texture(tiles, clamp(tuv + vec2(o, 0.0), lo, hi)).rgb + texture(tiles, clamp(tuv - vec2(o, 0.0), lo, hi)).rgb
						+ texture(tiles, clamp(tuv + vec2(0.0, o), lo, hi)).rgb + texture(tiles, clamp(tuv - vec2(0.0, o), lo, hi)).rgb;
				if (nb.g > nb.r * 1.3) tc = grass_base * spot_shade;
			}
		}
		if (detail_soften > 0.0) {
			float o = 2.0 / 128.0;   // 2 texel trong atlas 4x4 ô 32 px
			vec2 lo = ATLAS[idx] / 4.0 + 0.5 / 128.0;
			vec2 hi = (ATLAS[idx] + 1.0) / 4.0 - 0.5 / 128.0;
			vec3 avg = (texture(tiles, clamp(tuv + vec2(o, 0.0), lo, hi)).rgb + texture(tiles, clamp(tuv - vec2(o, 0.0), lo, hi)).rgb
					+ texture(tiles, clamp(tuv + vec2(0.0, o), lo, hi)).rgb + texture(tiles, clamp(tuv - vec2(0.0, o), lo, hi)).rgb + tc) * 0.2;
			tc = mix(tc, avg, detail_soften);
		}
		if (tc.g > tc.r) tc *= tile_tint;
		// biến sắc theo vùng lớn: mảng cỏ đậm/nhạt
		tc *= 0.9 + 0.16 * fbm(wpos.xz * 0.05 + seed);
		ALBEDO = tc * (1.0 - cloud_shadow * cloud_cover(wpos.xz));
		ROUGHNESS = 1.0;
	} else {
	vec2 p = floor(wpos.xz * pixel_density) / pixel_density + seed;
	float big = fbm(p * 0.18);
	float fine = hash(floor(p * pixel_density));
	vec3 col = mix(grass_b, grass_a, smoothstep(0.3, 0.7, big));
	col *= 0.9 + 0.18 * fine;
	// mảng đất trơ
	float d = fbm(p * 0.22 + 31.0);
	float dm = smoothstep(1.0 - dirt_amount * 0.6, 1.0 - dirt_amount * 0.6 + 0.08, d);
	col = mix(col, dirt * (0.85 + 0.2 * fine), dm);
	// hoa nhỏ rải rác trên cỏ
	vec2 cell = floor(p * 2.2);
	float fh = hash(cell + 7.7);
	vec2 fc = fract(p * 2.2) - 0.5;
	if (fh > 0.93 && dm < 0.5 && length(fc) < 0.11) {
		col = mix(flower_a, flower_b, step(0.965, fh));
	}
	// bóng mây trôi chậm
	float cl = fbm(wpos.xz * 0.06 + vec2(TIME * 0.03, TIME * 0.015));
	col *= 1.0 - cloud_shadow * cloud_cover(wpos.xz);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
}
