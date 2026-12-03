// Nước kiểu HD-2D: ao tròn (UV 0..1 trên PlaneMesh), sâu dần vào giữa, bọt sóng chạy theo bờ,
// gợn lấp lánh theo ô pixel (cùng mật độ 0.036 m) để khớp với art pixel.
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
#include "res://shaders/cloud_shadow.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.17, 0.91, 0.96);
uniform vec3 deep : source_color = vec3(0.0, 0.6, 0.86);
uniform vec3 deepest : source_color = vec3(0.07, 0.31, 0.54);
uniform vec3 foam : source_color = vec3(1.0, 1.0, 1.0);
uniform float size_m = 8.0;          // đường kính ao (m)
uniform float texel_m = 0.036;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	// ô pixel trong thế giới
	vec2 px = floor(UV * size_m / texel_m) * texel_m / size_m;
	float r = length(px - 0.5) * 2.0;               // 0 tâm .. 1 bờ
	if (r > 1.0) discard;
	float t = TIME;
	// bậc màu kiểu pixel: nông -> sâu, mép bậc gợn theo góc
	float a0 = atan(px.y - 0.5, px.x - 0.5);
	float rr = r + 0.02 * sin(a0 * 5.0 + t * 0.4);
	vec3 col = rr > 0.62 ? shallow : (rr > 0.32 ? deep : mix(deep, deepest, 0.55));
	// bọt bờ: vệt sóng tiến vào rồi rút ra, mép răng cưa theo góc
	float ang = atan(px.y - 0.5, px.x - 0.5);
	float wob = 0.012 * sin(ang * 9.0 + t * 1.3) + 0.01 * sin(ang * 23.0 - t * 2.1);
	float band1 = step(0.93 + wob, r);
	float wave = 0.84 + 0.04 * sin(t * 1.1) + wob;
	float band2 = step(wave, r) * step(r, wave + 0.018);
	col = mix(col, foam, max(band1, band2 * 0.85));
	// lấp lánh
	vec2 cell = floor(UV * size_m / texel_m);
	float sp = step(0.996, h21(cell + floor(t * 2.0)));
	col = mix(col, vec3(1.0), sp * (1.0 - band1) * 0.8);
	col *= 1.0 - 0.3 * cloud_cover((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz);
	ALBEDO = col;
	ROUGHNESS = 0.15;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
