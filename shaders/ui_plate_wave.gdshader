// Hoa văn đĩa Thực Đơn tỏa sóng: một vòng sáng chạy từ vòng vàng ra ngọn cánh rồi lặp lại.
// Đặt lên TextureRect lớp cánh (plate_band). Ô pixel = 1px của texture, nhịp 12 khung/giây.
shader_type canvas_item;

/** cạnh texture (px) để bám ô pixel */
uniform float px = 72.0;
/** bán kính vòng vàng, chuẩn hoá theo nửa cạnh */
uniform float r0 = 0.66;
/** 0 = đứng yên, 1 = sóng thường, >1 = sóng mạnh (món sắp lên) */
uniform float strength = 1.0;
uniform float speed = 0.45;
uniform float seed = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float t = floor(TIME * 12.0) / 12.0;
	vec2 q = (floor(UV * px) + 0.5) / px * 2.0 - 1.0;
	float r = length(q);
	float w = r0 + fract(t * speed + seed) * (1.05 - r0);
	float wave = exp(-pow((r - w) / 0.07, 2.0)) * strength;
	float has = step(0.01, c.a);
	c.rgb = mix(c.rgb, vec3(1.0), clamp(wave * 0.55, 0.0, 1.0));
	c.a = clamp(c.a + wave * 0.6 * has, 0.0, 1.0);
	COLOR = c;
}
