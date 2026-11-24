// Thanh sơ chế trong UI nấu ăn: vùng an toàn xanh, kim chạy, nền nóng đỏ rung khi nguy hiểm.
shader_type canvas_item;

uniform float zone_start : hint_range(0.0, 1.0) = 0.4;
uniform float zone_end : hint_range(0.0, 1.0) = 0.6;
uniform float needle : hint_range(0.0, 1.0) = 0.0;
uniform float danger : hint_range(0.0, 1.0) = 0.0;
uniform vec4 zone_color : source_color = vec4(0.3, 1.0, 0.5, 1.0);
uniform vec4 hot_color : source_color = vec4(0.9, 0.15, 0.1, 1.0);
uniform vec4 base_color : source_color = vec4(0.12, 0.1, 0.14, 1.0);

void fragment() {
	vec2 uv = UV;
	float stripes = step(0.5, fract((uv.x * 30.0) - uv.y * 3.0 - TIME * 2.0)) * 0.08;
	vec3 c = base_color.rgb + hot_color.rgb * (stripes + danger * 0.35 * (0.5 + 0.5 * sin(TIME * 20.0)));
	float in_zone = step(zone_start, uv.x) * step(uv.x, zone_end);
	c = mix(c, zone_color.rgb, in_zone * 0.85);
	float edge = smoothstep(0.012, 0.0, abs(uv.x - zone_start)) + smoothstep(0.012, 0.0, abs(uv.x - zone_end));
	c += vec3(1.0) * edge * 0.6;
	float nd = abs(uv.x - needle);
	c = mix(c, vec3(1.0, 0.95, 0.7), smoothstep(0.008, 0.002, nd));
	c += vec3(1.0, 0.8, 0.4) * exp(-nd * 80.0) * 0.4;
	// viền
	float b = step(uv.y, 0.06) + step(0.94, uv.y);
	c = mix(c, vec3(0.9, 0.8, 0.6), b);
	COLOR = vec4(c, 1.0);
}
