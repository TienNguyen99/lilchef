// Hạt hiệu ứng = ô pixel vuông phẳng (docs/vfx_design.md luật 2): không mờ, không phát sáng mịn.
// Màu lấy từ ParticleProcessMaterial (ramp kiểu CONSTANT trong bảng Endesga 32), cắt alpha cứng.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

/** 1 = bong bóng: ô 4x4 bo góc, tâm sáng */
uniform float bubble = 0.0;

void vertex() {
	// quay mặt về camera, giữ cỡ của từng hạt
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s,
			INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (bubble > 0.5) {
		vec2 q = floor(UV * 4.0);
		bool corner = (q.x == 0.0 || q.x == 3.0) && (q.y == 0.0 || q.y == 3.0);
		if (corner) {
			discard;
		}
		if (q.x == 1.0 && q.y == 1.0) {
			c = vec3(1.0);   // đốm sáng bong bóng
		}
	}
	ALBEDO = c;
	ALPHA = COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
