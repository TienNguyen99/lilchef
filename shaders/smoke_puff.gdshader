// Cụm khói mềm cho hạt (GPUParticles3D): luôn quay mặt về camera, viền bông xù theo nhiễu,
// màu + độ mờ lấy từ màu hạt (Color Ramp trong ParticleProcessMaterial). Có nhận ánh sáng
// nên lửa nổ / đèn chiếu vào khói sẽ sáng lên.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_disabled;

/** Độ xù của mép khói */
uniform float puffiness : hint_range(0.0, 1.0) = 0.6;
/** Lõi khói sáng (lửa bên trong) lúc mới nổ — nhân với độ trẻ của hạt */
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.15);
uniform float ember_strength : hint_range(0.0, 8.0) = 1.0;
#include "res://shaders/pixel_fx.gdshaderinc"

varying float age;
varying float rnd;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += vnoise(p) * a;
		p = p * 2.0 + vec2(5.2, 1.3);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	// quay mặt về camera, giữ cỡ của hạt
	float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	age = INSTANCE_CUSTOM.y;     // 0 -> 1 theo vòng đời hạt
	rnd = INSTANCE_CUSTOM.x;     // xoay ngẫu nhiên (dùng làm hạt giống nhiễu)
}

void fragment() {
	vec2 uvp = px_snap(UV, VERTEX);
	vec2 c = uvp * 2.0 - 1.0;
	float r = length(c);
	vec2 q = uvp * 2.3 + vec2(rnd * 17.0, rnd * 31.0) + vec2(0.0, -age * 0.8);
	float n = fbm(q);
	float shape = px_step(1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * puffiness));
	if (shape <= 0.002) { discard; }
	// mặt trên khói sáng hơn mặt dưới (giả khối)
	float shade = 0.75 + 0.35 * (1.0 - uvp.y) + (n - 0.5) * 0.3;
	if (px_m > 0.0) { shade = 0.7 + 0.15 * floor(shade * 3.0 - 1.6); }
	ALBEDO = COLOR.rgb * shade;
	ALPHA = shape * COLOR.a;
	// lửa bên trong khói lúc mới nổ
	float young = 1.0 - smoothstep(0.0, 0.12, age);
	EMISSION = ember * ember_strength * young * smoothstep(0.2, 0.8, shape) * n;
}
