// Vệt chém hình cung trên mặt đất. Node quay sao cho trục +X là hướng chém.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.75, 0.92, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float arc_degrees = 170.0;
uniform float intensity = 3.5;
uniform float reverse = 0.0; // 1 = chém ngược chiều (đòn 2)
#include "res://shaders/pixel_fx.gdshaderinc"

void fragment() {
	vec2 p = px_snap(UV, VERTEX) - 0.5;
	float r = length(p) * 2.0;
	float ang = atan(p.y, p.x);
	float h = radians(arc_degrees) * 0.5;
	float a01 = (ang + h) / (2.0 * h);
	if (a01 < 0.0 || a01 > 1.0) {
		discard;
	}
	if (reverse > 0.5) {
		a01 = 1.0 - a01;
	}
	float head = progress * 1.4;
	float trail = smoothstep(head - 0.7, head, a01) * step(a01, head);
	float ring = smoothstep(0.45, 0.8, r) * smoothstep(1.0, 0.86, r);
	float m = px_step(ring * trail);
	float fade = 1.0 - smoothstep(0.6, 1.0, progress);
	vec3 c = px_band(color.rgb * 0.7, color.rgb, vec3(1.0), trail);
	ALBEDO = c * m * intensity * fade;
	ALPHA = px_step(clamp(m * fade, 0.0, 1.0));
}
