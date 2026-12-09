shader_type canvas_item;
render_mode blend_add;
// Cột sáng của đuốc in trên mặt nước: hẹp dần, đứt đoạn từng hàng, rung ngang nguyên pixel.
uniform vec4 col : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float anim_fps = 8.0;
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 sz = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * sz);
	float t = floor(TIME * anim_fps);
	float v = p.y / sz.y;
	float sway = floor(sin(p.y * 0.6 + t * 0.7) * 1.5 + 0.5);
	float w = mix(sz.x * 0.45, 1.0, v);
	float on = step(0.3, h21(vec2(floor(p.y / 2.0), t * 0.5)));
	float a = step(abs(p.x - sz.x * 0.5 - sway), w) * on * (1.0 - v) * 0.7;
	COLOR = vec4(col.rgb * a, a);
}
