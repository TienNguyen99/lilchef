shader_type canvas_item;
// Sương mù chiến trường cho Bản Đồ Thế Giới: mây cuộn trôi phủ kín, vén tròn quanh vùng đã mở.
// holes[i] = (x, y, bán kính) theo UV 0..1 của bản đồ; hole_count = số lỗ. open_k: 0..1 hiệu ứng vén khi mở bản đồ.
uniform vec3 holes[8];
uniform int hole_count = 0;
uniform float aspect = 1.78;
uniform float open_k = 1.0;
uniform vec4 fog_dark : source_color = vec4(0.08, 0.1, 0.16, 1.0);
uniform vec4 fog_light : source_color = vec4(0.42, 0.48, 0.6, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float n = fbm(p * 4.0 + vec2(TIME * 0.04, TIME * 0.02));
	float n2 = fbm(p * 8.0 - vec2(TIME * 0.07, -TIME * 0.03));
	// khoảng cách tới vùng đã mở gần nhất (méo bởi nhiễu để mép mây gợn)
	float clear = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= hole_count) break;
		vec2 h = vec2(holes[i].x * aspect, holes[i].y);
		float d = length(p - h) / max(holes[i].z * open_k, 0.001);
		d += (n - 0.5) * 0.7;
		clear = max(clear, 1.0 - smoothstep(0.75, 1.15, d));
	}
	float dens = clamp(0.9 + (n - 0.5) * 0.5 + (n2 - 0.5) * 0.25, 0.0, 1.0);
	vec3 col = mix(fog_dark.rgb, fog_light.rgb, smoothstep(0.35, 0.8, n * 0.7 + n2 * 0.4));
	// viền sáng nhẹ ở mép vùng vén
	float rim = smoothstep(0.0, 0.5, clear) * (1.0 - smoothstep(0.5, 1.0, clear));
	col += vec3(0.25, 0.22, 0.12) * rim;
	COLOR = vec4(col, dens * (1.0 - clear));
}
