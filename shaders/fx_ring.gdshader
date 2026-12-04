// Sóng trên mặt đất kiểu pixel: toạ độ cực + nhiễu quanh vòng làm mép méo như vẽ tay,
// vòng dày lúc đầu rồi mảnh dần, và bị xói mòn (vỡ thành mảng) khi lan ra. AnimationPlayer chạy t 0 -> 1.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float t = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 col_a : source_color = vec4(0.996, 0.682, 0.204, 1.0);
uniform vec4 col_b : source_color = vec4(0.243, 0.153, 0.192, 1.0);
/** phần vòng giữ lại tính từ phía trước (-Z): 1 = cả vòng, 0.5 = nửa trước */
uniform float arc = 1.0;
/** 1 = vũng loang (tô kín, mép méo) */
uniform float fill = 0.0;
/** số pixel trên cạnh mesh (1:1 với pixel thế giới) */
uniform float px = 100.0;
uniform float r0 = 0.25;
uniform float r1 = 0.95;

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
	vec2 cell = floor(UV * px);
	vec2 q = (cell + 0.5) / px * 2.0 - 1.0;
	float r = length(q);
	vec2 dir = q / max(r, 1e-4);
	// nhiễu theo góc (lấy trên vòng tròn để liền mạch) -> mép méo
	float wob = vnoise(dir * 2.5 + seed) - 0.5;
	float rad = mix(r0, r1, t) + wob * 0.14;
	float a = abs(atan(q.x, -q.y)) / PI;
	if (a > arc + wob * 0.15 || t >= 1.0) {
		discard;
	}
	float p1 = 2.0 / px;   // 1 pixel theo đơn vị chuẩn hoá
	float w = mix(0.11, 0.025, t);
	float inside;
	if (fill > 0.5) {
		inside = step(r, rad);
	} else {
		inside = step(abs(r - rad), w);
	}
	// xói mòn: lan ra tới đâu vỡ tới đó
	float er = vnoise(cell * 0.35 + seed * 3.0);
	if (inside < 0.5 || er < t * 1.2 - 0.25) {
		discard;
	}
	bool rim = fill > 0.5 ? (r > rad - p1 * 1.5) : (r > rad + w - p1 * 1.5);
	ALBEDO = rim ? col_b.rgb : col_a.rgb * tint.rgb;
}
