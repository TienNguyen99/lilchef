// Vệt chém hình cung trên mặt đất. Node quay sao cho trục +X là hướng chém.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.75, 0.92, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float arc_degrees = 170.0;
uniform float intensity = 3.5;
uniform float reverse = 0.0; // 1 = chém ngược chiều (đòn 2)
#include "res://shaders/pixel_fx.gdshaderinc"

// Lưỡi trăng khuyết: đầu nhọn dày nhất ở gần đầu, đuôi vuốt nhọn, mép ngoài là một nét trắng sắc 1-2 px.
// Màu theo dải cứng (trắng / thân / đuôi), không cộng sáng -> sắc nét trên nền cỏ.
uniform vec4 tail_color : source_color = vec4(0.545, 0.608, 0.706, 1.0);
uniform vec4 inner_color : source_color = vec4(0.227, 0.267, 0.400, 1.0);
/** số pixel trên cạnh mesh (FX.slash đặt theo bán kính, 1:1 pixel thế giới) */
uniform float px_count = 90.0;

void fragment() {
	vec2 p = (floor(UV * px_count) + 0.5) / px_count - 0.5;
	float r = length(p) * 2.0;
	float ang = atan(p.y, p.x);
	float h = radians(arc_degrees) * 0.5;
	float a01 = (ang + h) / (2.0 * h);
	if (a01 < 0.0 || a01 > 1.0) {
		discard;
	}
	if (reverse > 0.5) {
		a01 = 1.0 - a01;
	}
	float head = progress * 1.45;
	float tail = head - 0.8;
	float k = (a01 - tail) / (head - tail);   // 0 đuôi .. 1 mũi
	if (k < 0.0 || k > 1.0) {
		discard;
	}
	float thick = 0.5 * pow(k, 0.5) * (1.0 - 0.8 * smoothstep(0.82, 1.0, k));
	thick *= 1.0 - smoothstep(0.7, 1.0, progress);
	float edge = 0.99;
	if (r > edge || r < edge - thick) {
		discard;
	}
	float p1 = 2.0 / px_count;   // 1 pixel
	vec3 c = k > 0.45 ? color.rgb : tail_color.rgb;
	if (r > edge - p1 * 3.0) {
		c = vec3(1.0);              // lưỡi sắc trắng 3 px
	} else if (r < edge - thick + p1 * 1.5) {
		c = inner_color.rgb;        // viền trong tối 1 px -> tách khỏi nền, nhìn sắc
	}
	ALBEDO = c * intensity;
	ALPHA = 1.0;
}
