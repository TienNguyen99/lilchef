shader_type canvas_item;
// Trà Lửa: một thoáng mất vị = màn hình mất màu (amount 0..1)
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen : hint_screen_texture, filter_nearest;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(c, vec3(g) * 0.92, amount), 1.0);
}
