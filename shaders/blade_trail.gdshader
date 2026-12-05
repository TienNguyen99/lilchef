// Vệt sáng theo lưỡi dao. Mesh dạng dải (triangle strip) sinh mỗi khung hình:
// UV.x = tuổi của điểm (0 = vừa chém tới, 1 = cũ nhất), UV.y = 0 mép trong, 1 mép lưỡi dao.
// COLOR.a = độ mờ chung khi vệt đang tắt dần.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.75, 0.92, 1.0, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float intensity : hint_range(0.0, 10.0) = 3.5;
#include "res://shaders/pixel_fx.gdshaderinc"

void fragment() {
	vec2 uv = px_snap(UV, VERTEX);
	float age = uv.x;
	float body = smoothstep(0.0, 0.9, uv.y);
	float edge = smoothstep(0.82, 1.0, uv.y);
	// vệt nóng đỏ ở đuôi, trắng sáng ở đầu
	vec3 c = px_band(hot_color.rgb, color.rgb, vec3(1.0), (1.0 - age) * (0.55 + 0.45 * edge));
	float a = pow(1.0 - age, 1.5) * (body * 0.45 + edge) * COLOR.a;
	// sọc nhiễu nhẹ cho cảm giác chuyển động
	a *= 0.8 + 0.2 * sin(uv.x * 40.0 - TIME * 30.0);
	a = px_step(a);
	ALBEDO = c * intensity * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
