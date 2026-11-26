shader_type spatial;
// Vải áo choàng kiểu pixel: lưới UV lượng tử hoá, viền tối, nếp gấp sọc, gấu lót đỏ.
render_mode unshaded, cull_disabled;

uniform vec4 main_color : source_color = vec4(0.26, 0.35, 0.51, 1.0);
uniform vec4 fold_color : source_color = vec4(0.235, 0.275, 0.46, 1.0);
uniform vec4 lining_color : source_color = vec4(0.62, 0.17, 0.16, 1.0);
uniform vec4 outline_color : source_color = vec4(0.08, 0.06, 0.11, 1.0);
uniform vec2 grid = vec2(10.0, 20.0);   // số "pixel" theo ngang / dọc vải
uniform float light = 0.85;
uniform float depth_push = 0.7;   // đẩy vải ra sau thân (không che sprite, không bật bóng xuyên tường)

void vertex() {
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vp.z -= depth_push;
	POSITION = PROJECTION_MATRIX * vp;
}

void fragment() {
	vec2 g = (floor(UV * grid) + 0.5) / grid;
	vec2 px = 1.0 / grid;
	// gấu vải hơi răng cưa
	float hem = 1.0 - px.y * (1.0 + step(0.5, fract(g.x * grid.x * 0.5)));
	if (g.y > hem) { discard; }
	vec3 col = main_color.rgb;
	if (sin(g.x * 18.0 + g.y * 3.0) > 0.55) { col = fold_color.rgb; }
	if (g.y > hem - px.y * 2.5) { col = lining_color.rgb; }
	if (g.x < px.x || g.x > 1.0 - px.x || g.y > hem - px.y) { col = outline_color.rgb; }
	if (!FRONT_FACING) { col = mix(col, lining_color.rgb, 0.35); }
	ALBEDO = col * light;
}
