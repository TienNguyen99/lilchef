// Vệt sáng theo lưỡi dao. Mesh dạng dải (triangle strip) sinh mỗi khung hình:
// UV.x = tuổi của điểm (0 = vừa chém tới, 1 = cũ nhất), UV.y = 0 mép trong, 1 mép lưỡi dao.
// COLOR.a = độ mờ chung khi vệt đang tắt dần.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.75, 0.92, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float intensity = 3.5;

void fragment() {
	float age = UV.x;
	float body = smoothstep(0.0, 0.9, UV.y);
	float edge = smoothstep(0.82, 1.0, UV.y);
	// vệt nóng đỏ ở đuôi, trắng sáng ở đầu
	vec3 c = mix(color.rgb, hot_color.rgb, age * 0.7);
	c = mix(c, vec3(1.0), edge * (1.0 - age));
	float a = pow(1.0 - age, 1.5) * (body * 0.45 + edge) * COLOR.a;
	// sọc nhiễu nhẹ cho cảm giác chuyển động
	a *= 0.8 + 0.2 * sin(UV.x * 40.0 - TIME * 30.0);
	ALBEDO = c * intensity * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
