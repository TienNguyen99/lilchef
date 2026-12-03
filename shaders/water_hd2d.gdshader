// Nước kiểu HD-2D: trong suốt (thấy đáy cát), khúc xạ lay theo sóng, phản chiếu trời theo góc nhìn (fresnel),
// lóa nắng trên gợn sóng, bọt viền bờ. Sóng và vệt sáng chia theo ô pixel 0.036 m để khớp art pixel.
// Ao tròn trên PlaneMesh (UV 0..1); độ sâu giả theo khoảng cách tới bờ.
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled, depth_draw_always;
#include "res://shaders/cloud_shadow.gdshaderinc"
#include "res://shaders/blob_shape.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
// màu nhạt, ngả xám như video (nước trong, không xanh đậm)
uniform vec3 shallow_tint : source_color = vec3(0.78, 0.97, 0.94);
uniform vec3 turquoise : source_color = vec3(0.36, 0.78, 0.76);
uniform vec3 deep : source_color = vec3(0.2, 0.5, 0.58);
uniform vec3 sky : source_color = vec3(0.82, 0.9, 0.92);
uniform vec3 foam : source_color = vec3(1.0, 1.0, 1.0);
uniform float size_m = 8.0;
uniform float texel_m = 0.036;
uniform float refraction = 0.006;
uniform float clarity = 0.75;      // gần bờ trong cỡ nào (1 = thấy rõ đáy)
// mùa đông: 1 = mặt băng (đứng yên, trắng xanh, vết nứt pixel)
uniform float frozen : hint_range(0.0, 1.0) = 0.0;

// chế độ bản đồ (suối): nước chỉ ở chấm nước của assets/maps/village_map.png; bỏ vùng tròn exclude (hồ có nước riêng)
uniform bool use_map = false;
// hồ lớn: mặt nước mở (không hình blob), bọt bờ theo độ sâu thật; suối thì dừng ở đầu bãi hồ lớn
#include "res://shaders/lake_shape.gdshaderinc"
uniform bool open_water = false;
uniform bool stop_at_lake = false;
uniform sampler2D map_tex : filter_nearest, repeat_disable;
uniform vec2 map_origin = vec2(-20.0, -14.0);
uniform float map_cell = 0.5;
uniform vec3 exclude = vec3(0.0, 0.0, 0.0);
varying vec3 v_world;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://shaders/map_jitter.gdshaderinc"
uniform float meander_m = 0.45;    // khớp terrain_map (mép nước = mép lòng suối)
uniform float edge_jitter = 0.32;

float map_water(vec2 w) {
	vec2 muv = (w - map_origin) / (map_cell * vec2(textureSize(map_tex, 0)));
	if (muv.x < 0.0 || muv.y < 0.0 || muv.x > 1.0 || muv.y > 1.0) return 0.0;
	vec3 k = texture(map_tex, muv).rgb;
	if (distance(k, vec3(0.071, 0.306, 0.537)) < 0.06) return 2.0;   // sâu
	if (distance(k, vec3(0.0, 0.6, 0.859)) < 0.06) return 1.0;
	return 0.0;
}

void fragment() {
	vec2 cells = UV * size_m / texel_m;
	vec2 pc = floor(cells);                       // ô pixel
	vec2 px = pc * texel_m / size_m;
	float r = blob_r(px - 0.5);
	if (use_map) {
		vec2 wc = (floor(v_world.xz / texel_m) + 0.5) * texel_m;
		if (distance(wc, exclude.xy) < exclude.z) discard;
		vec2 wm = wc + map_jit(wc, texel_m, meander_m, 0.0);   // chỉ uốn lượn: bọt bờ thành vạch liền
		wc += map_jit(wc, texel_m, meander_m, edge_jitter);   // lệch giống hệt nền -> mép cong, không vuông
		float m = map_water(wc);
		if (m < 0.5) discard;
		// gần bờ (ô bên cạnh không phải nước) -> r lớn: bọt + nông
		// bọt chỉ là một vạch mảnh trên mép cong (wm); chấm lởm chởm ngoài mép cong = nước nông trong, không bọt
		float e = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 o = vec2(float(i == 0) - float(i == 1), float(i == 2) - float(i == 3)) * 0.12;
			e = max(e, 1.0 - step(0.5, map_water(wm + o)));
		}
		r = m > 1.5 ? 0.35 : mix(0.75, 0.97, e);
		if (map_water(wm) < 0.5) r = 0.9;
	}
	if (open_water) r = 0.5;
	if (stop_at_lake && v_world.z > lake_z(v_world.x) - lake_beach) discard;
	if (r > 1.0) discard;
	float t = TIME * (1.0 - frozen);
	vec2 wp = pc * texel_m;
	// sóng: 2 lớp nhiễu trôi ngược chiều -> pháp tuyến (theo ô pixel)
	float e = 0.6;
	float w0 = n2(wp * 1.3 + vec2(t * 0.35, t * 0.2)) + 0.5 * n2(wp * 2.7 - vec2(t * 0.25, -t * 0.3));
	float wx = n2((wp + vec2(e, 0)) * 1.3 + vec2(t * 0.35, t * 0.2)) + 0.5 * n2((wp + vec2(e, 0)) * 2.7 - vec2(t * 0.25, -t * 0.3));
	float wz = n2((wp + vec2(0, e)) * 1.3 + vec2(t * 0.35, t * 0.2)) + 0.5 * n2((wp + vec2(0, e)) * 2.7 - vec2(t * 0.25, -t * 0.3));
	// chia bậc -> gợn sóng ra mảng pixel
	vec2 slope = round(vec2(wx - w0, wz - w0) * 6.0) / 6.0;
	vec3 nw = normalize(vec3(-slope.x * 0.9, 1.0, -slope.y * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// độ sâu thật: khoảng cách từ mặt nước tới đáy phía sau (depth buffer); suối nông thì giữ độ sâu giả
	float depth = smoothstep(0.95, 0.15, r);
	float zd = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd, 1.0);
	vp.xyz /= vp.w;
	float real = smoothstep(0.05, 1.0, max(VERTEX.z - vp.z, 0.0));
	depth = use_map ? max(depth * 0.6, real) : real;
	float thin = max(VERTEX.z - vp.z, 0.0);
	// khúc xạ: nhìn xuyên xuống đáy, lệch theo sóng (mạnh hơn ở chỗ sâu)
	vec2 suv = SCREEN_UV + slope * refraction * (0.4 + depth);
	vec3 under = textureLod(screen_tex, suv, 0.0).rgb;
	// vân sáng đáy (caustics) kiểu video: lưới tổ ong (Voronoi F2-F1) trôi chậm, nét 1 pixel
	vec2 cp = wp * 1.6;
	vec2 ci = floor(cp);
	float f1 = 9.0, f2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = 0.5 + 0.4 * sin(t * 0.6 + 6.283 * vec2(h21(ci + g), h21(ci + g + 5.3)));
		float dd = length(g + o - fract(cp));
		if (dd < f1) { f2 = f1; f1 = dd; } else if (dd < f2) { f2 = dd; }
	}
	float caustic = step(f2 - f1, 0.07) * (1.0 - depth * 0.7) * (1.0 - frozen);
	vec3 col = under * shallow_tint + caustic * 0.22;
	col = mix(col, turquoise, 0.22 + 0.35 * depth);
	col = mix(col, deep, clamp(depth * (1.25 - clarity), 0.0, 0.6));
	// lóa nắng: chấm pixel trắng ở đỉnh gợn
	// vệt lóa ngắn nằm ngang (3-4 pixel) như video, thưa
	vec2 gc = floor(pc / vec2(4.0, 1.0));
	float glint = step(1.3, w0 + 0.3 * h21(gc + floor(t * 1.5))) * step(0.5, h21(gc * 1.7));
	col = mix(col, vec3(1.0), glint * 0.9);
	// phản chiếu trời theo góc nhìn (fresnel)
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	col = mix(col, sky, clamp(fres * 0.6 + 0.02, 0.0, 0.35));
	// bọt bờ
	float ang = atan(px.y - 0.5, px.x - 0.5);
	float wob = 0.012 * sin(ang * 9.0 + t * 1.3) + 0.01 * sin(ang * 23.0 - t * 2.1);
	float band1 = step(0.94 + wob, r);
	float wave = 0.85 + 0.035 * sin(t * 1.1) + wob;
	float band2 = step(wave, r) * step(r, wave + 0.016);
	float f = max(band1, band2 * 0.8);
	if (open_water) {   // bọt: nước rất nông sát bãi + vạch sóng thứ hai lùi ra vào
		float wv = 0.12 + 0.05 * sin(t * 1.1 + v_world.x * 0.7);
		f = max(step(thin, 0.035), step(abs(thin - wv), 0.012) * 0.7) * (1.0 - frozen);
	}
	col = mix(col, foam, f);
	if (frozen > 0.0) {
		vec3 ice = mix(vec3(0.42, 0.66, 0.86), vec3(0.66, 0.84, 0.96), step(0.55, n2(wp * 0.9)));
		ice = mix(ice, under, 0.18);
		float crack = step(abs(n2(wp * 1.7 + 3.0) - 0.5), 0.025) * step(r, 0.9);
		ice = mix(ice, vec3(0.86, 0.95, 1.0), crack);
		ice = mix(ice, vec3(1.0), step(0.985, h21(pc)) * 0.9);   // lấp lánh tĩnh
		ice = mix(ice, vec3(1.0), step(0.9, r));                 // tuyết đọng mép
		col = mix(col, ice, frozen);
	}
	col *= 1.0 - 0.25 * cloud_cover((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz);
	ALBEDO = col;
	ALPHA = 1.0;
	ROUGHNESS = mix(0.04, 1.0, f);
	SPECULAR = mix(0.9, 0.2, f);   // lóa nắng trên gợn sóng
	METALLIC = 0.0;
}
