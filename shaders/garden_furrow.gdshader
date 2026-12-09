shader_type spatial;
// Đất cày của vườn làng: các luống chạy theo trục X, khối pixel 0.036 m, viền đất ở mép.
render_mode ambient_light_disabled, specular_disabled;

uniform vec3 soil : source_color = vec3(0.243, 0.153, 0.192);   // 3e2731
uniform vec3 ridge : source_color = vec3(0.451, 0.243, 0.224);  // 733e39
uniform vec3 furrow : source_color = vec3(0.094, 0.078, 0.145); // 181425
uniform float texel = 0.036;
uniform float row_m = 0.55;      // mỗi luống (m)
uniform float shadow_dark = 0.4;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 t = floor(wpos.xz / texel);
	float rows = row_m / texel;
	float y = mod(t.y, rows);
	vec3 c = soil;
	if (y < 2.0) c = furrow;               // rãnh
	else if (y < 4.0) c = ridge;            // mép luống bắt sáng
	if (h(t) < 0.03 && y >= 4.0) c = ridge; // sỏi lẻ
	ALBEDO = c;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float a = step(0.5, ATTENUATION);   // một bậc sắc, như terrain_map (làng)
		DIFFUSE_LIGHT += vec3(mix(shadow_dark, 1.0, a));
	}
}
