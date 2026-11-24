// Sàn đá lát procedural, lượng tử hoá theo "pixel thế giới" để khớp với sprite pixel art.
shader_type spatial;

uniform vec3 stone_a : source_color = vec3(0.46, 0.42, 0.37);
uniform vec3 stone_b : source_color = vec3(0.26, 0.24, 0.22);
uniform vec3 grout : source_color = vec3(0.06, 0.05, 0.05);
uniform vec3 moss : source_color = vec3(0.16, 0.22, 0.11);
uniform vec3 ember : source_color = vec3(1.0, 0.35, 0.1);
uniform float tile_scale = 1.3;
uniform float pixel_density = 22.0; // số "pixel" trên 1 mét
uniform float ember_amount = 0.2;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// x = khoảng cách tới mép viên đá, y = id ngẫu nhiên của viên
vec2 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g) * 0.8 + 0.1;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), hash(id));
}

void fragment() {
	vec2 p = floor(world_pos.xz * pixel_density) / pixel_density;
	vec2 v = voronoi(p * tile_scale);
	float edge = smoothstep(0.02, 0.10, v.x);
	float n = vnoise(p * 6.0) * 0.6 + vnoise(p * 19.0) * 0.4;
	vec3 c = mix(stone_b, stone_a, v.y * 0.65 + n * 0.35);
	float m = smoothstep(0.55, 0.85, vnoise(p * 0.6 + 3.1));
	c = mix(c, moss, m * 0.55);
	c = mix(grout, c, edge);
	// vài khe nứt có than hồng âm ỉ
	float crack = (1.0 - edge) * smoothstep(0.88, 0.98, vnoise(p * 0.9 + 11.0));
	ALBEDO = c;
	ROUGHNESS = 0.92;
	AO = 0.45 + 0.55 * edge;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = ember * crack * ember_amount * (0.7 + 0.3 * sin(TIME * 1.7 + v.y * 20.0));
}
