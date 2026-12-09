shader_type canvas_item;
// Icon đơn sắc: độ sáng điểm ảnh -> dải từ `dark` tới `light` (đen-trắng hoặc đen-vàng kim), giữ alpha
uniform vec4 dark : source_color = vec4(0.094, 0.078, 0.145, 1.0);
uniform vec4 light : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float lift = 0.25;   // nâng tông giữa để icon không tối quá
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	l = clamp(pow(l, 1.0 - lift), 0.0, 1.0);
	COLOR = vec4(mix(dark.rgb, light.rgb, l), c.a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
