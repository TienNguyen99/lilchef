// Vòng sóng trên mặt đất theo lưới pixel: dải màu chính + mép cháy tối. AnimationPlayer chạy t 0 -> 1.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float t = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 col_a : source_color = vec4(0.996, 0.682, 0.204, 1.0);
uniform vec4 col_b : source_color = vec4(0.243, 0.153, 0.192, 1.0);
/** phần vòng giữ lại tính từ phía trước (-Z): 1 = cả vòng, 0.5 = nửa trước */
uniform float arc = 1.0;
/** 1 = tô kín bên trong (vũng) */
uniform float fill = 0.0;
/** số ô pixel trên cạnh mesh */
uniform float px = 56.0;
uniform float r0 = 0.25;
uniform float r1 = 0.95;

void fragment() {
	vec2 q = (floor(UV * px) + 0.5) / px * 2.0 - 1.0;
	float r = length(q);
	float a = abs(atan(q.x, -q.y)) / PI;   // PlaneMesh: UV.y = 0 ở phía -Z
	float rad = mix(r0, r1, t);
	float w = 1.5 / px;   // nét mảnh 1-2 px: sóng, không phải đĩa đặc
	float band = step(abs(r - rad), w);
	float edge = step(abs(r - (rad + w + 1.5 / px)), 1.5 / px);
	float inner = fill * step(r, rad);
	if (a > arc || t >= 1.0 || band + edge + inner < 0.5) {
		discard;
	}
	ALBEDO = (edge > 0.5 && band < 0.5) ? col_b.rgb : col_a.rgb * tint.rgb;
}
