// Tia lửa kéo dài theo vận tốc (ParticleProcessMaterial align_y): quad quay về camera nhưng trục dọc
// bám hướng bay. Lúc mới bắn dài, cuối đời co lại thành chấm -> đọc ra tốc độ và lực.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

/** độ dài còn lại ở cuối đời (tỉ lệ) */
uniform float end_len = 0.15;

varying float life;

void vertex() {
	life = INSTANCE_CUSTOM.y;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 cam = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
	vec3 side = normalize(cross(up, cam));
	float len = length(MODEL_MATRIX[1].xyz);
	float w = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + side * VERTEX.x * w + up * VERTEX.y * len;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	// UV.y = 0 ở đầu (phía bay tới); phần đuôi bị cắt dần
	if (UV.y > mix(1.0, end_len, life) || COLOR.a < 0.5) {
		discard;
	}
	ALBEDO = UV.y < 0.25 ? vec3(1.0) : COLOR.rgb;
}
