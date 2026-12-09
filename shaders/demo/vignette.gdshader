shader_type canvas_item;
// Tối dần ra rìa màn hình theo bậc (dither), kéo mắt vào giữa.
uniform float strength = 0.5;
uniform vec4 tint : source_color = vec4(0.04, 0.04, 0.05, 1.0);
const float B[16] = float[](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 0.75);
	float v = smoothstep(0.28, 0.62, length(d)) * strength;
	vec2 px = floor(FRAGCOORD.xy / 3.0);
	float b = B[int(mod(px.x, 4.0)) + int(mod(px.y, 4.0)) * 4] / 16.0;
	COLOR = vec4(tint.rgb, floor(v * 4.0 + b) / 4.0);
}
