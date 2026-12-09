shader_type canvas_item;
// Mặt nước isometric: vằn sáng caustics + lấp lánh theo toạ độ thế giới, nhảy 8 khung/giây, không nhoè pixel.
uniform float anim_fps = 8.0;
uniform vec4 glint : source_color = vec4(0.55, 0.75, 0.72, 1.0);
uniform vec4 flat_col : source_color = vec4(0.09, 0.22, 0.25, 1.0);
uniform float calm = 0.93;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// làm phẳng vân tile cho mặt nước lặng, để bóng phản chiếu nổi lên
	float lum = dot(c.rgb, vec3(0.3, 0.5, 0.2));
	c.rgb = mix(c.rgb, flat_col.rgb * (0.85 + 0.3 * step(0.62, lum)), calm);
	vec2 p = floor(wp);
	float t = floor(TIME * anim_fps) / anim_fps;
	vec2 q = vec2(p.x, p.y * 2.0) * 0.03;           // nhiễu trải theo mặt phẳng iso (y nén 1/2)
	float n1 = vn(q + vec2(t * 0.3, t * 0.1));
	float n2 = vn(q * 1.3 - vec2(t * 0.2, t * 0.15) + 5.0);
	if (abs(n1 - n2) < 0.03) { c.rgb = mix(c.rgb, glint.rgb, 0.45); }
	vec2 cell = floor(vec2(p.x / 4.0, p.y / 2.0));
	if (h21(cell + floor(t * 2.0 + h21(cell) * 9.0)) > 0.993 && mod(p.y, 2.0) < 1.0) { c.rgb = glint.rgb; }
	COLOR = c * COLOR;
}
