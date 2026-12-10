shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Sàn phòng isometric (style Grim): bùn nâu xám loang rêu ô liu, dither Bayer giữa các bậc,
// vệt nứt tối, sỏi 2 px có bóng. Tô theo toạ độ thế giới trên lưới pixel 0.036 m.
uniform vec4 mud_dark : source_color = vec4(0.161, 0.153, 0.125, 1.0);
uniform vec4 mud : source_color = vec4(0.235, 0.216, 0.180, 1.0);
uniform vec4 mud_lite : source_color = vec4(0.333, 0.298, 0.247, 1.0);
uniform vec4 moss_dark : source_color = vec4(0.169, 0.192, 0.141, 1.0);
uniform vec4 moss : source_color = vec4(0.255, 0.271, 0.192, 1.0);
uniform vec4 moss_lite : source_color = vec4(0.353, 0.349, 0.247, 1.0);
uniform vec4 pebble : source_color = vec4(0.533, 0.506, 0.427, 1.0);
uniform float px_m = 0.036;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 q) { return vn(q) * 0.55 + vn(q * 2.1 + 3.7) * 0.3 + vn(q * 4.3 + 9.1) * 0.15; }
const float B[16] = float[](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
void fragment() {
	vec2 q = floor(wp.xz / px_m);
	float d = B[int(mod(q.x, 4.0)) + int(mod(q.y, 4.0)) * 4] / 16.0 - 0.5;
	float m = fbm(q * 0.008);
	float t = fbm(q * 0.035 + 11.0);
	vec3 c;
	if (m + d * 0.08 > 0.56) {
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
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
