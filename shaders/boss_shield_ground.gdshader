// Vòng khiên chạm đất: nơi bong bóng cắm xuống nền, viền sáng + lòng mờ, chia nấc pixel.
// Nhìn nghiêng thành hình elip -> neo bong bóng vào không gian 3D (không còn trông như ảnh dán).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float pixels = 89.0;   // 3.2 m / 0.036 m/px

void fragment() {
	vec2 uv = floor(UV * pixels) / pixels;
	float r = length(uv - 0.5) * 2.0;
	float ring = step(0.86, r) * step(r, 1.0);
	float inner = step(r, 0.86) * (floor(r * 4.0) / 4.0) * 0.18;
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), ring * 0.35 + flash);
	ALPHA = clamp(ring * 0.8 * pulse + inner + flash * 0.3 * step(r, 1.0), 0.0, 1.0) * fade;
}
