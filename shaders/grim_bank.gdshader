shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Bờ đất bao bãi trống (ngoài trời): mặt đứng = đất nâu xếp lớp, rễ cây và đá nhỏ lòi ra, cỏ rủ xuống mép trên;
// mặt trên = cỏ rêu tối. Lưới pixel 0.036 m theo toạ độ thế giới.
uniform vec4 dirt_dark : source_color = vec4(0.13, 0.11, 0.09, 1.0);
uniform vec4 dirt : source_color = vec4(0.22, 0.18, 0.14, 1.0);
uniform vec4 dirt_lite : source_color = vec4(0.30, 0.25, 0.19, 1.0);
uniform vec4 root : source_color = vec4(0.36, 0.30, 0.22, 1.0);
uniform vec4 stone : source_color = vec4(0.42, 0.40, 0.36, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.16, 0.20, 0.13, 1.0);
uniform vec4 grass : source_color = vec4(0.24, 0.28, 0.17, 1.0);
uniform vec4 grass_lite : source_color = vec4(0.33, 0.36, 0.22, 1.0);
uniform float px_m = 0.036;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lp = VERTEX;
}
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec3 c;
	if (wn.y > 0.5) {
		vec2 q = floor(wp.xz / px_m);
		float t = vn(q * 0.08) + (h21(q) - 0.5) * 0.25;
		c = t > 0.62 ? grass_lite.rgb : (t > 0.38 ? grass.rgb : grass_dark.rgb);
	} else {
		float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
		vec2 q = floor(vec2(u, wp.y) / px_m);
		float band = vn(vec2(q.x * 0.03, q.y * 0.18));            // lớp đất
		c = band > 0.6 ? dirt_lite.rgb : (band > 0.38 ? dirt.rgb : dirt_dark.rgb);
		// rễ: đường ngoằn ngoèo nằm ngang
		if (abs(vn(vec2(q.x * 0.05, q.y * 0.05) + 9.0) - 0.5) < 0.025) c = root.rgb;
		// đá nhỏ 2x2 lòi ra
		vec2 cell = floor(q / 7.0);
		if (h21(cell) > 0.9) {
			vec2 o = cell * 7.0 + floor(vec2(h21(cell + 1.0), h21(cell + 2.0)) * 5.0);
			vec2 d = q - o;
			if (d.x >= 0.0 && d.x < 3.0 && d.y >= 0.0 && d.y < 2.0) c = stone.rgb;
		}
		// cỏ rủ xuống từ mép trên (box mesh cạnh 1, phóng theo kích thước -> lp.y trong -0.5..0.5)
		vec3 sz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		float dist_top = (0.5 - lp.y) * sz.y / px_m;
		if (dist_top < 3.0 + h21(vec2(q.x, 1.0)) * 6.0) c = h21(vec2(q.x, 2.0)) > 0.5 ? grass.rgb : grass_dark.rgb;
		if (lp.y < -0.5 + 2.0 * px_m / sz.y) c = dirt_dark.rgb;   // chân bờ tối
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
