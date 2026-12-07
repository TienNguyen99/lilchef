// Thanh Phục Vụ trên HUD Thực Đơn: dòng lửa pixel chảy, đầu thanh sáng rực, gần đầy thì rực và phập phồng.
// Ô pixel 2px, nhịp 12 khung/giây. fill: 0..1.
shader_type canvas_item;

uniform float fill = 0.0;
uniform vec4 c_hot : source_color = vec4(1.0, 0.906, 0.38, 1.0);
uniform vec4 c_a : source_color = vec4(0.996, 0.682, 0.204, 1.0);
uniform vec4 c_b : source_color = vec4(0.969, 0.463, 0.133, 1.0);
uniform vec4 c_bg : source_color = vec4(0.094, 0.078, 0.145, 1.0);
uniform vec4 c_rim : source_color = vec4(0.149, 0.169, 0.267, 1.0);
/** số ô ngang / dọc */
uniform vec2 cells = vec2(220.0, 5.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float t = floor(TIME * 12.0) / 12.0;
	vec2 cell = floor(UV * cells);
	float u = (cell.x + 0.5) / cells.x;
	bool edge_row = cell.y < 0.5 || cell.y > cells.y - 1.5;
	if (u > fill) {
		COLOR = edge_row ? c_rim : c_bg;
	} else {
		float n = vnoise(vec2(cell.x * 0.22 - t * 9.0, cell.y * 0.9));
		float hot = smoothstep(0.85, 1.0, fill);
		vec3 c = n > 0.62 ? c_a.rgb : c_b.rgb;
		// đầu thanh: 4 ô sáng nhất
		if (fill * cells.x - cell.x < 4.0) {
			c = c_hot.rgb;
		}
		// gần đầy: các vệt sáng chạy dọc thanh + phập phồng
		if (hot > 0.0 && fract(cell.x * 0.07 - t * 1.5) < 0.12 * hot) {
			c = c_hot.rgb;
		}
		if (edge_row) {
			c *= 0.75;
		}
		COLOR = vec4(c * (1.0 + 0.25 * hot * (0.5 + 0.5 * sin(TIME * 10.0))), 1.0);
	}
}
