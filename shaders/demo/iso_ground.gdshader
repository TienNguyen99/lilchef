shader_type canvas_item;
// Nền đất liền (style Grim): bỏ màu tile, chỉ giữ hình; tô theo toạ độ thế giới: bùn nâu xám loang rêu,
// sỏi lấm tấm, vệt đất tối, mép dưới (thành tile) tối hẳn. Ít màu, dither Bayer giữa các vùng.
uniform vec4 mud_dark : source_color = vec4(0.161, 0.169, 0.145, 1.0);
uniform vec4 mud : source_color = vec4(0.224, 0.224, 0.188, 1.0);
uniform vec4 mud_lite : source_color = vec4(0.341, 0.310, 0.263, 1.0);
uniform vec4 moss_dark : source_color = vec4(0.173, 0.216, 0.176, 1.0);
uniform vec4 moss : source_color = vec4(0.282, 0.310, 0.259, 1.0);
uniform vec4 moss_lite : source_color = vec4(0.404, 0.400, 0.329, 1.0);
uniform vec4 pebble : source_color = vec4(0.533, 0.506, 0.427, 1.0);
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 q) { return vn(q) * 0.55 + vn(q * 2.1 + 3.7) * 0.3 + vn(q * 4.3 + 9.1) * 0.15; }
const float B[16] = float[](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
void fragment() {
	vec4 src = texture(TEXTURE, UV);
	if (src.a < 0.5) discard;
	vec2 p = floor(wp);
	vec2 q = vec2(p.x, p.y * 2.0);                 // mặt phẳng iso: y nén 1/2
	float d = B[int(mod(p.x, 4.0)) + int(mod(p.y, 4.0)) * 4] / 16.0;
	float m = fbm(q * 0.012);                       // rêu hay bùn
	float t = fbm(q * 0.05 + 11.0);                 // sáng tối trong vùng
	vec3 c;
	if (m + (d - 0.5) * 0.08 > 0.6) {
		c = t + (d - 0.5) * 0.15 > 0.62 ? moss_lite.rgb : (t + (d - 0.5) * 0.15 > 0.38 ? moss.rgb : moss_dark.rgb);
	} else {
		c = t + (d - 0.5) * 0.15 > 0.64 ? mud_lite.rgb : (t + (d - 0.5) * 0.15 > 0.36 ? mud.rgb : mud_dark.rgb);
	}
	// vệt đất tối ngoằn ngoèo
	if (abs(fbm(q * 0.03 + 40.0) - 0.5) < 0.012) c = mud_dark.rgb;
	// sỏi: chấm 1-2 px, có bóng
	vec2 cell = floor(q / 9.0);
	if (h21(cell) > 0.86) {
		vec2 o = cell * 9.0 + floor(vec2(h21(cell + 1.0), h21(cell + 2.0)) * 7.0);
		vec2 dd = q - o;
		if (dd.x >= 0.0 && dd.x < 2.0 && dd.y >= 0.0 && dd.y < 2.0) c = pebble.rgb;
		else if (dd.x >= 0.0 && dd.x < 2.0 && dd.y >= 2.0 && dd.y < 4.0) c = mud_dark.rgb;
	}
	// thành dưới của tile (phần không phải mặt trên) tối hẳn
	if (dot(src.rgb, vec3(0.33)) < 0.42) c = mix(c, mud_dark.rgb * 0.7, 0.85);
	COLOR = vec4(c, src.a);
}
