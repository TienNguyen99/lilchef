shader_type spatial;
// Bóng 2D: bóng của sprite nằm phẳng trên mặt đất, một màu, mép pixel sắc (SpriteShadows.flat).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D tex : filter_nearest;
uniform vec3 shadow_col : source_color = vec3(0.094, 0.078, 0.145);
uniform float opacity = 0.32;

void fragment() {
	if (texture(tex, UV).a < 0.5) discard;
	ALBEDO = shadow_col;
	ALPHA = opacity;
}
