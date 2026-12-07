// Hạt VFX vẽ kiểu pixel bằng xói mòn alpha (alpha erosion):
// mỗi hạt là một hình trên lưới pixel 1:1, nhiễu theo ô làm mép răng cưa, ngưỡng tăng theo tuổi hạt
// nên hình co lại và vỡ vụn thay vì mờ dần. Ba dải màu cứng: viền tối, thân (COLOR từ ramp), lõi sáng.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

/** 0 ô vuông (tia lửa, giấy pháo), 1 đốm (lửa, khói, giọt, bột), 2 mảnh nhọn (băng, vỏ đường), 3 bong bóng */
uniform int shape = 0;
/** số pixel trên cạnh hạt (khớp cỡ quad để 1 ô = 1 pixel thế giới) */
uniform float cells = 8.0;
/** độ ăn mòn theo tuổi (0 = giữ nguyên hình tới cuối) */
uniform float erode = 0.8;
uniform vec4 core_color : source_color = vec4(1.0);
/** 0 = không có lõi sáng */
uniform float core_amt = 0.0;
uniform vec4 rim_color : source_color = vec4(0.149, 0.169, 0.267, 1.0);
/** 0 = không có viền tối */
uniform float rim_amt = 1.0;

varying float life;
varying float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// nhiễu giá trị trên lưới ô, lấy mẫu ở tâm ô pixel -> bậc thang, không mịn
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	life = INSTANCE_CUSTOM.y;
	seed = float(INSTANCE_ID) * 7.31;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s,
			INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 px = floor(UV * cells);
	vec2 q = (px + 0.5) / cells * 2.0 - 1.0;
	float n = vnoise(px * 0.55 + seed);
	float th = life * erode;
	float field = 1.0;
	if (shape == 1) {
		field = 1.0 - length(q) + (n - 0.5) * 0.7;
	} else if (shape == 2) {
		float a = seed;
		vec2 r = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
		field = 1.0 - (abs(r.x) * 2.4 + abs(r.y)) + (n - 0.5) * 0.25;
	} else if (shape == 3) {
		float d = abs(length(q) - 0.7);
		field = 0.3 - d + (n - 0.5) * 0.1;
		th = step(0.85, life);   // bong bóng giữ hình rồi vỡ "bụp"
	} else {
		field = 1.0;
		th = step(0.9, life) * 2.0;
	}
	if (field < th || COLOR.a < 0.5) {
		discard;
	}
	// màu ramp của hạt đi vào ở dạng sRGB nhưng ALBEDO cần tuyến tính -> đổi, không thì mọi hạt bạc màu
	// (vàng ra kem, đỏ ra hồng)
	vec3 c = COLOR.rgb;
	c = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
	float k = field - th;
	if (rim_amt > 0.5 && k < 0.12 && shape != 0) {
		c = rim_color.rgb;
	} else if (core_amt > 0.5 && k > 0.45) {
		c = core_color.rgb;
	}
	if (shape == 3 && px.x == floor(cells * 0.3) && px.y == floor(cells * 0.3)) {
		c = vec3(1.0);   // đốm sáng bong bóng
	}
	ALBEDO = c;
}
