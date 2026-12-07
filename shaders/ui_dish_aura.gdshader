// Lửa pixel bốc quanh đĩa món trên HUD Thực Đơn (món đang lên / sắp lên / vừa lên).
// Đặt trên ColorRect vuông, tâm trùng tâm đĩa. Ô pixel cố định (px ô trên cạnh), nhịp 12 khung/giây.
// Ngọn lửa cao hơn ở phía trên đĩa, chân lửa sát vành. power: 0 tắt, 1 đang lên, >1 bùng lúc lên món.
shader_type canvas_item;

uniform vec4 c_core : source_color = vec4(1.0, 0.906, 0.38, 1.0);
uniform vec4 c_mid : source_color = vec4(0.969, 0.463, 0.133, 1.0);
uniform vec4 c_edge : source_color = vec4(0.894, 0.231, 0.267, 1.0);
/** số ô pixel trên cạnh (cạnh rect / 2 -> mỗi ô 2px như icon x2) */
uniform float px = 60.0;
/** bán kính vành đĩa, chuẩn hoá theo nửa cạnh */
uniform float r_in = 0.6;
uniform float power = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	if (power <= 0.01) {
		discard;
	}
	float t = floor(TIME * 12.0) / 12.0;
	vec2 cell = floor(UV * px);
	vec2 q = (cell + 0.5) / px * 2.0 - 1.0;
	float r = length(q);
	float d = r - r_in;
	if (d < -0.02) {
		discard;
	}
	// lửa cuộn lên: nhiễu chạy theo trục y, phía trên đĩa cao hơn
	// lưỡi lửa: nhiễu theo góc quanh đĩa (tần số cao = nhiều lưỡi), trôi ra ngoài theo thời gian
	float ang = atan(q.x, -q.y);
	float up = clamp(0.5 - q.y * 0.75, 0.0, 1.0);
	float n = vnoise(vec2(ang * 5.0 + seed, d * 6.0 - t * 8.0)) * 0.6
			+ vnoise(vec2(ang * 11.0 - seed, d * 14.0 - t * 12.0)) * 0.4;
	float tongue = smoothstep(0.3, 0.8, n);
	float h = min((0.02 + 0.42 * up * up) * power * (0.15 + 1.5 * tongue), 0.98 - r_in);
	if (d > h) {
		discard;
	}
	float k = max(d, 0.0) / max(h, 0.001);
	vec3 c = k < 0.3 ? c_core.rgb : (k < 0.68 ? c_mid.rgb : c_edge.rgb);
	COLOR = vec4(c, 1.0);
}
