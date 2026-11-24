// Vết phá hoại trên mặt đất sau đòn mạnh: đất cháy sém + vết nứt toả ra phát sáng,
// nguội dần (heat 1 -> 0) rồi mờ hẳn (fade 1 -> 0).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform vec3 glow : source_color = vec3(1.0, 0.45, 0.12);
uniform float seed = 0.0;
uniform float cracks = 7.0;
uniform float pixel_density = 10.0;
uniform float radius_m = 2.0;

float hash(float n) { return fract(sin(n * 91.345 + seed * 13.1) * 47453.53); }

void fragment() {
	vec2 q = floor(UV * radius_m * 2.0 * pixel_density) / (radius_m * 2.0 * pixel_density);
	vec2 c = (q - 0.5) * 2.0;
	float r = length(c);
	if (r > 1.0) { discard; }
	float ang = atan(c.y, c.x) / 6.28318 + 0.5;
	// vết cháy sém: tâm đen, mép loang lổ
	float edge = 0.75 + 0.2 * sin(ang * 6.28318 * 5.0 + seed * 7.0) + 0.08 * sin(ang * 6.28318 * 13.0);
	float burn = 1.0 - smoothstep(edge * 0.55, edge, r);
	// vết nứt: các tia ngoằn ngoèo từ tâm
	float k = ang * cracks;
	float id = floor(k);
	float wig = (hash(id) - 0.5) * 0.35 + sin(r * 9.0 + id * 3.1) * 0.06;
	float d = abs(fract(k) - 0.5 - wig);
	float len = 0.55 + 0.45 * hash(id + 3.0);
	float crack = step(d, 0.06 * (1.0 - r * 0.6)) * step(r, len);
	// vết nứt vòng quanh tâm
	crack = max(crack, step(abs(r - 0.32 - hash(seed) * 0.1), 0.025) * step(0.5, hash(floor(ang * 9.0) + 5.0)));
	vec3 col = vec3(0.07, 0.05, 0.04);
	float a = burn * 0.75;
	vec3 hot = glow * (1.6 + 1.2 * heat) * heat;
	col = mix(col, hot + vec3(0.12, 0.08, 0.05), crack);
	a = max(a, crack * (0.55 + 0.45 * heat));
	ALBEDO = col;
	ALPHA = a * fade;
}
