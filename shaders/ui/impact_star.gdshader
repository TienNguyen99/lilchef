shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled;
// Tia sao trúng đòn: lõi trắng + 6 tia nhọn bung ra rồi mảnh dần. t: 0 -> 1 trong đời hiệu ứng.
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float t = 0.0;
uniform float rot = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + rot;
	float grow = 0.35 + 0.65 * sqrt(t);
	// tia: nhọn theo góc, dài theo thời gian
	float rays = pow(abs(cos(a * 3.0)), 24.0) * smoothstep(grow, 0.0, r);
	float rays2 = pow(abs(cos(a * 3.0 + 0.52)), 40.0) * smoothstep(grow * 0.6, 0.0, r) * 0.6;
	float core = smoothstep(0.35 * (1.0 - t), 0.0, r);
	float v = (rays + rays2) * (1.0 - t) + core * 1.5;
	ALBEDO = mix(tint.rgb, vec3(1.0), core);
	ALPHA = clamp(v, 0.0, 1.0);
}
