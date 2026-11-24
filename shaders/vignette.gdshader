// Phủ toàn màn hình: viền tối + nháy đỏ khi bị đánh.
shader_type canvas_item;

uniform float strength : hint_range(0.0, 2.0) = 0.85;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hurt_color : source_color = vec4(0.8, 0.05, 0.05, 1.0);

void fragment() {
	vec2 p = UV - 0.5;
	p.x *= 1.6;
	float v = smoothstep(0.35, 0.95, length(p));
	vec3 col = mix(vec3(0.0), hurt_color.rgb, hurt);
	COLOR = vec4(col, clamp(v * strength + hurt * v * 0.8, 0.0, 1.0));
}
