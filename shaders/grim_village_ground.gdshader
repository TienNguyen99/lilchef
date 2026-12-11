shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Nền làng (2026-12-11 đổi sang tông đồng cỏ sáng, hợp khối lát voxel; tên file giữ nguyên) (cùng chất với sàn phòng iso / đường đá Bìa Rừng), giữ bố cục tô TileMap:
// ảnh TileMap (cỏ, đường đất, sân đá, cát, hồ) chỉ dùng làm BẢN ĐỒ VÙNG. Mỗi texel được xếp loại theo màu
// gốc rồi tô lại bằng chất liệu Grim vẽ theo toạ độ thế giới trên lưới pixel 0.036 m:
//   cỏ -> bùn loang rêu ô liu · đường đất -> lối đất nện · sân đá -> phiến đá lát so le · cát -> cát xám bùn
//   nước -> giữ hình hồ gốc, hạ sáng và ngả xanh rêu cho cùng tông.
uniform sampler2D region : filter_nearest;
uniform float px_m = 0.036;
uniform vec4 mud_dark : source_color = vec4(0.300, 0.400, 0.190, 1.0);
uniform vec4 mud : source_color = vec4(0.370, 0.480, 0.220, 1.0);
uniform vec4 mud_lite : source_color = vec4(0.450, 0.560, 0.270, 1.0);
uniform vec4 moss_dark : source_color = vec4(0.250, 0.400, 0.200, 1.0);
uniform vec4 moss : source_color = vec4(0.330, 0.510, 0.240, 1.0);
uniform vec4 moss_lite : source_color = vec4(0.440, 0.610, 0.290, 1.0);
uniform vec4 pebble : source_color = vec4(0.620, 0.600, 0.540, 1.0);
uniform vec4 trail_a : source_color = vec4(0.660, 0.510, 0.350, 1.0);
uniform vec4 trail_b : source_color = vec4(0.560, 0.420, 0.290, 1.0);
uniform vec4 stone_a : source_color = vec4(0.580, 0.580, 0.560, 1.0);
uniform vec4 stone_b : source_color = vec4(0.500, 0.500, 0.500, 1.0);
uniform vec4 slab_gap : source_color = vec4(0.250, 0.230, 0.270, 1.0);
uniform vec4 sand_a : source_color = vec4(0.840, 0.760, 0.560, 1.0);
uniform vec4 sand_b : source_color = vec4(0.760, 0.680, 0.500, 1.0);
uniform vec4 water_tint : source_color = vec4(0.240, 0.520, 0.600, 1.0);
uniform float water_bright = 0.95;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 q) { return vn(q) * 0.55 + vn(q * 2.1 + 3.7) * 0.3 + vn(q * 4.3 + 9.1) * 0.15; }
const float B[16] = float[](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);

// 0 cỏ, 1 đường đất, 2 sân đá, 3 cát, 4 nước
int classify(vec3 s) {
	float mx = max(s.r, max(s.g, s.b));
	float mn = min(s.r, min(s.g, s.b));
	float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
	float lum = dot(s, vec3(0.299, 0.587, 0.114));
	if (s.r > s.g && s.g > s.b && s.r > s.b + 0.06 && lum > 0.55 && sat < 0.5) return 3;   // cát bờ hồ: be sáng
	if (sat < 0.3 && !(s.g > s.r + 0.08 && s.g > s.b + 0.08)) return 2;   // sân đá: xám, xám xanh
	if (s.b > s.r + 0.06 && s.b >= s.g - 0.02) return 4;
	if (s.g > s.r && s.g >= s.b) return 0;
	if (s.r > s.g && lum > 0.62 && sat < 0.45) return 3;
	return 1;
}

void fragment() {
	vec3 src = texture(region, UV).rgb;
	int k = classify(src);
	vec2 q = floor(wp.xz / px_m);
	float d = B[int(mod(q.x, 4.0)) + int(mod(q.y, 4.0)) * 4] / 16.0 - 0.5;
	vec3 c;
	if (k == 4) {
		float l = dot(src, vec3(0.299, 0.587, 0.114));
		c = mix(water_tint.rgb * l * 1.6, src, 0.25) * water_bright;
	} else if (k == 2) {   // phiến đá lát so le, mạch tối, phiến phủ rêu
		vec2 slab = floor((q + vec2(mod(floor(q.y / 9.0), 2.0) * 6.0, 0.0)) / vec2(12.0, 9.0));
		vec2 f = mod(q + vec2(mod(floor(q.y / 9.0), 2.0) * 6.0, 0.0), vec2(12.0, 9.0));
		c = h21(slab) > 0.5 ? stone_a.rgb : stone_b.rgb;
		if (h21(slab + 2.0) > 0.85) c = mix(c, moss.rgb, 0.6);
		if (f.x < 1.0 || f.y < 1.0) c = slab_gap.rgb;
		else if (f.y > 7.0) c *= 0.85;
	} else if (k == 1) {   // lối đất nện, sỏi, vết mòn
		float t3 = fbm(q * 0.06 + 21.0) + d * 0.18;
		c = t3 > 0.6 ? trail_a.rgb : (t3 > 0.4 ? mix(trail_a.rgb, trail_b.rgb, 0.5) : trail_b.rgb);
		if (h21(q) > 0.985) c = pebble.rgb;
		if (abs(fbm(q * 0.04 + 70.0) - 0.5) < 0.012) c = trail_b.rgb * 0.9;
	} else if (k == 3) {
		float t4 = fbm(q * 0.05 + 33.0) + d * 0.15;
		c = t4 > 0.5 ? sand_a.rgb : sand_b.rgb;
		if (h21(q + 7.0) > 0.99) c = pebble.rgb;
	} else {   // bùn loang rêu ô liu, nứt tối, sỏi 2 px có bóng
		float m = fbm(q * 0.008);
		float t = fbm(q * 0.035 + 11.0);
		if (m + d * 0.08 > 0.46) {
			c = t + d * 0.15 > 0.62 ? moss_lite.rgb : (t + d * 0.15 > 0.38 ? moss.rgb : moss_dark.rgb);
		} else {
			c = t + d * 0.15 > 0.64 ? mud_lite.rgb : (t + d * 0.15 > 0.36 ? mud.rgb : mud_dark.rgb);
		}
		if (abs(fbm(q * 0.02 + 40.0) - 0.5) < 0.01) c = mud_dark.rgb * 0.8;
		vec2 cell = floor(q / 9.0);
		if (h21(cell) > 0.88) {
			vec2 o = cell * 9.0 + floor(vec2(h21(cell + 1.0), h21(cell + 2.0)) * 7.0);
			vec2 dd = q - o;
			if (dd.x >= 0.0 && dd.x < 2.0 && dd.y >= 0.0 && dd.y < 2.0) c = pebble.rgb;
			else if (dd.x >= 0.0 && dd.x < 2.0 && dd.y >= 2.0 && dd.y < 3.0) c = mud_dark.rgb * 0.7;
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
