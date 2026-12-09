shader_type canvas_item;
// Bóng phản chiếu: sprite lật ngược dưới chân, gợn ngang theo sóng (lệch nguyên pixel), nhuộm màu nước, mờ dần xa chân
uniform vec4 tint : source_color = vec4(0.55, 0.75, 0.95, 1.0);
uniform float alpha = 0.5;
uniform float ripple_px = 1.0;
uniform float anim_fps = 8.0;

void fragment() {
	vec2 px = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * px);
	float t = floor(TIME * anim_fps) / anim_fps;
	float off = floor(sin(p.y * 0.7 + t * 4.0) * ripple_px + 0.5);
	vec4 c = texture(TEXTURE, (p + vec2(off, 0.0) + 0.5) / px);
	// bỏ vài hàng cho cảm giác mặt nước vỡ
	if (mod(p.y + floor(t * 3.0), 5.0) < 1.0) { c.a *= 0.5; }
	c.rgb = mix(c.rgb, c.rgb * tint.rgb, 0.6);
	c.a *= alpha * COLOR.a;
	COLOR = c;
}
