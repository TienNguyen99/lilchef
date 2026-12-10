// Icon điểm yếu trên thú (Prime Cut): billboard, không bị che, sáng nhấp nháy + viền hào quang 1 px.
// hp_frac: nấc còn lại (1 = đủ 3 nấc) -> mờ dần khi bị ném trúng.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, blend_mix;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 glow : source_color = vec3(1.0, 0.82, 0.3);
instance uniform float hp_frac = 1.0;
instance uniform float phase = 0.0;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s,
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 px = 1.0 / vec2(textureSize(tex, 0));
	vec4 c = texture(tex, UV);
	float halo = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 o = vec2(k == 0 ? 1.0 : k == 1 ? -1.0 : 0.0, k == 2 ? 1.0 : k == 3 ? -1.0 : 0.0);
		halo = max(halo, texture(tex, UV + o * px * 2.0).a);
	}
	float pulse = 0.5 + 0.5 * sin(TIME * 7.0 + phase);
	float lit = 0.55 + 0.45 * hp_frac;
	vec3 body = mix(glow, vec3(1.0), c.r * 0.6) * (1.0 + 0.5 * pulse);
	ALBEDO = mix(glow * (0.8 + 0.6 * pulse), body, c.a) * lit;
	ALPHA = max(c.a, halo * (0.35 + 0.4 * pulse)) * lit;
}
