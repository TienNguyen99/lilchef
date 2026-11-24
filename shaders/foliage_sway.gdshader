// Tán lá / bụi cây / cỏ đung đưa theo gió. Càng cao (VERTEX.y) càng lắc nhiều.
// Màu lượng tử hoá theo "pixel thế giới" cho hợp phong cách pixel art.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 color_top : source_color = vec3(0.45, 0.68, 0.28);
uniform vec3 color_bottom : source_color = vec3(0.16, 0.32, 0.14);
uniform float height = 2.0;          // chiều cao mesh để tính gradient + độ lắc
uniform float sway = 0.12;           // biên độ lắc (mét ở ngọn)
uniform float speed = 1.6;
uniform float pixel_density = 18.0;
uniform float emission = 0.0;        // >0: phát sáng (cây vàng)

varying vec3 wpos;
varying float h01;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	h01 = clamp(VERTEX.y / height, 0.0, 1.0);
	float k = h01 * h01;
	float t = TIME * speed + origin.x * 0.35 + origin.z * 0.27;
	// gió chính + gợn nhỏ
	float w = sin(t) * 0.7 + sin(t * 2.3 + 1.7) * 0.3;
	VERTEX.x += w * sway * k;
	VERTEX.z += cos(t * 0.8) * sway * 0.4 * k;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 q = floor(wpos * pixel_density) / pixel_density;
	float n = hash(q.xz + q.y * 7.31);
	vec3 col = mix(color_bottom, color_top, h01);
	col *= 0.85 + 0.3 * n;
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = col * emission;
	// ánh sáng xuyên lá nhẹ
	BACKLIGHT = col * 0.35;
}
