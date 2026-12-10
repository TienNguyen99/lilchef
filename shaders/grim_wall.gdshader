shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Tường đá xây phế tích: mặt đứng = hàng gạch đá so le (mạch vữa tối, gạch sáng tối khác nhau, vài viên mẻ),
// rêu bám chân tường; mặt trên = đá nắp sáng hơn. Tô trên lưới pixel 0.036 m theo toạ độ thế giới.
uniform vec4 mortar : source_color = vec4(0.11, 0.105, 0.095, 1.0);
uniform vec4 brick_a : source_color = vec4(0.27, 0.255, 0.225, 1.0);
uniform vec4 brick_b : source_color = vec4(0.33, 0.31, 0.27, 1.0);
uniform vec4 brick_c : source_color = vec4(0.40, 0.375, 0.325, 1.0);
uniform vec4 cap : source_color = vec4(0.46, 0.44, 0.39, 1.0);
uniform vec4 cap_dark : source_color = vec4(0.36, 0.34, 0.30, 1.0);
uniform vec4 moss : source_color = vec4(0.25, 0.27, 0.19, 1.0);
uniform float px_m = 0.036;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 c;
	if (wn.y > 0.5) {   // mặt trên: đá nắp phiến lớn
		vec2 q = floor(wp.xz / px_m);
		vec2 slab = floor(q / vec2(14.0, 10.0));
		vec2 f = q - slab * vec2(14.0, 10.0);
		c = h21(slab) > 0.5 ? cap.rgb : cap_dark.rgb;
		if (f.x < 1.0 || f.y < 1.0) c = mortar.rgb;
	} else {
		float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
		vec2 q = floor(vec2(u, wp.y) / px_m);
		float row = floor(q.y / 8.0);
		float off = mod(row, 2.0) * 7.0;
		float col = floor((q.x + off) / 14.0);
		vec2 f = vec2(mod(q.x + off, 14.0), mod(q.y, 8.0));
		float r = h21(vec2(col, row));
		c = r > 0.66 ? brick_c.rgb : (r > 0.33 ? brick_b.rgb : brick_a.rgb);
		if (f.y > 6.0) c *= 0.8;                                    // bóng dưới mỗi viên
		if (f.y < 1.0 || f.x < 1.0) c = mortar.rgb;                 // mạch vữa
		if (h21(vec2(col, row) + 7.0) > 0.9 && f.x > 9.0 && f.y > 4.0) c = mortar.rgb;   // viên mẻ
		float ground = wp.y / px_m;
		if (ground < 6.0 + h21(vec2(q.x, 3.0)) * 8.0 && h21(vec2(q.x * 0.5, q.y)) > 0.35) c = moss.rgb;   // rêu chân tường
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
