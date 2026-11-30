// Vòng sóng nổ + quả cầu lửa trên mặt đất. mode: 0 = vụ nổ, 1 = vòng cảnh báo (telegraph).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 inner_color : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform vec4 outer_color : source_color = vec4(1.0, 0.25, 0.05, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity = 4.0;
uniform float mode = 0.0;
#include "res://shaders/pixel_fx.gdshaderinc"

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = px_snap(UV, VERTEX) - 0.5;
	float r = length(p) * 2.0;
	if (r > 1.0) {
		discard;
	}
	if (mode > 0.5) {
		// vòng cảnh báo đầy dần theo progress
		float ring = smoothstep(0.9, 0.96, r) * smoothstep(1.0, 0.97, r);
		float fill = step(r, progress) * 0.25;
		float pulse = 0.6 + 0.4 * sin(TIME * 18.0);
		float m = px_step((ring + fill) * pulse);
		ALBEDO = outer_color.rgb * m * intensity;
		ALPHA = clamp(m, 0.0, 1.0);
	} else {
		float ang = atan(p.y, p.x);
		float jag = hash(vec2(floor(ang * 8.0), 1.0)) * 0.08;
		float front = progress;
		float ring = smoothstep(front - 0.25, front, r + jag) * smoothstep(front + 0.03, front - 0.02, r + jag);
		float core = (1.0 - smoothstep(0.0, max(front * 0.85, 0.01), r)) * (1.0 - progress);
		ring = px_step(ring);
		core = px_step(core);
		vec3 c = outer_color.rgb * ring + px_band(outer_color.rgb, inner_color.rgb, vec3(1.0, 0.97, 0.85), core) * core * 1.5;
		float fade = px_step(1.0 - smoothstep(0.5, 1.0, progress));
		ALBEDO = c * intensity * fade;
		ALPHA = clamp((ring + core) * fade, 0.0, 1.0);
	}
}
