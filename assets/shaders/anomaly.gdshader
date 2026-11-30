shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Anomaly: vết nứt xoáy tím (vòng xoắn + lõi sáng + răng cưa lập loè). reveal: 0 = gần như vô hình, 1 = loé rõ.
uniform vec4 tint : source_color = vec4(0.72, 0.55, 1.0, 1.0);
uniform float reveal = 0.1;
uniform float flare = 0.0;

void vertex() {
	// luôn quay mặt về camera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = sin(a * 3.0 + r * 9.0 - TIME * 3.0) * 0.5 + 0.5;
	float ring = smoothstep(0.75, 0.55, r) * smoothstep(0.15, 0.45, r);
	float core = smoothstep(0.35, 0.0, r);
	// khe nứt dọc lập loè
	float crack = smoothstep(0.08, 0.0, abs(p.x + sin(p.y * 7.0 + TIME * 5.0) * 0.06)) * smoothstep(0.9, 0.3, abs(p.y));
	float v = ring * swirl * 0.8 + core * 0.9 + crack * (0.6 + 0.4 * sin(TIME * 13.0));
	v *= smoothstep(1.0, 0.7, r);
	float pulse = 0.85 + 0.15 * sin(TIME * 4.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.6 + flare * 0.5);
	ALPHA = clamp(v * (reveal + flare) * pulse, 0.0, 1.0);
}
