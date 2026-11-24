// Vũng rượu trên mặt đất (từ chai Bình Lắc). burning = 1: vũng đã bắt lửa.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float burning : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform vec3 liquid_color : source_color = vec3(0.55, 0.25, 0.7);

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

void fragment() {
	// lượng tử hoá cho hợp phong cách pixel
	vec2 uv = floor(UV * 48.0) / 48.0;
	vec2 p = uv - 0.5;
	float r = length(p) * 2.0;
	float edge_noise = (vnoise(p * 7.0 + seed) - 0.5) * 0.35;
	float mask = smoothstep(1.0, 0.9, r + edge_noise);
	if (mask <= 0.01) {
		discard;
	}
	float ripple = 0.5 + 0.5 * sin(r * 22.0 - TIME * 3.0 + seed);
	vec3 col = liquid_color * (0.55 + 0.35 * ripple);
	col += vec3(0.6, 0.5, 0.8) * smoothstep(0.92, 1.0, ripple) * 0.4; // ánh phản chiếu
	float a = mask * 0.6;
	// lửa: nhiễu chạy lên trên, cam -> vàng
	float fl = vnoise(vec2(p.x * 9.0, p.y * 9.0 + TIME * 4.0) + seed);
	fl = fl * 0.7 + vnoise(p * 21.0 - vec2(0.0, TIME * 6.0)) * 0.3;
	vec3 fire = mix(vec3(1.0, 0.25, 0.03), vec3(1.0, 0.85, 0.35), fl);
	col = mix(col, fire * (1.1 + fl * 0.9), burning);
	a = mix(a, mask * (0.18 + 0.45 * fl * fl), burning);
	ALBEDO = col;
	ALPHA = clamp(a * fade, 0.0, 1.0);
}
