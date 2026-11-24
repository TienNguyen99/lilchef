// Nền cỏ ngoài trời: cỏ loang màu, mảng đất, hoa nhỏ, bóng mây trôi. Lượng tử hoá theo pixel thế giới.
shader_type spatial;

uniform vec3 grass_a : source_color = vec3(0.38, 0.55, 0.24);
uniform vec3 grass_b : source_color = vec3(0.22, 0.38, 0.15);
uniform vec3 dirt : source_color = vec3(0.45, 0.34, 0.22);
uniform vec3 flower_a : source_color = vec3(1.0, 0.85, 0.35);
uniform vec3 flower_b : source_color = vec3(1.0, 0.45, 0.5);
uniform float pixel_density = 16.0;
uniform float seed = 0.0;
uniform float dirt_amount = 0.35;
uniform float cloud_shadow = 0.25;

varying vec3 wpos;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += vnoise(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(wpos.xz * pixel_density) / pixel_density + seed;
	float big = fbm(p * 0.18);
	float fine = hash(floor(p * pixel_density));
	vec3 col = mix(grass_b, grass_a, smoothstep(0.3, 0.7, big));
	col *= 0.9 + 0.18 * fine;
	// mảng đất trơ
	float d = fbm(p * 0.22 + 31.0);
	float dm = smoothstep(1.0 - dirt_amount * 0.6, 1.0 - dirt_amount * 0.6 + 0.08, d);
	col = mix(col, dirt * (0.85 + 0.2 * fine), dm);
	// hoa nhỏ rải rác trên cỏ
	vec2 cell = floor(p * 2.2);
	float fh = hash(cell + 7.7);
	vec2 fc = fract(p * 2.2) - 0.5;
	if (fh > 0.93 && dm < 0.5 && length(fc) < 0.11) {
		col = mix(flower_a, flower_b, step(0.965, fh));
	}
	// bóng mây trôi chậm
	float cl = fbm(wpos.xz * 0.06 + vec2(TIME * 0.03, TIME * 0.015));
	col *= 1.0 - cloud_shadow * smoothstep(0.5, 0.75, cl);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
