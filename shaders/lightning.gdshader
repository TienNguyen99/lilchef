// Tia sét procedural vẽ trên một PlaneMesh nằm ngang: UV.x chạy dọc tia.
// telegraph = 1 -> vẽ vạch cảnh báo đỏ chạy nét đứt trước khi bắn.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 core_color : source_color = vec4(0.88, 0.98, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.25, 0.65, 1.0, 1.0);
uniform vec4 warn_color : source_color = vec4(1.0, 0.25, 0.15, 1.0);
uniform float intensity = 5.0;
uniform float width = 0.05;
uniform float seed = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float telegraph = 0.0;
uniform float telegraph_fill : hint_range(0.0, 1.0) = 0.0;
#include "res://shaders/pixel_fx.gdshaderinc"

float hash(float x) {
	return fract(sin(x * 127.1 + seed * 31.7) * 43758.5453);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), smoothstep(0.0, 1.0, f));
}

void fragment() {
	vec2 uv = px_snap(UV, VERTEX);
	float x = uv.x;
	if (telegraph > 0.5) {
		float line_d = abs(uv.y - 0.5);
		float dash = step(0.45, fract(x * 14.0 - TIME * 5.0));
		float filled = step(x, telegraph_fill);
		float body = px_step(smoothstep(0.09, 0.0, line_d) * mix(dash * 0.5, 1.0, filled));
		ALBEDO = warn_color.rgb * body * 2.5 * fade;
		ALPHA = clamp(body * fade, 0.0, 1.0);
	} else {
		float t = floor(TIME * 24.0); // sét giật 24 lần/giây
		float off = (noise1(x * 7.0 + t * 3.7) - 0.5) * 0.55
				+ (noise1(x * 25.0 - t * 5.1) - 0.5) * 0.18;
		off *= sin(x * 3.14159);
		float d = abs(uv.y - 0.5 - off);
		float core = smoothstep(width, width * 0.25, d);
		float glow = px_step(exp(-d * 10.0) * 0.7);
		core = px_step(core);
		vec3 col = core_color.rgb * core + glow_color.rgb * glow;
		float a = clamp(core + glow, 0.0, 1.0) * fade;
		ALBEDO = col * intensity * fade;
		ALPHA = a;
	}
}
