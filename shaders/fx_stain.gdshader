// Vết cháy / vết loang trên nền sau màn lên món: nhân màu (giữ vân đất bên dưới), mép méo pixel,
// xói mòn dần theo t (AnimationPlayer). Ô pixel 1:1 với pixel thế giới.
shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float t = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
/** hệ số nhân tuyến tính (không qua sRGB) */
uniform vec4 stain = vec4(0.55, 0.5, 0.6, 1.0);
/** số pixel trên cạnh mesh */
uniform float px = 100.0;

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
	float edge = 0.8 + (vnoise(dir * 3.0 + seed) - 0.5) * 0.35;
	float er = vnoise(cell * 0.16 + seed * 3.0) * 0.75 + hash(cell + seed) * 0.25;
	if (r > edge || er - r * 0.3 < t * 1.1 - 0.2 || t >= 1.0) {
		discard;
	}
	float p1 = 2.0 / px;
	vec3 c = stain.rgb * tint.rgb;
	ALBEDO = (r > edge - p1 * 2.0 || er > 0.72) ? c * 0.82 : c;
}
